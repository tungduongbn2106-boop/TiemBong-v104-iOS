import SwiftUI

struct OrderDetailView: View {
    let orderId: String
    @Bindable var store: ShopStore
    let onEdit: (FlowerOrder) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var showDeleteConfirm = false
    @State private var fullScreenPhotoIndex: Int? = nil

    private var order: FlowerOrder? {
        store.order(byId: orderId)
    }

    var body: some View {
        ZStack {
            BeigeColors.linenBg.ignoresSafeArea()

            if let order {
                VStack(spacing: 0) {
                    // Top Bar
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(BeigeColors.espresso)
                                .frame(width: 36, height: 36)
                                .background(BeigeColors.oatmeal)
                                .clipShape(Circle())
                        }

                        Spacer()

                        VStack(spacing: 2) {
                            Text(order.orderCode)
                                .font(.bodySans(12, weight: .semibold))
                                .foregroundStyle(BeigeColors.terracotta)
                            Text("Chi tiết đơn hoa")
                                .font(.displaySerif(16, weight: .semibold))
                                .foregroundStyle(BeigeColors.espresso)
                        }

                        Spacer()

                        ShareLink(item: store.buildOrderShareText(order)) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(BeigeColors.espresso)
                                .frame(width: 36, height: 36)
                                .background(BeigeColors.oatmeal)
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 14) {
                            // Photo Gallery
                            if !order.photoPaths.isEmpty {
                                TabView {
                                    ForEach(Array(order.photoPaths.enumerated()), id: \.offset) { idx, path in
                                        Group {
                                            if let img = store.loadPhotoImage(path: path) {
                                                Image(uiImage: img)
                                                    .resizable()
                                                    .scaledToFill()
                                            } else {
                                                BeigeColors.oatmeal
                                                    .overlay(
                                                        Image(systemName: "camera.macro")
                                                            .font(.system(size: 36))
                                                            .foregroundStyle(BeigeColors.taupe)
                                                    )
                                            }
                                        }
                                        .frame(height: 230)
                                        .clipped()
                                        .onTapGesture { fullScreenPhotoIndex = idx }
                                    }
                                }
                                .frame(height: 230)
                                .tabViewStyle(.page)
                                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(BeigeColors.sandBorder, lineWidth: 1)
                                )
                            }

                            // Title + Badges Card
                            BeigeCard {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(order.bouquetTitle.isEmpty ? "Đơn hoa \(order.orderCode)" : order.bouquetTitle)
                                            .font(.displaySerif(21, weight: .semibold))
                                            .foregroundStyle(BeigeColors.espresso)
                                        HStack(spacing: 8) {
                                            StatusPillView(status: order.status)
                                            PaymentPillView(paymentStatus: order.paymentStatus)
                                        }
                                    }
                                    Spacer()
                                }

                                if !order.tags.isEmpty {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 6) {
                                            ForEach(order.tags, id: \.self) { tag in
                                                Text(tag)
                                                    .font(.bodySans(11, weight: .medium))
                                                    .foregroundStyle(BeigeColors.terracottaDark)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 4)
                                                    .background(BeigeColors.terracottaSoft)
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    }
                                    .padding(.top, 10)
                                }
                            }

                            // LUXURY 3-STEP STATUS SECTION
                            BeigeCard {
                                LuxuryOrderStatusSection(
                                    order: order,
                                    onSelectPayment: { pct in
                                        store.updateOrderPayment(orderId: order.id, percentage: pct)
                                    },
                                    onSelectStatus: { st in
                                        store.updateOrderStatus(orderId: order.id, status: st)
                                    }
                                )
                            }

                            // Delivery Schedule & Bell Reminder Card
                            BeigeCard {
                                HStack(spacing: 12) {
                                    Circle()
                                        .fill(BeigeColors.terracottaSoft)
                                        .frame(width: 40, height: 40)
                                        .overlay(
                                            Image(systemName: "clock")
                                                .font(.system(size: 17, weight: .medium))
                                                .foregroundStyle(BeigeColors.terracotta)
                                        )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Lịch giao hoa")
                                            .font(.bodySans(11, weight: .medium))
                                            .foregroundStyle(BeigeColors.taupe)
                                        Text("\(Formatters.relativeDay(order.deliveryDate)) · \(Formatters.time(order.deliveryDate))")
                                            .font(.bodySans(15, weight: .semibold))
                                            .foregroundStyle(BeigeColors.espresso)
                                        Text(Formatters.fullDate(order.deliveryDate))
                                            .font(.bodySans(12))
                                            .foregroundStyle(BeigeColors.taupe)
                                    }
                                    Spacer()
                                }

                                Divider()
                                    .overlay(BeigeColors.oatmeal)
                                    .padding(.vertical, 12)

                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Chuông nhắc trước giờ giao")
                                            .font(.bodySans(13.5, weight: .semibold))
                                            .foregroundStyle(BeigeColors.espresso)
                                        Text(reminderDescription(for: order))
                                            .font(.bodySans(12))
                                            .foregroundStyle(BeigeColors.taupe)
                                    }
                                    Spacer()
                                    Toggle("", isOn: Binding(
                                        get: { order.reminderEnabled },
                                        set: { _ in store.toggleOrderReminder(orderId: order.id) }
                                    ))
                                    .labelsHidden()
                                    .tint(BeigeColors.terracotta)
                                    .disabled(!order.status.isActive)
                                }
                            }

                            // Recipient & Delivery Info Card
                            BeigeCard {
                                Text("Người nhận & Giao hàng")
                                    .font(.bodySans(12, weight: .medium))
                                    .foregroundStyle(BeigeColors.taupe)
                                    .padding(.bottom, 10)

                                infoRow(
                                    icon: "person",
                                    label: "Người nhận",
                                    value: order.recipientPhone.isEmpty
                                        ? order.recipientName
                                        : "\(order.recipientName) · \(order.recipientPhone)"
                                )

                                if !order.address.isEmpty {
                                    Spacer().frame(height: 10)
                                    infoRow(icon: "mappin.and.ellipse", label: "Địa chỉ giao", value: order.address)
                                }

                                if !order.senderName.isEmpty || !order.senderPhone.isEmpty {
                                    Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 10)
                                    let sender = [order.senderName, order.senderPhone]
                                        .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                                        .joined(separator: " · ")
                                    infoRow(icon: "camera.macro", label: "Người đặt (khách hàng)", value: sender)
                                }

                                if !order.recipientPhone.isEmpty || !order.address.isEmpty {
                                    HStack(spacing: 8) {
                                        if !order.recipientPhone.isEmpty {
                                            smallChip(icon: "phone", title: "Gọi nhận") {
                                                let clean = order.recipientPhone.filter { "0123456789+".contains($0) }
                                                if let url = URL(string: "tel://\(clean)") {
                                                    UIApplication.shared.open(url)
                                                }
                                            }
                                        }
                                        if !order.address.isEmpty {
                                            smallChip(icon: "map", title: "Mở bản đồ") {
                                                if let encoded = order.address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
                                                   let url = URL(string: "maps://?q=\(encoded)") {
                                                    UIApplication.shared.open(url)
                                                }
                                            }
                                        }
                                    }
                                    .padding(.top, 12)
                                }
                            }

                            // Card Message
                            if !order.cardMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                BeigeCard(containerColor: Color(hex: 0xFFFCF0), borderColor: BeigeColors.sandStrong) {
                                    HStack {
                                        Text("Lời chúc trên thiệp")
                                            .font(.bodySans(12, weight: .medium))
                                            .foregroundStyle(BeigeColors.terracotta)
                                        Spacer()
                                        smallChip(icon: "doc.on.doc", title: "Sao chép") {
                                            UIPasteboard.general.string = order.cardMessage
                                            store.showToast("Đã sao chép lời chúc")
                                        }
                                    }
                                    .padding(.bottom, 8)
                                    Text("“\(order.cardMessage)”")
                                        .font(.displaySerif(16, weight: .regular, italic: true))
                                        .foregroundStyle(BeigeColors.espresso)
                                        .lineSpacing(4)
                                }
                            }

                            // Note
                            if !order.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                BeigeCard {
                                    Text("Ghi chú đơn hoa")
                                        .font(.bodySans(12, weight: .medium))
                                        .foregroundStyle(BeigeColors.taupe)
                                        .padding(.bottom, 6)
                                    Text(order.note)
                                        .font(.bodySans(14))
                                        .foregroundStyle(BeigeColors.espresso)
                                }
                            }

                            // Price Summary Card
                            BeigeCard {
                                Text("Thanh toán (\(order.paymentMethod.label))")
                                    .font(.bodySans(12, weight: .medium))
                                    .foregroundStyle(BeigeColors.taupe)
                                    .padding(.bottom, 10)

                                priceRow("Giá mẫu hoa", Formatters.krw(order.bouquetPrice))
                                if order.shippingFee > 0 {
                                    priceRow("Phí giao hoa", Formatters.krw(order.shippingFee))
                                }
                                if order.discount > 0 {
                                    priceRow("Giảm giá", "-\(Formatters.krw(order.discount))", valueColor: BeigeColors.sage)
                                }
                                Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 8)
                                priceRow("Tổng cộng", Formatters.krw(order.totalAmount), bold: true)
                                priceRow("Đã thu", Formatters.krw(order.collectedAmount), valueColor: BeigeColors.sage)
                                if order.remainingAmount > 0 && order.status != .cancelled {
                                    priceRow("Còn lại", Formatters.krw(order.remainingAmount), valueColor: BeigeColors.clayRed, bold: true)
                                }
                            }

                            // Delete button
                            Button(role: .destructive) {
                                showDeleteConfirm = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "trash")
                                    Text("Xoá đơn hàng này")
                                }
                                .font(.bodySans(13, weight: .medium))
                                .foregroundStyle(BeigeColors.clayRed)
                                .padding(.vertical, 10)
                            }
                            .padding(.bottom, 20)
                        }
                        .padding(.horizontal, 16)
                    }

                    // Bottom Action Bar
                    HStack(spacing: 10) {
                        Button {
                            onEdit(order)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "pencil")
                                Text("Sửa đơn")
                            }
                            .font(.bodySans(14, weight: .semibold))
                            .foregroundStyle(BeigeColors.espresso)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(BeigeColors.ivoryCard)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(BeigeColors.sandStrong, lineWidth: 1))
                        }

                        if let nextStatus = order.status.nextAction, let nextLabel = order.status.nextActionLabel {
                            Button {
                                store.updateOrderStatus(orderId: order.id, status: nextStatus)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark")
                                    Text(nextLabel)
                                }
                                .font(.bodySans(14, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(BeigeColors.terracotta)
                                .clipShape(Capsule())
                            }
                        } else {
                            ShareLink(item: store.buildOrderShareText(order)) {
                                HStack(spacing: 6) {
                                    Image(systemName: "square.and.arrow.up")
                                    Text("Gửi phiếu đơn")
                                }
                                .font(.bodySans(14, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(BeigeColors.sage)
                                .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(BeigeColors.linenBg)
                }
                .alert("Xoá đơn hàng?", isPresented: $showDeleteConfirm) {
                    Button("Huỷ", role: .cancel) {}
                    Button("Xoá vĩnh viễn", role: .destructive) {
                        store.deleteOrder(orderId: order.id)
                        dismiss()
                    }
                } message: {
                    Text("Đơn của \(order.recipientName) và lịch nhắc liên quan sẽ bị xoá vĩnh viễn.")
                }
                .fullScreenCover(isPresented: Binding(
                    get: { fullScreenPhotoIndex != nil },
                    set: { if !$0 { fullScreenPhotoIndex = nil } }
                )) {
                    ZStack(alignment: .topTrailing) {
                        Color.black.ignoresSafeArea()
                        TabView(selection: Binding(
                            get: { fullScreenPhotoIndex ?? 0 },
                            set: { fullScreenPhotoIndex = $0 }
                        )) {
                            ForEach(Array(order.photoPaths.enumerated()), id: \.offset) { idx, path in
                                if let img = store.loadPhotoImage(path: path) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFit()
                                        .tag(idx)
                                }
                            }
                        }
                        .tabViewStyle(.page)

                        Button {
                            fullScreenPhotoIndex = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.white.opacity(0.9))
                                .padding(20)
                        }
                    }
                }
            } else {
                Text("Không tìm thấy đơn hàng")
                    .font(.bodySans(15))
                    .foregroundStyle(BeigeColors.taupe)
            }
        }
    }

    private func reminderDescription(for order: FlowerOrder) -> String {
        if !order.status.isActive {
            return "Đơn đã hoàn tất/huỷ nên không nhắc."
        }
        if !order.reminderEnabled {
            return "Đang tắt nhắc cho đơn này"
        }
        if let custom = order.customReminderDate {
            return "Nhắc lúc \(Formatters.dateTime(custom))"
        }
        let fire = order.deliveryDate.addingTimeInterval(-Double(order.reminderMinutesBefore) * 60)
        return "Trước \(ReminderLeadOptions.label(for: order.reminderMinutesBefore)) (\(Formatters.time(fire)))"
    }

    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(BeigeColors.terracotta)
                .frame(width: 20, alignment: .center)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.bodySans(11, weight: .medium))
                    .foregroundStyle(BeigeColors.taupe)
                Text(value)
                    .font(.bodySans(14.5))
                    .foregroundStyle(BeigeColors.espresso)
            }
        }
    }

    private func smallChip(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(.bodySans(11.5, weight: .medium))
            }
            .foregroundStyle(BeigeColors.espresso)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(BeigeColors.oatmeal)
            .clipShape(Capsule())
        }
    }

    private func priceRow(_ label: String, _ value: String, valueColor: Color = BeigeColors.espresso, bold: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.bodySans(bold ? 14 : 13.5, weight: bold ? .semibold : .regular))
                .foregroundStyle(bold ? BeigeColors.espresso : BeigeColors.taupe)
            Spacer()
            Text(value)
                .font(.bodySans(bold ? 15 : 13.5, weight: bold ? .bold : .medium))
                .foregroundStyle(valueColor)
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Luxury 3-Step Order Status Timeline

struct LuxuryOrderStatusSection: View {
    let order: FlowerOrder
    let onSelectPayment: (Int) -> Void
    let onSelectStatus: (OrderStatus) -> Void

    private var isPaid50: Bool { order.paymentStatus == .deposit }
    private var isPaid100: Bool { order.paymentStatus == .paid }
    private var step1Done: Bool { isPaid50 || isPaid100 }
    private var step2Done: Bool { order.status == .preparing || order.status == .delivering || order.status == .delivered }
    private var step3Done: Bool { order.status == .delivered }
    private var isCancelled: Bool { order.status == .cancelled }

    private var completedSteps: Int {
        (step1Done ? 1 : 0) + (step2Done ? 1 : 0) + (step3Done ? 1 : 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(step3Done ? BeigeColors.sage : BeigeColors.terracotta)
                        .frame(width: 7, height: 7)
                    Text("Cập nhật trạng thái")
                        .font(.displaySerif(17, weight: .semibold))
                        .foregroundStyle(BeigeColors.espresso)
                }

                Spacer()

                let badgeBg = isCancelled ? BeigeColors.clayRedSoft : (step3Done ? BeigeColors.sageSoft : BeigeColors.terracottaSoft)
                let badgeFg = isCancelled ? BeigeColors.clayRed : (step3Done ? BeigeColors.sage : BeigeColors.terracottaDark)
                let badgeText = isCancelled ? "Đã huỷ" : (step3Done ? "Hoàn tất" : "\(completedSteps)/3 bước")

                Text(badgeText)
                    .font(.bodySans(11, weight: .semibold))
                    .foregroundStyle(badgeFg)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(badgeBg)
                    .clipShape(Capsule())
            }

            Divider()
                .overlay(BeigeColors.oatmeal)
                .padding(.vertical, 12)

            // STEP 1: Nhận tiền (50% hoặc 100%)
            HStack(alignment: .top, spacing: 12) {
                timelineRail(
                    stepNumber: "1",
                    isDone: step1Done,
                    isActive: !step1Done && !isCancelled,
                    doneColor: isPaid100 ? BeigeColors.sage : BeigeColors.ochre,
                    showLine: true,
                    lineActive: step1Done
                )

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Nhận tiền")
                            .font(.bodySans(14, weight: .semibold))
                            .foregroundStyle(BeigeColors.espresso)
                        Spacer()
                        Text(isPaid100 ? "Đã thanh toán 100%" : (isPaid50 ? "Đã cọc 50%" : "Chọn mức đã thu"))
                            .font(.bodySans(11.5, weight: step1Done ? .semibold : .regular))
                            .foregroundStyle(isPaid100 ? BeigeColors.sage : (isPaid50 ? BeigeColors.ochre : BeigeColors.driftwood))
                    }

                    HStack(spacing: 10) {
                        paymentPill(
                            label: "50%",
                            sublabel: "Đặt cọc",
                            selected: isPaid50,
                            selectedColor: BeigeColors.ochre
                        ) {
                            onSelectPayment(50)
                        }
                        paymentPill(
                            label: "100%",
                            sublabel: "Thanh toán đủ",
                            selected: isPaid100,
                            selectedColor: BeigeColors.sage
                        ) {
                            onSelectPayment(100)
                        }
                    }
                }
                .padding(.bottom, 14)
            }

            // STEP 2: Đã bó hoa xong
            HStack(alignment: .top, spacing: 12) {
                timelineRail(
                    stepNumber: "2",
                    isDone: step2Done,
                    isActive: step1Done && !step2Done && !isCancelled,
                    doneColor: BeigeColors.sage,
                    showLine: true,
                    lineActive: step2Done
                )

                stepActionTile(
                    title: "Đã bó hoa xong",
                    subtitle: step2Done ? "Hoàn thiện bó hoa · Sẵn sàng gửi" : "Chạm để xác nhận đã bó xong",
                    isDone: step2Done,
                    isFinalComplete: false,
                    icon: "camera.macro"
                ) {
                    onSelectStatus(.preparing)
                }
                .padding(.bottom, 14)
            }

            // STEP 3: Đã gửi hoa
            HStack(alignment: .top, spacing: 12) {
                timelineRail(
                    stepNumber: "3",
                    isDone: step3Done,
                    isActive: step2Done && !step3Done && !isCancelled,
                    doneColor: BeigeColors.sage,
                    showLine: false,
                    lineActive: false
                )

                stepActionTile(
                    title: "Đã gửi hoa",
                    subtitle: step3Done ? "Đơn hoa đã bàn giao hoàn tất" : "Chạm để xác nhận đã gửi hoa",
                    isDone: step3Done,
                    isFinalComplete: step3Done,
                    icon: "arrow.right"
                ) {
                    onSelectStatus(.delivered)
                }
            }

            if !step3Done {
                HStack {
                    Spacer()
                    Button {
                        onSelectStatus(isCancelled ? .pending : .cancelled)
                    } label: {
                        Text(isCancelled ? "Khôi phục đơn" : "Huỷ đơn này")
                            .font(.bodySans(11.5, weight: .medium))
                            .foregroundStyle(isCancelled ? BeigeColors.terracotta : BeigeColors.driftwood)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                    }
                }
                .padding(.top, 10)
            }
        }
    }

    private func timelineRail(
        stepNumber: String,
        isDone: Bool,
        isActive: Bool,
        doneColor: Color,
        showLine: Bool,
        lineActive: Bool
    ) -> some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(isDone ? doneColor : (isActive ? BeigeColors.terracottaSoft : BeigeColors.ivoryCard))
                    .frame(width: 24, height: 24)
                    .overlay(
                        Circle().stroke(
                            isDone ? doneColor : (isActive ? BeigeColors.terracotta : BeigeColors.sandStrong),
                            lineWidth: 1.2
                        )
                    )

                if isDone {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Text(stepNumber)
                        .font(.bodySans(11, weight: .semibold))
                        .foregroundStyle(isActive ? BeigeColors.terracottaDark : BeigeColors.taupe)
                }
            }

            if showLine {
                Rectangle()
                    .fill(lineActive ? BeigeColors.sage.opacity(0.45) : BeigeColors.sandBorder)
                    .frame(width: 1.5)
                    .frame(minHeight: 36, maxHeight: .infinity)
            }
        }
        .frame(width: 26)
    }

    private func paymentPill(
        label: String,
        sublabel: String,
        selected: Bool,
        selectedColor: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                }
                VStack(spacing: 1) {
                    Text(label)
                        .font(.bodySans(14, weight: .bold))
                        .foregroundStyle(selected ? .white : BeigeColors.espresso)
                    Text(sublabel)
                        .font(.bodySans(10.5))
                        .foregroundStyle(selected ? .white.opacity(0.88) : BeigeColors.taupe)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(selected ? selectedColor : BeigeColors.creamSoft)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(selected ? Color.clear : BeigeColors.sandBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func stepActionTile(
        title: String,
        subtitle: String,
        isDone: Bool,
        isFinalComplete: Bool,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        let bg = isFinalComplete ? BeigeColors.sage : (isDone ? BeigeColors.sageSoft : BeigeColors.creamSoft)
        let border = isFinalComplete ? Color.clear : (isDone ? BeigeColors.sage.opacity(0.35) : BeigeColors.sandBorder)
        let titleColor = isFinalComplete ? Color.white : (isDone ? BeigeColors.sage : BeigeColors.espresso)
        let subColor = isFinalComplete ? Color.white.opacity(0.86) : (isDone ? BeigeColors.sage.opacity(0.82) : BeigeColors.taupe)

        return Button(action: action) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.bodySans(14, weight: .semibold))
                        .foregroundStyle(titleColor)
                    Text(subtitle)
                        .font(.bodySans(11.5))
                        .foregroundStyle(subColor)
                }
                Spacer()
                if isDone {
                    Circle()
                        .fill(isFinalComplete ? Color.white.opacity(0.22) : BeigeColors.sage)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                        )
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(BeigeColors.terracotta.opacity(0.75))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
