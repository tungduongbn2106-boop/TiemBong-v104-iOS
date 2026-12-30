import SwiftUI

enum BeigeColors {
    static let linenBg        = Color(hex: 0xF7F1E8)
    static let ivoryCard      = Color(hex: 0xFFFDF5)
    static let oatmeal        = Color(hex: 0xEFE5D8)
    static let creamSoft      = Color(hex: 0xFBF5EC)
    static let sandBorder     = Color(hex: 0xE2D7C0)
    static let sandStrong     = Color(hex: 0xD2C1A6)
    static let espresso       = Color(hex: 0x3B2D26)
    static let espressoLight  = Color(hex: 0x56433A)
    static let taupe          = Color(hex: 0x786B61)
    static let driftwood      = Color(hex: 0xA2968A)
    static let terracotta     = Color(hex: 0x9E6B52)
    static let terracottaDark = Color(hex: 0x83553F)
    static let terracottaSoft = Color(hex: 0xEFE1D5)
    static let sage           = Color(hex: 0x5E7A57)
    static let sageSoft       = Color(hex: 0xE5EFE1)
    static let ochre          = Color(hex: 0xAC8634)
    static let ochreSoft      = Color(hex: 0xF6EAD5)
    static let dustyRose      = Color(hex: 0xAB7468)
    static let dustyRoseSoft  = Color(hex: 0xF5E3DF)
    static let clayRed        = Color(hex: 0x9E4742)
    static let clayRedSoft    = Color(hex: 0xF5DFDF)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

extension Font {
    static func displaySerif(_ size: CGFloat, weight: Font.Weight = .semibold, italic: Bool = false) -> Font {
        if italic {
            return .custom("Lora-Italic", size: size)
        }
        return .custom("Lora-Medium", size: size).weight(weight)
    }

    static func bodySans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch weight {
        case .bold, .heavy, .black:
            return .custom("BeVietnamPro-Bold", size: size)
        case .semibold:
            return .custom("BeVietnamPro-SemiBold", size: size)
        case .medium:
            return .custom("BeVietnamPro-Medium", size: size)
        default:
            return .custom("BeVietnamPro-Regular", size: size)
        }
    }
}

struct StatusTone {
    let foreground: Color
    let background: Color
    let dot: Color
}

extension OrderStatus {
    var tone: StatusTone {
        switch self {
        case .pending:
            return StatusTone(foreground: BeigeColors.ochre, background: BeigeColors.ochreSoft, dot: BeigeColors.ochre)
        case .preparing, .delivering:
            return StatusTone(foreground: BeigeColors.terracotta, background: BeigeColors.terracottaSoft, dot: BeigeColors.terracotta)
        case .delivered:
            return StatusTone(foreground: BeigeColors.sage, background: BeigeColors.sageSoft, dot: BeigeColors.sage)
        case .cancelled:
            return StatusTone(foreground: BeigeColors.clayRed, background: BeigeColors.clayRedSoft, dot: BeigeColors.clayRed)
        }
    }
}

extension PaymentStatus {
    var tone: StatusTone {
        switch self {
        case .unpaid:
            return StatusTone(foreground: BeigeColors.clayRed, background: BeigeColors.clayRedSoft, dot: BeigeColors.clayRed)
        case .deposit:
            return StatusTone(foreground: BeigeColors.ochre, background: BeigeColors.ochreSoft, dot: BeigeColors.ochre)
        case .paid:
            return StatusTone(foreground: BeigeColors.sage, background: BeigeColors.sageSoft, dot: BeigeColors.sage)
        }
    }
}

struct BeigeCard<Content: View>: View {
    var containerColor: Color = BeigeColors.ivoryCard
    var borderColor: Color = BeigeColors.sandBorder
    var cornerRadius: CGFloat = 20
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(containerColor)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(borderColor, lineWidth: 1)
        )
    }
}

struct StatusPillView: View {
    let status: OrderStatus

    var body: some View {
        let t = status.tone
        HStack(spacing: 5) {
            Circle()
                .fill(t.dot)
                .frame(width: 6, height: 6)
            Text(status.shortLabel)
                .font(.bodySans(11, weight: .semibold))
                .foregroundStyle(t.foreground)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(t.background)
        .clipShape(Capsule())
    }
}

struct PaymentPillView: View {
    let paymentStatus: PaymentStatus

    var body: some View {
        let t = paymentStatus.tone
        Text(paymentStatus.label)
            .font(.bodySans(11, weight: .medium))
            .foregroundStyle(t.foreground)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(t.background)
            .clipShape(Capsule())
    }
}
