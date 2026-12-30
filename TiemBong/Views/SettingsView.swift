import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Bindable var store: ShopStore

    @State private var shopName = ""
    @State private var ownerName = ""
    @State private var defaultShippingText = ""
    @State private var defaultReminderMin = 60
    @State private var dailySummaryEnabled = true
    @State private var dailySummaryTime = Date()
    @State private var showImportPicker = false
    @State private var showClearConfirm = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Cài đặt")
                    .font(.displaySerif(25, weight: .semibold))
                    .foregroundStyle(BeigeColors.espresso)

                // Shop Profile
                BeigeCard {
                    Text("Thông tin tiệm hoa")
                        .font(.bodySans(12.5, weight: .semibold))
                        .foregroundStyle(BeigeColors.taupe)
                        .padding(.bottom, 8)

                    field("Tên tiệm hoa", text: $shopName)
                    field("Tên chủ tiệm", text: $ownerName)
                    field("Phí giao mặc định (₩)", text: $defaultShippingText, keyboard: .numberPad)

                    Button {
                        saveSettings()
                    } label: {
                        Text("Lưu thông tin tiệm")
                            .font(.bodySans(14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(BeigeColors.terracotta)
                            .clipShape(Capsule())
                    }
                    .padding(.top, 4)
                }

                // Notifications & Bell Sound
                BeigeCard {
                    Text("Thông báo & Tiếng chuông")
                        .font(.bodySans(12.5, weight: .semibold))
                        .foregroundStyle(BeigeColors.taupe)
                        .padding(.bottom, 8)

                    Picker("Nhắc trước mặc định", selection: $defaultReminderMin) {
                        ForEach(ReminderLeadOptions.options, id: \.minutes) { opt in
                            Text(opt.label).tag(opt.minutes)
                        }
                    }
                    .tint(BeigeColors.terracotta)

                    Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 8)

                    Toggle("Tóm tắt đơn buổi sáng", isOn: $dailySummaryEnabled)
                        .font(.bodySans(14))
                        .tint(BeigeColors.terracotta)

                    if dailySummaryEnabled {
                        DatePicker("Giờ gửi tóm tắt", selection: $dailySummaryTime, displayedComponents: .hourAndMinute)
                            .font(.bodySans(14))
                            .tint(BeigeColors.terracotta)
                    }

                    Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 10)

                    Button {
                        ReminderManager.shared.sendTestNotification(shopName: store.settings.shopName) { ok in
                            store.showToast(ok ? "Đã gửi thông báo thử kèm tiếng chuông 🌸" : "Vui lòng bật quyền thông báo trong Cài đặt iPhone")
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "bell.badge.fill")
                            Text("Gửi thông báo thử (có tiếng chuông)")
                        }
                        .font(.bodySans(13.5, weight: .semibold))
                        .foregroundStyle(BeigeColors.terracottaDark)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(BeigeColors.terracottaSoft)
                        .clipShape(Capsule())
                    }
                }

                // Backup & Export
                BeigeCard {
                    Text("Sao lưu & Xuất báo cáo")
                        .font(.bodySans(12.5, weight: .semibold))
                        .foregroundStyle(BeigeColors.taupe)
                        .padding(.bottom, 10)

                    VStack(spacing: 10) {
                        if let jsonData = store.exportBackupJSON(),
                           let jsonString = String(data: jsonData, encoding: .utf8) {
                            ShareLink(
                                item: jsonString,
                                preview: SharePreview("backup_tiem_bong.json")
                            ) {
                                actionRow(icon: "square.and.arrow.up", title: "Xuất file sao lưu JSON", tint: BeigeColors.espresso)
                            }
                        }

                        Button {
                            showImportPicker = true
                        } label: {
                            actionRow(icon: "square.and.arrow.down", title: "Khôi phục từ file JSON", tint: BeigeColors.espresso)
                        }

                        ShareLink(
                            item: store.buildCSV(),
                            preview: SharePreview("bao_cao_tiem_bong.csv")
                        ) {
                            actionRow(icon: "tablecells", title: "Xuất báo cáo Excel / CSV", tint: BeigeColors.sage)
                        }
                    }
                }

                // Sample Data & Reset
                BeigeCard {
                    Text("Dữ liệu")
                        .font(.bodySans(12.5, weight: .semibold))
                        .foregroundStyle(BeigeColors.taupe)
                        .padding(.bottom, 10)

                    VStack(spacing: 10) {
                        Button {
                            store.removeSampleData()
                        } label: {
                            actionRow(icon: "sparkles", title: "Xoá dữ liệu mẫu", tint: BeigeColors.taupe)
                        }
                        Button {
                            store.restoreSampleData()
                        } label: {
                            actionRow(icon: "arrow.clockwise", title: "Tải lại dữ liệu mẫu", tint: BeigeColors.terracotta)
                        }
                        Button {
                            showClearConfirm = true
                        } label: {
                            actionRow(icon: "trash", title: "Xoá toàn bộ dữ liệu", tint: BeigeColors.clayRed)
                        }
                    }
                }

                Text("Tiệm Bông · Phiên bản iOS 26 (1.0.1)")
                    .font(.bodySans(11.5))
                    .foregroundStyle(BeigeColors.driftwood)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 96)
        }
        .background(BeigeColors.linenBg)
        .onAppear { loadFromStore() }
        .onChange(of: defaultReminderMin) { _, _ in saveSettings() }
        .onChange(of: dailySummaryEnabled) { _, _ in saveSettings() }
        .onChange(of: dailySummaryTime) { _, _ in saveSettings() }
        .fileImporter(isPresented: $showImportPicker, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    _ = store.importBackupJSON(data)
                }
            }
        }
        .alert("Xoá toàn bộ dữ liệu?", isPresented: $showClearConfirm) {
            Button("Huỷ", role: .cancel) {}
            Button("Xoá tất cả", role: .destructive) { store.clearAllData() }
        } message: {
            Text("Tất cả đơn hoa và khoản chi sẽ bị xoá vĩnh viễn.")
        }
    }

    private func loadFromStore() {
        shopName = store.settings.shopName
        ownerName = store.settings.ownerName
        defaultShippingText = "\(store.settings.defaultShippingFee)"
        defaultReminderMin = store.settings.defaultReminderMinutes
        dailySummaryEnabled = store.settings.dailySummaryEnabled
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = store.settings.dailySummaryHour
        comps.minute = store.settings.dailySummaryMinute
        dailySummaryTime = Calendar.current.date(from: comps) ?? Date()
    }

    private func saveSettings() {
        let cal = Calendar.current
        var updated = store.settings
        updated.shopName = shopName
        updated.ownerName = ownerName
        updated.defaultShippingFee = Int64(defaultShippingText.filter(\.isNumber)) ?? 3000
        updated.defaultReminderMinutes = defaultReminderMin
        updated.dailySummaryEnabled = dailySummaryEnabled
        updated.dailySummaryHour = cal.component(.hour, from: dailySummaryTime)
        updated.dailySummaryMinute = cal.component(.minute, from: dailySummaryTime)
        store.updateSettings(updated)
    }

    private func field(_ placeholder: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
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

    private func actionRow(icon: String, title: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(tint)
                .frame(width: 24)
            Text(title)
                .font(.bodySans(14, weight: .medium))
                .foregroundStyle(tint)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundStyle(BeigeColors.driftwood)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(BeigeColors.creamSoft)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
