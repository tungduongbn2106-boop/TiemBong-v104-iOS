import Foundation
import UserNotifications

final class ReminderManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderManager()

    static let bellSoundName = UNNotificationSoundName("bell_chime.wav")
    static let orderCategoryId = "ORDER_REMINDER_CATEGORY"
    static let markDeliveredActionId = "ACTION_MARK_DELIVERED"
    static let dailySummaryId = "tiembong_daily_summary"
    static let testNotificationId = "tiembong_test_notification"

    var onMarkDeliveredFromNotification: ((String) -> Void)?
    var onOpenOrderFromNotification: ((String) -> Void)?

    private override init() {
        super.init()
    }

    func configure() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        let markAction = UNNotificationAction(
            identifier: Self.markDeliveredActionId,
            title: "Đã gửi hoa",
            options: []
        )
        let category = UNNotificationCategory(
            identifier: Self.orderCategoryId,
            actions: [markAction],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func requestPermission(completion: @escaping (Bool) -> Void = { _ in }) {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, _ in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    func checkPermissionStatus(completion: @escaping (UNAuthorizationStatus) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                completion(settings.authorizationStatus)
            }
        }
    }

    private func bellSound() -> UNNotificationSound {
        UNNotificationSound(named: Self.bellSoundName)
    }

    func scheduleOrderReminder(_ order: FlowerOrder) {
        cancelOrderReminder(orderId: order.id)
        guard let fireDate = order.effectiveReminderDate,
              fireDate.timeIntervalSinceNow > 5 else {
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Nhắc giao hoa \(Formatters.time(order.deliveryDate)) · \(order.recipientName)"
        let bouquet = order.bouquetTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Đơn hoa \(order.orderCode)"
            : order.bouquetTitle
        var body = "\(bouquet) · \(Formatters.krw(order.totalAmount))"
        if !order.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            body += "\nGhi chú: \(order.note)"
        }
        if !order.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            body += "\nĐịa chỉ: \(order.address)"
        }
        content.body = body
        content.sound = bellSound()
        content.categoryIdentifier = Self.orderCategoryId
        content.userInfo = ["orderId": order.id]
        content.interruptionLevel = .timeSensitive

        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(
            identifier: "order_\(order.id)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    func cancelOrderReminder(orderId: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["order_\(orderId)"]
        )
    }

    func scheduleDailySummary(settings: AppSettings, todayOrdersCount: Int, todayRevenue: Int64) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.dailySummaryId])
        guard settings.dailySummaryEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "\(settings.shopName) · Tóm tắt lịch giao hoa sáng nay"
        content.body = todayOrdersCount == 0
            ? "Chúc bạn một ngày bán hàng thật nhẹ nhàng và nhiều đơn nhé!"
            : "Hôm nay có \(todayOrdersCount) đơn hoa · Dự kiến \(Formatters.krw(todayRevenue))"
        content.sound = bellSound()

        var comps = DateComponents()
        comps.hour = min(max(settings.dailySummaryHour, 0), 23)
        comps.minute = min(max(settings.dailySummaryMinute, 0), 59)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(
            identifier: Self.dailySummaryId,
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    func rescheduleAll(orders: [FlowerOrder], settings: AppSettings) {
        for order in orders {
            scheduleOrderReminder(order)
        }
        let cal = Calendar.current
        let todayActive = orders.filter { cal.isDateInToday($0.deliveryDate) && $0.status.isActive }
        let revenue = todayActive.reduce(Int64(0)) { $0 + $1.totalAmount }
        scheduleDailySummary(settings: settings, todayOrdersCount: todayActive.count, todayRevenue: revenue)
    }

    func sendTestNotification(shopName: String, completion: @escaping (Bool) -> Void = { _ in }) {
        requestPermission { granted in
            guard granted else {
                completion(false)
                return
            }
            let content = UNMutableNotificationContent()
            content.title = "\(shopName) · Thông báo hoạt động tốt 🌸"
            content.body = "Bạn sẽ nhận được nhắc lịch giao hoa đúng giờ kèm tiếng chuông, tên người nhận và giá tiền."
            content.sound = self.bellSound()
            content.interruptionLevel = .timeSensitive

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.5, repeats: false)
            let request = UNNotificationRequest(
                identifier: Self.testNotificationId,
                content: content,
                trigger: trigger
            )
            UNUserNotificationCenter.current().add(request) { error in
                DispatchQueue.main.async {
                    completion(error == nil)
                }
            }
        }
    }

    // Show banner + play bell_chime.wav even when app is open in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let orderId = response.notification.request.content.userInfo["orderId"] as? String {
            DispatchQueue.main.async {
                if response.actionIdentifier == Self.markDeliveredActionId {
                    self.onMarkDeliveredFromNotification?(orderId)
                } else {
                    self.onOpenOrderFromNotification?(orderId)
                }
            }
        }
        completionHandler()
    }
}
