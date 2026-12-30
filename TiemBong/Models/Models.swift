import Foundation

enum OrderStatus: String, Codable, CaseIterable, Identifiable {
    case pending = "PENDING"
    case preparing = "PREPARING"
    case delivering = "DELIVERING"
    case delivered = "DELIVERED"
    case cancelled = "CANCELLED"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .pending: return "Mới nhận"
        case .preparing, .delivering: return "Đã bó hoa xong"
        case .delivered: return "Đã gửi hoa"
        case .cancelled: return "Đã huỷ"
        }
    }

    var shortLabel: String {
        switch self {
        case .pending: return "Mới"
        case .preparing, .delivering: return "Đã bó xong"
        case .delivered: return "Đã gửi"
        case .cancelled: return "Huỷ"
        }
    }

    var nextAction: OrderStatus? {
        switch self {
        case .pending: return .preparing
        case .preparing, .delivering: return .delivered
        case .delivered, .cancelled: return nil
        }
    }

    var nextActionLabel: String? {
        switch self {
        case .pending: return "Đã bó hoa xong"
        case .preparing, .delivering: return "Đã gửi hoa"
        case .delivered, .cancelled: return nil
        }
    }

    var isActive: Bool {
        self != .delivered && self != .cancelled
    }
}

enum PaymentStatus: String, Codable, CaseIterable, Identifiable {
    case unpaid = "UNPAID"
    case deposit = "DEPOSIT"
    case paid = "PAID"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .unpaid: return "Chưa thu"
        case .deposit: return "Đã cọc"
        case .paid: return "Đã thanh toán"
        }
    }
}

enum PaymentMethod: String, Codable, CaseIterable, Identifiable {
    case bankTransfer = "BANK_TRANSFER"
    case cod = "COD"
    case cash = "CASH"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bankTransfer: return "Chuyển khoản"
        case .cod: return "COD thu hộ"
        case .cash: return "Tiền mặt"
        }
    }
}

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case flowers = "FLOWERS"
    case wrapping = "WRAPPING"
    case delivery = "DELIVERY"
    case other = "OTHER"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .flowers: return "Hoa tươi"
        case .wrapping: return "Giấy gói & phụ liệu"
        case .delivery: return "Phí ship ngoài"
        case .other: return "Chi phí khác"
        }
    }
}

enum FloristTags {
    static let presets: [String] = [
        "Sinh nhật", "Khai trương", "Kỷ niệm", "Tỏ tình",
        "Tốt nghiệp", "Cưới hỏi", "Thăm hỏi", "Đơn gấp"
    ]
}

enum ReminderLeadOptions {
    static let options: [(minutes: Int, label: String)] = [
        (15, "15 phút"),
        (30, "30 phút"),
        (60, "1 giờ"),
        (120, "2 giờ"),
        (180, "3 giờ"),
        (1440, "1 ngày")
    ]

    static func label(for minutes: Int) -> String {
        if let found = options.first(where: { $0.minutes == minutes }) {
            return found.label
        }
        if minutes >= 60 && minutes % 60 == 0 {
            return "\(minutes / 60) giờ"
        }
        return "\(minutes) phút"
    }
}

struct FlowerOrder: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString
    var orderCode: String = ""
    var recipientName: String = ""
    var recipientPhone: String = ""
    var address: String = ""
    var senderName: String = ""
    var senderPhone: String = ""
    var bouquetTitle: String = ""
    var bouquetPrice: Int64 = 0
    var shippingFee: Int64 = 3000
    var discount: Int64 = 0
    var depositAmount: Int64 = 0
    var paymentStatus: PaymentStatus = .unpaid
    var paymentMethod: PaymentMethod = .bankTransfer
    var status: OrderStatus = .pending
    var deliveryDate: Date = Date().addingTimeInterval(3600 * 3)
    var reminderEnabled: Bool = true
    var reminderMinutesBefore: Int = 60
    var customReminderDate: Date? = nil
    var cardMessage: String = ""
    var note: String = ""
    var tags: [String] = []
    var photoPaths: [String] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var isSample: Bool = false

    var totalAmount: Int64 {
        max((bouquetPrice + shippingFee) - discount, 0)
    }

    var collectedAmount: Int64 {
        if status == .cancelled { return 0 }
        switch paymentStatus {
        case .paid: return totalAmount
        case .deposit: return min(max(depositAmount, 0), totalAmount)
        case .unpaid: return 0
        }
    }

    var remainingAmount: Int64 {
        if status == .cancelled { return 0 }
        return max(totalAmount - collectedAmount, 0)
    }

    var effectiveReminderDate: Date? {
        guard reminderEnabled && status.isActive else { return nil }
        if let custom = customReminderDate { return custom }
        return deliveryDate.addingTimeInterval(-Double(reminderMinutesBefore) * 60.0)
    }

    var primaryPhoto: String? {
        photoPaths.first
    }
}

struct Expense: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString
    var title: String
    var amount: Int64
    var category: ExpenseCategory
    var date: Date = Date()
    var note: String = ""
    var isSample: Bool = false
}

struct AppSettings: Codable, Equatable {
    var shopName: String = "Tiệm Bông"
    var ownerName: String = "Chủ tiệm"
    var defaultReminderMinutes: Int = 60
    var dailySummaryEnabled: Bool = true
    var dailySummaryHour: Int = 7
    var dailySummaryMinute: Int = 30
    var defaultShippingFee: Int64 = 3000
    var seededSampleData: Bool = false
}

enum OrderFilter: String, CaseIterable, Identifiable {
    case all = "Tất cả"
    case today = "Hôm nay"
    case active = "Đang xử lý"
    case unpaid = "Chưa thu đủ"
    case delivered = "Đã gửi hoa"

    var id: String { rawValue }
}

enum RevenuePeriod: String, CaseIterable, Identifiable {
    case week = "Tuần"
    case month = "Tháng"
    case year = "Năm"
    case all = "Tất cả"

    var id: String { rawValue }
}

struct ChartBucket: Identifiable {
    let id = UUID()
    let label: String
    let revenue: Int64
    let expense: Int64
}

struct RevenueStats {
    let totalRevenue: Int64
    let collectedRevenue: Int64
    let pendingRevenue: Int64
    let totalExpenses: Int64
    let netProfit: Int64
    let orderCount: Int
    let deliveredCount: Int
    let cancelledCount: Int
    let buckets: [ChartBucket]
}

enum Formatters {
    private static let krwFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "ko_KR")
        return f
    }()

    private static let timeFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static let shortDateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd/MM"
        return f
    }()

    private static let fullDateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd/MM/yyyy"
        return f
    }()

    private static let dateTimeFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm · dd/MM/yyyy"
        return f
    }()

    static func krw(_ amount: Int64) -> String {
        let sign = amount < 0 ? "-" : ""
        let absVal = abs(amount)
        let formatted = krwFormatter.string(from: NSNumber(value: absVal)) ?? "\(absVal)"
        return "\(sign)\(formatted) ₩"
    }

    static func krwCompact(_ amount: Int64) -> String {
        let sign = amount < 0 ? "-" : ""
        let absVal = abs(amount)
        if absVal >= 1_000_000_000 {
            return String(format: "%@%.1f tỷ₩", sign, Double(absVal) / 1e9)
        }
        if absVal >= 1_000_000 {
            if absVal % 1_000_000 == 0 {
                return "\(sign)\(absVal / 1_000_000)tr₩"
            }
            let s = String(format: "%@%.1ftr₩", sign, Double(absVal) / 1e6)
            return s.replacingOccurrences(of: ".", with: ",")
        }
        if absVal >= 1_000 {
            return "\(sign)\(absVal / 1_000)k₩"
        }
        return "\(sign)\(absVal)₩"
    }

    static func time(_ date: Date) -> String { timeFmt.string(from: date) }
    static func shortDate(_ date: Date) -> String { shortDateFmt.string(from: date) }
    static func fullDate(_ date: Date) -> String { fullDateFmt.string(from: date) }
    static func dateTime(_ date: Date) -> String { dateTimeFmt.string(from: date) }

    static func relativeDay(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Hôm nay" }
        if cal.isDateInTomorrow(date) { return "Ngày mai" }
        if cal.isDateInYesterday(date) { return "Hôm qua" }
        let weekday = cal.component(.weekday, from: date)
        let vnDay: String
        switch weekday {
        case 2: vnDay = "T2"
        case 3: vnDay = "T3"
        case 4: vnDay = "T4"
        case 5: vnDay = "T5"
        case 6: vnDay = "T6"
        case 7: vnDay = "T7"
        default: vnDay = "CN"
        }
        return "\(vnDay), \(shortDate(date))"
    }

    static func monthTitle(_ date: Date) -> String {
        let cal = Calendar.current
        let m = cal.component(.month, from: date)
        let y = cal.component(.year, from: date)
        return "Tháng \(m), \(y)"
    }

    static func buildOrderCode(index: Int, date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "ddMM"
        return String(format: "TB-%@-%02d", f.string(from: date), index)
    }
}
