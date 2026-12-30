import SwiftUI

struct OrdersView: View {
    @Bindable var store: ShopStore
    let onSelectOrder: (String) -> Void
    let onNewOrder: () -> Void

    private var todayCount: Int {
        let cal = Calendar.current
        return store.orders.filter { cal.isDateInToday($0.deliveryDate) && $0.status != .cancelled }.count
    }

    private var unpaidCount: Int {
        store.orders.filter { $0.status != .cancelled && $0.paymentStatus != .paid }.count
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.settings.shopName)
                            .font(.displaySerif(26, weight: .semibold))
                            .foregroundStyle(BeigeColors.espresso)
                        Text("Xin chào, \(store.settings.ownerName)")
                            .font(.bodySans(13))
                            .foregroundStyle(BeigeColors.taupe)
                    }
                    Spacer()
                    Button(action: onNewOrder) {
                        HStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .bold))
                            Text("Tạo đơn")
                                .font(.bodySans(13, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(BeigeColors.terracotta)
                        .clipShape(Capsule())
                    }
                }

                // Summary Strip
                HStack(spacing: 10) {
                    summaryMiniCard(title: "Giao hôm nay", value: "\(todayCount) đơn", accent: BeigeColors.terracotta)
                    summaryMiniCard(title: "Chưa thu đủ", value: "\(unpaidCount) đơn", accent: BeigeColors.ochre)
                }

                // Search bar
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(BeigeColors.taupe)
                    TextField("Tìm người nhận, mẫu hoa, SĐT...", text: $store.searchQuery)
                        .font(.bodySans(14))
                        .foregroundStyle(BeigeColors.espresso)
                    if !store.searchQuery.isEmpty {
                        Button {
                            store.searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(BeigeColors.driftwood)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(BeigeColors.ivoryCard)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(BeigeColors.sandBorder, lineWidth: 1)
                )

                // Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(OrderFilter.allCases) { filter in
                            let selected = store.orderFilter == filter
                            Button {
                                store.orderFilter = filter
                            } label: {
                                Text(filter.rawValue)
                                    .font(.bodySans(12.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? .white : BeigeColors.espresso)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(selected ? BeigeColors.espresso : BeigeColors.ivoryCard)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().stroke(selected ? Color.clear : BeigeColors.sandBorder, lineWidth: 1)
                                    )
                            }
                        }
                    }
                }

                // Orders List
                let list = store.filteredOrders
                if list.isEmpty {
                    BeigeCard {
                        VStack(spacing: 10) {
                            Image(systemName: "camera.macro")
                                .font(.system(size: 32))
                                .foregroundStyle(BeigeColors.terracotta.opacity(0.6))
                            Text("Chưa có đơn hoa phù hợp")
                                .font(.displaySerif(17, weight: .semibold))
                                .foregroundStyle(BeigeColors.espresso)
                            Text("Thử đổi từ khoá hoặc nhấn Tạo đơn để thêm đơn mới nhé.")
                                .font(.bodySans(13))
                                .foregroundStyle(BeigeColors.taupe)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(list) { order in
                            OrderCardRow(
                                order: order,
                                thumbnail: order.primaryPhoto.flatMap { store.loadPhotoImage(path: $0) },
                                onTap: { onSelectOrder(order.id) },
                                onToggleReminder: { store.toggleOrderReminder(orderId: order.id) },
                                onQuickAdvance: order.status.nextAction.map { next in
                                    { store.updateOrderStatus(orderId: order.id, status: next) }
                                }
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 96)
        }
        .background(BeigeColors.linenBg)
    }

    private func summaryMiniCard(title: String, value: String, accent: Color) -> some View {
        BeigeCard(cornerRadius: 16, padding: 12) {
            Text(title)
                .font(.bodySans(11.5))
                .foregroundStyle(BeigeColors.taupe)
            Spacer().frame(height: 4)
            Text(value)
                .font(.displaySerif(18, weight: .semibold))
                .foregroundStyle(accent)
        }
    }
}

struct OrderCardRow: View {
    let order: FlowerOrder
    let thumbnail: UIImage?
    let onTap: () -> Void
    let onToggleReminder: () -> Void
    let onQuickAdvance: (() -> Void)?

    var body: some View {
        Button(action: onTap) {
            BeigeCard(cornerRadius: 20, padding: 14) {
                HStack(alignment: .top, spacing: 12) {
                    Group {
                        if let img = thumbnail {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                        } else {
                            BeigeColors.oatmeal
                                .overlay(
                                    Image(systemName: "camera.macro")
                                        .font(.system(size: 22))
                                        .foregroundStyle(BeigeColors.terracotta.opacity(0.6))
                                )
                        }
                    }
                    .frame(width: 68, height: 68)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(Formatters.relativeDay(order.deliveryDate)) · \(Formatters.time(order.deliveryDate))")
                                .font(.bodySans(11.5, weight: .semibold))
                                .foregroundStyle(BeigeColors.terracotta)
                            Spacer()
                            StatusPillView(status: order.status)
                        }

                        Text(order.recipientName.isEmpty ? "Khách lẻ" : order.recipientName)
                            .font(.bodySans(15, weight: .semibold))
                            .foregroundStyle(BeigeColors.espresso)
                            .lineLimit(1)

                        if !order.bouquetTitle.isEmpty {
                            Text(order.bouquetTitle)
                                .font(.bodySans(12.5))
                                .foregroundStyle(BeigeColors.taupe)
                                .lineLimit(1)
                        }

                        HStack {
                            Text(Formatters.krw(order.totalAmount))
                                .font(.bodySans(14, weight: .bold))
                                .foregroundStyle(BeigeColors.espresso)
                            PaymentPillView(paymentStatus: order.paymentStatus)
                            Spacer()

                            if order.status.isActive {
                                Button(action: onToggleReminder) {
                                    Image(systemName: order.reminderEnabled ? "bell.fill" : "bell.slash")
                                        .font(.system(size: 13))
                                        .foregroundStyle(order.reminderEnabled ? BeigeColors.terracotta : BeigeColors.driftwood)
                                        .padding(6)
                                        .background(BeigeColors.creamSoft)
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 2)
                    }
                }

                if let onQuickAdvance, let nextLabel = order.status.nextActionLabel {
                    Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 10)
                    HStack {
                        Text("Mã \(order.orderCode)")
                            .font(.bodySans(11))
                            .foregroundStyle(BeigeColors.driftwood)
                        Spacer()
                        Button(action: onQuickAdvance) {
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                Text(nextLabel)
                                    .font(.bodySans(12, weight: .semibold))
                            }
                            .foregroundStyle(BeigeColors.terracottaDark)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(BeigeColors.terracottaSoft)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }
}
