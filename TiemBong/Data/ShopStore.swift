import Foundation
import Observation
import UIKit

struct ShopBackupPayload: Codable {
    var exportedAt: Date = Date()
    var settings: AppSettings
    var orders: [FlowerOrder]
    var expenses: [Expense]
}

@Observable
@MainActor
final class ShopStore {
    var orders: [FlowerOrder] = []
    var expenses: [Expense] = []
    var settings: AppSettings = AppSettings()

    var searchQuery: String = ""
    var orderFilter: OrderFilter = .all
    var selectedDate: Date = Date()
    var selectedMonth: Date = Date()
    var revenuePeriod: RevenuePeriod = .month
    var revenueAnchor: Date = Date()

    var toastMessage: String? = nil

    private let dataDir: URL
    private let photosDir: URL
    private let ordersFile: URL
    private let expensesFile: URL
    private let settingsFile: URL

    init() {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first!
        dataDir = appSupport.appendingPathComponent("TiemBong", isDirectory: true)
        photosDir = docs.appendingPathComponent("order_photos", isDirectory: true)
        ordersFile = dataDir.appendingPathComponent("orders.json")
        expensesFile = dataDir.appendingPathComponent("expenses.json")
        settingsFile = dataDir.appendingPathComponent("settings.json")

        try? fm.createDirectory(at: dataDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: photosDir, withIntermediateDirectories: true)

        loadAll()
        if !settings.seededSampleData && orders.isEmpty {
            seedSampleData()
        }

        ReminderManager.shared.configure()
        ReminderManager.shared.onMarkDeliveredFromNotification = { [weak self] orderId in
            self?.updateOrderStatus(orderId: orderId, status: .delivered)
        }
        ReminderManager.shared.rescheduleAll(orders: orders, settings: settings)
    }

    // MARK: - Persistence

    private func loadAll() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: settingsFile),
           let decoded = try? decoder.decode(AppSettings.self, from: data) {
            settings = decoded
        }
        if let data = try? Data(contentsOf: ordersFile),
           let decoded = try? decoder.decode([FlowerOrder].self, from: data) {
            orders = decoded.sorted { $0.deliveryDate < $1.deliveryDate }
        }
        if let data = try? Data(contentsOf: expensesFile),
           let decoded = try? decoder.decode([Expense].self, from: data) {
            expenses = decoded.sorted { $0.date > $1.date }
        }
    }

    private func persist() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        if let d = try? encoder.encode(orders) { try? d.write(to: ordersFile, options: .atomic) }
        if let d = try? encoder.encode(expenses) { try? d.write(to: expensesFile, options: .atomic) }
        if let d = try? encoder.encode(settings) { try? d.write(to: settingsFile, options: .atomic) }
    }

    // MARK: - Toast

    func showToast(_ msg: String) {
        toastMessage = msg
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            if toastMessage == msg {
                toastMessage = nil
            }
        }
    }

    // MARK: - Photos

    func savePhotoImage(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.82) else { return nil }
        let filename = "photo_\(UUID().uuidString).jpg"
        let url = photosDir.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            return filename
        } catch {
            return nil
        }
    }

    func loadPhotoImage(path: String) -> UIImage? {
        if path.hasPrefix("sample_bouquet_") {
            return UIImage(named: path)
        }
        let url = photosDir.appendingPathComponent(path)
        return UIImage(contentsOfFile: url.path)
    }

    // MARK: - Orders CRUD

    func order(byId id: String) -> FlowerOrder? {
        orders.first { $0.id == id }
    }

    @discardableResult
    func saveOrder(_ order: FlowerOrder) -> FlowerOrder {
        var copy = order
        if copy.orderCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let cal = Calendar.current
            let sameDayCount = orders.filter { cal.isDate($0.deliveryDate, inSameDayAs: copy.deliveryDate) }.count
            copy.orderCode = Formatters.buildOrderCode(index: sameDayCount + 1, date: copy.deliveryDate)
        }
        copy.updatedAt = Date()

        if let idx = orders.firstIndex(where: { $0.id == copy.id }) {
            orders[idx] = copy
        } else {
            orders.append(copy)
        }
        orders.sort { $0.deliveryDate < $1.deliveryDate }
        persist()
        ReminderManager.shared.scheduleOrderReminder(copy)
        showToast("Đã lưu đơn cho \(copy.recipientName)")
        return copy
    }

    func updateOrderStatus(orderId: String, status: OrderStatus) {
        guard var target = order(byId: orderId) else { return }
        target.status = status
        if status == .delivered && target.paymentMethod == .cod {
            target.paymentStatus = .paid
            target.depositAmount = target.totalAmount
        }
        target.updatedAt = Date()
        if let idx = orders.firstIndex(where: { $0.id == orderId }) {
            orders[idx] = target
        }
        persist()
        if status.isActive {
            ReminderManager.shared.scheduleOrderReminder(target)
        } else {
            ReminderManager.shared.cancelOrderReminder(orderId: orderId)
        }
        showToast("Đã cập nhật: \(status.label)")
    }

    func updateOrderPayment(orderId: String, percentage: Int) {
        guard var target = order(byId: orderId) else { return }
        if percentage >= 100 {
            target.paymentStatus = .paid
            target.depositAmount = target.totalAmount
        } else {
            target.paymentStatus = .deposit
            target.depositAmount = target.totalAmount / 2
        }
        if target.status == .cancelled {
            target.status = .pending
        }
        target.updatedAt = Date()
        if let idx = orders.firstIndex(where: { $0.id == orderId }) {
            orders[idx] = target
        }
        persist()
        showToast("Đã ghi nhận: Nhận tiền \(percentage)%")
    }

    func toggleOrderReminder(orderId: String) {
        guard var target = order(byId: orderId) else { return }
        target.reminderEnabled.toggle()
        target.updatedAt = Date()
        if let idx = orders.firstIndex(where: { $0.id == orderId }) {
            orders[idx] = target
        }
        persist()
        if target.reminderEnabled {
            ReminderManager.shared.scheduleOrderReminder(target)
            showToast("Đã bật thông báo nhắc đơn")
        } else {
            ReminderManager.shared.cancelOrderReminder(orderId: orderId)
            showToast("Đã tắt nhắc cho đơn này")
        }
    }

    func deleteOrder(orderId: String) {
        ReminderManager.shared.cancelOrderReminder(orderId: orderId)
        orders.removeAll { $0.id == orderId }
        persist()
        showToast("Đã xoá đơn hàng")
    }

    // MARK: - Expenses CRUD

    func saveExpense(_ expense: Expense) {
        if let idx = expenses.firstIndex(where: { $0.id == expense.id }) {
            expenses[idx] = expense
        } else {
            expenses.append(expense)
        }
        expenses.sort { $0.date > $1.date }
        persist()
        showToast("Đã lưu khoản chi: \(expense.title)")
    }

    func deleteExpense(id: String) {
        expenses.removeAll { $0.id == id }
        persist()
        showToast("Đã xoá khoản chi")
    }

    // MARK: - Settings

    func updateSettings(_ newSettings: AppSettings) {
        var clean = newSettings
        if clean.shopName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            clean.shopName = "Tiệm Bông"
        }
        if clean.ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            clean.ownerName = "Chủ tiệm"
        }
        settings = clean
        persist()
        ReminderManager.shared.rescheduleAll(orders: orders, settings: settings)
        showToast("Đã cập nhật cài đặt")
    }

    // MARK: - Filtering & Analytics

    var filteredOrders: [FlowerOrder] {
        let cal = Calendar.current
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return orders.filter { o in
            let matchesFilter: Bool
            switch orderFilter {
            case .all: matchesFilter = true
            case .today: matchesFilter = cal.isDateInToday(o.deliveryDate)
            case .active: matchesFilter = o.status.isActive
            case .unpaid: matchesFilter = o.status != .cancelled && o.paymentStatus != .paid
            case .delivered: matchesFilter = o.status == .delivered
            }
            if !matchesFilter { return false }
            if q.isEmpty { return true }
            return o.recipientName.lowercased().contains(q)
                || o.recipientPhone.lowercased().contains(q)
                || o.bouquetTitle.lowercased().contains(q)
                || o.orderCode.lowercased().contains(q)
                || o.address.lowercased().contains(q)
        }
    }

    func computeRevenueStats() -> RevenueStats {
        let cal = Calendar.current
        let anchor = revenueAnchor

        let inPeriodOrders: [FlowerOrder]
        let inPeriodExpenses: [Expense]

        switch revenuePeriod {
        case .week:
            let interval = cal.dateInterval(of: .weekOfYear, for: anchor)
            inPeriodOrders = orders.filter { interval?.contains($0.deliveryDate) ?? true }
            inPeriodExpenses = expenses.filter { interval?.contains($0.date) ?? true }
        case .month:
            let interval = cal.dateInterval(of: .month, for: anchor)
            inPeriodOrders = orders.filter { interval?.contains($0.deliveryDate) ?? true }
            inPeriodExpenses = expenses.filter { interval?.contains($0.date) ?? true }
        case .year:
            let interval = cal.dateInterval(of: .year, for: anchor)
            inPeriodOrders = orders.filter { interval?.contains($0.deliveryDate) ?? true }
            inPeriodExpenses = expenses.filter { interval?.contains($0.date) ?? true }
        case .all:
            inPeriodOrders = orders
            inPeriodExpenses = expenses
        }

        let validOrders = inPeriodOrders.filter { $0.status != .cancelled }
        let totalRev = validOrders.reduce(Int64(0)) { $0 + $1.totalAmount }
        let collected = validOrders.reduce(Int64(0)) { $0 + $1.collectedAmount }
        let pending = validOrders.reduce(Int64(0)) { $0 + $1.remainingAmount }
        let totalExp = inPeriodExpenses.reduce(Int64(0)) { $0 + $1.amount }
        let delivered = inPeriodOrders.filter { $0.status == .delivered }.count
        let cancelled = inPeriodOrders.filter { $0.status == .cancelled }.count

        var buckets: [ChartBucket] = []
        switch revenuePeriod {
        case .week:
            let labels = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
            if let start = cal.dateInterval(of: .weekOfYear, for: anchor)?.start {
                for offset in 0..<7 {
                    let day = cal.date(byAdding: .day, value: offset, to: start)!
                    let rev = validOrders.filter { cal.isDate($0.deliveryDate, inSameDayAs: day) }.reduce(Int64(0)) { $0 + $1.totalAmount }
                    let exp = inPeriodExpenses.filter { cal.isDate($0.date, inSameDayAs: day) }.reduce(Int64(0)) { $0 + $1.amount }
                    buckets.append(ChartBucket(label: labels[offset % 7], revenue: rev, expense: exp))
                }
            }
        case .month:
            for w in 1...4 {
                let startDay = (w - 1) * 7 + 1
                let endDay = w == 4 ? 31 : w * 7
                let rev = validOrders.filter {
                    let d = cal.component(.day, from: $0.deliveryDate)
                    return d >= startDay && d <= endDay
                }.reduce(Int64(0)) { $0 + $1.totalAmount }
                let exp = inPeriodExpenses.filter {
                    let d = cal.component(.day, from: $0.date)
                    return d >= startDay && d <= endDay
                }.reduce(Int64(0)) { $0 + $1.amount }
                buckets.append(ChartBucket(label: "T\(w)", revenue: rev, expense: exp))
            }
        case .year, .all:
            for m in 1...12 {
                let rev = validOrders.filter { cal.component(.month, from: $0.deliveryDate) == m }.reduce(Int64(0)) { $0 + $1.totalAmount }
                let exp = inPeriodExpenses.filter { cal.component(.month, from: $0.date) == m }.reduce(Int64(0)) { $0 + $1.amount }
                buckets.append(ChartBucket(label: "Th\(m)", revenue: rev, expense: exp))
            }
        }

        return RevenueStats(
            totalRevenue: totalRev,
            collectedRevenue: collected,
            pendingRevenue: pending,
            totalExpenses: totalExp,
            netProfit: totalRev - totalExp,
            orderCount: validOrders.count,
            deliveredCount: delivered,
            cancelledCount: cancelled,
            buckets: buckets
        )
    }

    // MARK: - Share / Export / Backup

    func buildOrderShareText(_ order: FlowerOrder) -> String {
        var lines: [String] = []
        lines.append("🌸 \(settings.shopName.uppercased()) · PHIẾU ĐƠN HOA")
        lines.append("• Mã đơn: \(order.orderCode)")
        lines.append("• Giao lúc: \(Formatters.dateTime(order.deliveryDate))")
        lines.append("• Người nhận: \(order.recipientName)" + (order.recipientPhone.isEmpty ? "" : " (\(order.recipientPhone))"))
        if !order.address.isEmpty { lines.append("• Địa chỉ: \(order.address)") }
        if !order.bouquetTitle.isEmpty { lines.append("• Mẫu hoa: \(order.bouquetTitle)") }
        lines.append("• Tổng cộng: \(Formatters.krw(order.totalAmount))")
        lines.append("• Thanh toán: \(order.paymentStatus.label) (\(Formatters.krw(order.collectedAmount)))")
        if order.remainingAmount > 0 && order.status != .cancelled {
            lines.append("• Còn lại: \(Formatters.krw(order.remainingAmount))")
        }
        lines.append("• Trạng thái: \(order.status.label)")
        if !order.cardMessage.isEmpty { lines.append("• Lời chúc: \"\(order.cardMessage)\"") }
        if !order.note.isEmpty { lines.append("• Ghi chú: \(order.note)") }
        return lines.joined(separator: "\n")
    }

    func exportBackupJSON() -> Data? {
        let payload = ShopBackupPayload(settings: settings, orders: orders, expenses: expenses)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        return try? encoder.encode(payload)
    }

    func importBackupJSON(_ data: Data) -> Bool {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let payload = try? decoder.decode(ShopBackupPayload.self, from: data) else {
            showToast("File sao lưu không hợp lệ")
            return false
        }
        settings = payload.settings
        orders = payload.orders.sorted { $0.deliveryDate < $1.deliveryDate }
        expenses = payload.expenses.sorted { $0.date > $1.date }
        persist()
        ReminderManager.shared.rescheduleAll(orders: orders, settings: settings)
        showToast("Đã khôi phục \(orders.count) đơn và \(expenses.count) khoản chi")
        return true
    }

    func buildCSV() -> String {
        var rows = ["\u{FEFF}Mã đơn,Ngày giao,Giờ giao,Người nhận,SĐT,Địa chỉ,Mẫu hoa,Tổng tiền (KRW),Đã thu,Trạng thái,Thanh toán"]
        for o in orders {
            let cols = [
                o.orderCode,
                Formatters.fullDate(o.deliveryDate),
                Formatters.time(o.deliveryDate),
                o.recipientName,
                o.recipientPhone,
                o.address.replacingOccurrences(of: ",", with: " "),
                o.bouquetTitle.replacingOccurrences(of: ",", with: " "),
                "\(o.totalAmount)",
                "\(o.collectedAmount)",
                o.status.label,
                o.paymentStatus.label
            ]
            rows.append(cols.joined(separator: ","))
        }
        return rows.joined(separator: "\n")
    }

    // MARK: - Sample Data

    func seedSampleData() {
        let now = Date()
        let cal = Calendar.current
        let samples: [FlowerOrder] = [
            FlowerOrder(
                orderCode: "TB-01",
                recipientName: "Chị Minh Anh",
                recipientPhone: "010-2345-6789",
                address: "Gangnam-gu, Seoul",
                senderName: "Anh Tuấn",
                bouquetTitle: "Bó Hồng Kem Pastel Size L",
                bouquetPrice: 65000,
                shippingFee: 3000,
                depositAmount: 34000,
                paymentStatus: .deposit,
                paymentMethod: .bankTransfer,
                status: .preparing,
                deliveryDate: cal.date(byAdding: .hour, value: 3, to: now) ?? now,
                cardMessage: "Chúc em sinh nhật thật rực rỡ và bình an nhé!",
                note: "Gói giấy kem lụa, nơ ruy băng nâu nhạt",
                tags: ["Sinh nhật"],
                photoPaths: ["sample_bouquet_1"],
                isSample: true
            ),
            FlowerOrder(
                orderCode: "TB-02",
                recipientName: "Cô Lan Hương",
                recipientPhone: "010-8877-1122",
                address: "Mapo-gu, Seoul",
                senderName: "Nhóm bạn cũ",
                bouquetTitle: "Giỏ Hoa Tulip & Mẫu Đơn",
                bouquetPrice: 85000,
                shippingFee: 3000,
                depositAmount: 88000,
                paymentStatus: .paid,
                paymentMethod: .bankTransfer,
                status: .pending,
                deliveryDate: cal.date(byAdding: .hour, value: 6, to: now) ?? now,
                cardMessage: "Chúc mừng khai trương hồng phát!",
                note: "Chụp ảnh gửi khách trước khi giao",
                tags: ["Khai trương"],
                photoPaths: ["sample_bouquet_2"],
                isSample: true
            ),
            FlowerOrder(
                orderCode: "TB-03",
                recipientName: "Bạn Thảo Vy",
                recipientPhone: "010-5566-9988",
                address: "Yongsan-gu, Seoul",
                bouquetTitle: "Bó Baby Trắng & Hồng Phấn",
                bouquetPrice: 52000,
                shippingFee: 3000,
                depositAmount: 55000,
                paymentStatus: .paid,
                paymentMethod: .cash,
                status: .delivered,
                deliveryDate: cal.date(byAdding: .day, value: -1, to: now) ?? now,
                cardMessage: "Kỷ niệm 2 năm bên nhau ♡",
                tags: ["Kỷ niệm"],
                photoPaths: ["sample_bouquet_3"],
                isSample: true
            )
        ]

        let sampleExpenses: [Expense] = [
            Expense(title: "Nhập hoa hồng & tulip chợ đầu mối", amount: 68000, category: .flowers, date: now, isSample: true),
            Expense(title: "Giấy gói Hàn Quốc & ruy băng", amount: 22000, category: .wrapping, date: cal.date(byAdding: .day, value: -1, to: now) ?? now, isSample: true)
        ]

        orders.append(contentsOf: samples)
        orders.sort { $0.deliveryDate < $1.deliveryDate }
        expenses.append(contentsOf: sampleExpenses)
        settings.seededSampleData = true
        persist()
    }

    func removeSampleData() {
        for o in orders where o.isSample {
            ReminderManager.shared.cancelOrderReminder(orderId: o.id)
        }
        orders.removeAll { $0.isSample }
        expenses.removeAll { $0.isSample }
        persist()
        showToast("Đã xoá dữ liệu mẫu")
    }

    func restoreSampleData() {
        removeSampleData()
        seedSampleData()
        ReminderManager.shared.rescheduleAll(orders: orders, settings: settings)
        showToast("Đã tải lại dữ liệu mẫu")
    }

    func clearAllData() {
        for o in orders {
            ReminderManager.shared.cancelOrderReminder(orderId: o.id)
        }
        orders.removeAll()
        expenses.removeAll()
        persist()
        showToast("Đã xoá toàn bộ dữ liệu")
    }
}
