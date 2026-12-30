import SwiftUI
import PhotosUI

struct OrderEditorView: View {
    @Bindable var store: ShopStore
    let existingOrder: FlowerOrder?
    let presetDate: Date?
    @Environment(\.dismiss) private var dismiss

    @State private var recipientName = ""
    @State private var recipientPhone = ""
    @State private var address = ""
    @State private var senderName = ""
    @State private var senderPhone = ""
    @State private var bouquetPriceText = ""
    @State private var shippingFeeText = ""
    @State private var deliveryDate = Date().addingTimeInterval(3600 * 3)
    @State private var photoPaths: [String] = []
    @State private var pickedItems: [PhotosPickerItem] = []

    private var bouquetPrice: Int64 { Int64(bouquetPriceText.filter(\.isNumber)) ?? 0 }
    private var shippingFee: Int64 { Int64(shippingFeeText.filter(\.isNumber)) ?? 0 }
    private var totalAmount: Int64 { max(bouquetPrice + shippingFee - (existingOrder?.discount ?? 0), 0) }
    private var reminderTime: Date { deliveryDate.addingTimeInterval(-180 * 60) } // Always 3 hours before

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    // 1. Photos from Device Album
                    BeigeCard {
                        HStack {
                            Text("Ảnh bó hoa (\(photoPaths.count)/6)")
                                .font(.bodySans(14, weight: .semibold))
                                .foregroundStyle(BeigeColors.espresso)
                            Spacer()
                            PhotosPicker(selection: $pickedItems, maxSelectionCount: max(1, 6 - photoPaths.count), matching: .images) {
                                HStack(spacing: 5) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                    Text("Album ảnh")
                                }
                                .font(.bodySans(12, weight: .semibold))
                                .foregroundStyle(BeigeColors.terracottaDark)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(BeigeColors.terracottaSoft)
                                .clipShape(Capsule())
                            }
                        }

                        if photoPaths.isEmpty {
                            PhotosPicker(selection: $pickedItems, maxSelectionCount: 6, matching: .images) {
                                VStack(spacing: 6) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                        .font(.system(size: 24))
                                        .foregroundStyle(BeigeColors.terracotta)
                                    Text("Chạm để lấy ảnh từ Album ảnh của máy")
                                        .font(.bodySans(12.5, weight: .medium))
                                        .foregroundStyle(BeigeColors.taupe)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 22)
                                .background(BeigeColors.creamSoft)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(BeigeColors.sandBorder, lineWidth: 1))
                            }
                            .padding(.top, 10)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(photoPaths, id: \.self) { path in
                                        ZStack(alignment: .topTrailing) {
                                            if let img = store.loadPhotoImage(path: path) {
                                                Image(uiImage: img)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 80, height: 80)
                                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                            }
                                            Button {
                                                photoPaths.removeAll { $0 == path }
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundStyle(.white, BeigeColors.espresso)
                                                    .offset(x: 4, y: -4)
                                            }
                                        }
                                    }
                                }
                                .padding(.top, 10)
                            }
                        }
                    }

                    // 2. Recipient Info (NO Tên mẫu / kiểu hoa)
                    BeigeCard {
                        sectionLabel("Thông tin người nhận")
                        beigeField("Tên người nhận *", text: $recipientName)
                        beigeField("SĐT người nhận", text: $recipientPhone, keyboard: .phonePad)
                        beigeField("Địa chỉ giao hoa", text: $address)

                        Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 10)
                        sectionLabel("Người đặt (tuỳ chọn)")
                        beigeField("Tên khách đặt", text: $senderName)
                        beigeField("SĐT khách đặt", text: $senderPhone, keyboard: .phonePad)
                    }

                    // 3. Delivery Schedule & Always-On 3-Hour Bell Reminder
                    BeigeCard {
                        sectionLabel("Lịch giao & Thông báo nhắc")
                        DatePicker("Ngày & giờ giao", selection: $deliveryDate)
                            .font(.bodySans(14))
                            .tint(BeigeColors.terracotta)

                        Spacer().frame(height: 10)

                        HStack(spacing: 10) {
                            Image(systemName: "bell.fill")
                                .foregroundStyle(BeigeColors.sage)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Luôn bật thông báo nhắc trước 3 giờ")
                                    .font(.bodySans(12.5, weight: .semibold))
                                    .foregroundStyle(BeigeColors.sage)
                                Text("Chuông báo sẽ reo lúc \(Formatters.time(reminderTime))")
                                    .font(.bodySans(11))
                                    .foregroundStyle(BeigeColors.sage.opacity(0.85))
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(BeigeColors.sageSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(BeigeColors.sage.opacity(0.28), lineWidth: 1))
                    }

                    // 4. Price only (NO discount, NO payment status, NO payment method)
                    BeigeCard {
                        sectionLabel("Giá tiền & Thanh toán")
                        beigeField("Giá bó hoa (₩)", text: $bouquetPriceText, keyboard: .numberPad)
                        beigeField("Phí giao hoa (₩)", text: $shippingFeeText, keyboard: .numberPad)

                        Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 8)
                        HStack {
                            Text("Tổng cộng")
                                .font(.bodySans(14, weight: .semibold))
                                .foregroundStyle(BeigeColors.espresso)
                            Spacer()
                            Text(Formatters.krw(totalAmount))
                                .font(.bodySans(17, weight: .bold))
                                .foregroundStyle(BeigeColors.terracottaDark)
                        }
                    }
                }
                .padding(16)
            }
            .background(BeigeColors.linenBg)
            .navigationTitle(existingOrder == nil ? "Thêm đơn hoa mới" : "Chỉnh sửa đơn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                        .foregroundStyle(BeigeColors.taupe)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu đơn") { saveAndClose() }
                        .font(.bodySans(15, weight: .semibold))
                        .foregroundStyle(BeigeColors.terracotta)
                        .disabled(recipientName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { populateInitialState() }
            .onChange(of: pickedItems) { _, newItems in
                Task {
                    for item in newItems {
                        if photoPaths.count < 6,
                           let data = try? await item.loadTransferable(type: Data.self),
                           let uiImg = UIImage(data: data),
                           let saved = store.savePhotoImage(uiImg) {
                            photoPaths.append(saved)
                        }
                    }
                    pickedItems = []
                }
            }
        }
    }

    private func populateInitialState() {
        if let o = existingOrder {
            recipientName = o.recipientName
            recipientPhone = o.recipientPhone
            address = o.address
            senderName = o.senderName
            senderPhone = o.senderPhone
            bouquetPriceText = o.bouquetPrice > 0 ? "\(o.bouquetPrice)" : ""
            shippingFeeText = "\(o.shippingFee)"
            deliveryDate = o.deliveryDate
            photoPaths = o.photoPaths
        } else {
            shippingFeeText = "\(store.settings.defaultShippingFee)"
            if let preset = presetDate {
                deliveryDate = preset
            }
        }
    }

    private func saveAndClose() {
        let order = FlowerOrder(
            id: existingOrder?.id ?? UUID().uuidString,
            orderCode: existingOrder?.orderCode ?? "",
            recipientName: recipientName.trimmingCharacters(in: .whitespacesAndNewlines),
            recipientPhone: recipientPhone.trimmingCharacters(in: .whitespacesAndNewlines),
            address: address.trimmingCharacters(in: .whitespacesAndNewlines),
            senderName: senderName.trimmingCharacters(in: .whitespacesAndNewlines),
            senderPhone: senderPhone.trimmingCharacters(in: .whitespacesAndNewlines),
            bouquetTitle: existingOrder?.bouquetTitle ?? "",
            bouquetPrice: bouquetPrice,
            shippingFee: shippingFee,
            discount: existingOrder?.discount ?? 0,
            depositAmount: existingOrder?.depositAmount ?? 0,
            paymentStatus: existingOrder?.paymentStatus ?? .unpaid,
            paymentMethod: existingOrder?.paymentMethod ?? .bankTransfer,
            status: existingOrder?.status ?? .pending,
            deliveryDate: deliveryDate,
            reminderEnabled: true,
            reminderMinutesBefore: 180,
            customReminderDate: nil,
            cardMessage: existingOrder?.cardMessage ?? "",
            note: existingOrder?.note ?? "",
            tags: existingOrder?.tags ?? [],
            photoPaths: photoPaths,
            createdAt: existingOrder?.createdAt ?? Date(),
            updatedAt: Date(),
            isSample: false
        )
        store.saveOrder(order)
        dismiss()
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.bodySans(13, weight: .semibold))
            .foregroundStyle(BeigeColors.espresso)
            .padding(.bottom, 8)
    }

    private func beigeField(_ placeholder: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        TextField(placeholder, text: text)
            .keyboardType(keyboard)
            .font(.bodySans(14))
            .foregroundStyle(BeigeColors.espresso)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(BeigeColors.creamSoft)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(BeigeColors.sandBorder, lineWidth: 1))
            .padding(.bottom, 8)
    }
}
