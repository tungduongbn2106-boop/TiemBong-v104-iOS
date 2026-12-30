import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case orders, calendar, settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .orders: return "Đơn hàng"
        case .calendar: return "Lịch & Thu"
        case .settings: return "Cài đặt"
        }
    }

    var icon: String {
        switch self {
        case .orders: return "bag"
        case .calendar: return "calendar"
        case .settings: return "gearshape"
        }
    }

    var activeIcon: String {
        switch self {
        case .orders: return "bag.fill"
        case .calendar: return "calendar"
        case .settings: return "gearshape.fill"
        }
    }
}

@main
struct TiemBongApp: App {
    @State private var store = ShopStore()
    @State private var selectedTab: AppTab = .orders
    @State private var detailOrderId: String? = nil
    @State private var editorContext: EditorContext? = nil

    struct EditorContext: Identifiable {
        let id = UUID()
        let order: FlowerOrder?
        let presetDate: Date?
    }

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .bottom) {
                Group {
                    switch selectedTab {
                    case .orders:
                        OrdersView(
                            store: store,
                            onSelectOrder: { detailOrderId = $0 },
                            onNewOrder: { editorContext = EditorContext(order: nil, presetDate: nil) }
                        )
                    case .calendar:
                        CalendarView(
                            store: store,
                            onSelectOrder: { detailOrderId = $0 },
                            onNewOrderForDate: { editorContext = EditorContext(order: nil, presetDate: $0) }
                        )
                    case .settings:
                        SettingsView(store: store)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Merged 3-Tab + Center "+" Boutique Bottom Bar
                HStack(spacing: 0) {
                    tabButton(.orders)
                    tabButton(.calendar)

                    Button {
                        editorContext = EditorContext(order: nil, presetDate: nil)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(BeigeColors.terracotta)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 6)

                    tabButton(.settings)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(BeigeColors.ivoryCard.opacity(0.97))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(BeigeColors.sandBorder, lineWidth: 1))
                .shadow(color: BeigeColors.espresso.opacity(0.08), radius: 14, y: 6)
                .padding(.horizontal, 18)
                .padding(.bottom, 8)

                // Toast Banner
                if let msg = store.toastMessage {
                    VStack {
                        Text(msg)
                            .font(.bodySans(13, weight: .medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(BeigeColors.espresso.opacity(0.92))
                            .clipShape(Capsule())
                            .padding(.top, 12)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .animation(.easeInOut(duration: 0.2), value: store.toastMessage)
                }
            }
            .background(BeigeColors.linenBg.ignoresSafeArea())
            .preferredColorScheme(.light)
            .onAppear {
                ReminderManager.shared.requestPermission()
                ReminderManager.shared.onOpenOrderFromNotification = { orderId in
                    detailOrderId = orderId
                }
            }
            .fullScreenCover(isPresented: Binding(
                get: { detailOrderId != nil },
                set: { if !$0 { detailOrderId = nil } }
            )) {
                if let id = detailOrderId {
                    OrderDetailView(orderId: id, store: store) { orderToEdit in
                        detailOrderId = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            editorContext = EditorContext(order: orderToEdit, presetDate: nil)
                        }
                    }
                }
            }
            .sheet(item: $editorContext) { ctx in
                OrderEditorView(store: store, existingOrder: ctx.order, presetDate: ctx.presetDate)
            }
        }
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let active = selectedTab == tab
        return Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: active ? tab.activeIcon : tab.icon)
                    .font(.system(size: 18, weight: active ? .semibold : .regular))
                Text(tab.title)
                    .font(.bodySans(10.5, weight: active ? .semibold : .medium))
            }
            .foregroundStyle(active ? BeigeColors.terracotta : BeigeColors.taupe)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}
