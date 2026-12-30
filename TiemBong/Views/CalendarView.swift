import SwiftUI

struct CalendarView: View {
    @Bindable var store: ShopStore
    let onSelectOrder: (String) -> Void
    let onNewOrderForDate: (Date) -> Void

    private let cal = Calendar.current
    private let weekdays = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

    @State private var dayMode = false // false = Tháng, true = Ngày
    @State private var filterMode = 0  // 0 = Tất cả, 1 = Đã thu, 2 = Chưa thu
    @State private var hideAmounts = false
    @State private var popupDate: Date? = nil
    @State private var diagramOrderId: String? = nil
    @State private var showAddExpense = false

    private var monthOrdersAll: [FlowerOrder] {
        store.orders.filter { o in
            o.status != .cancelled && cal.isDate(o.deliveryDate, equalTo: store.selectedMonth, toGranularity: .month)
        }
    }

    private var monthOrdersFiltered: [FlowerOrder] {
        switch filterMode {
        case 1: return monthOrdersAll.filter { $0.paymentStatus == .paid }
        case 2: return monthOrdersAll.filter { $0.paymentStatus != .paid }
        default: return monthOrdersAll
        }
    }

    private var monthRevenue: Int64 {
        monthOrdersFiltered.reduce(Int64(0)) { $0 + $1.totalAmount }
    }

    private var monthExpenses: Int64 {
        store.expenses
            .filter { cal.isDate($0.date, equalTo: store.selectedMonth, toGranularity: .month) }
            .reduce(Int64(0)) { $0 + $1.amount }
    }

    private func orders(on date: Date) -> [FlowerOrder] {
        monthOrdersFiltered
            .filter { cal.isDate($0.deliveryDate, inSameDayAs: date) }
            .sorted { $0.deliveryDate < $1.deliveryDate }
    }

    private var monthDays: [Date?] {
        guard let monthInterval = cal.dateInterval(of: .month, for: store.selectedMonth) else { return [] }
        let firstDay = monthInterval.start
        let weekday = cal.component(.weekday, from: firstDay)
        let leadingBlanks = (weekday + 5) % 7
        let range = cal.range(of: .day, in: .month, for: firstDay) ?? 1..<31

        var result: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in range {
            if let d = cal.date(byAdding: .day, value: day - 1, to: firstDay) {
                result.append(d)
            }
        }
        return result
    }

    private func wonPrefix(_ amount: Int64) -> String {
        let clean = Formatters.krw(amount).replacingOccurrences(of: " ₩", with: "").replacingOccurrences(of: "₩", with: "")
        return "₩\(clean)"
    }

    private func vnFullDate(_ date: Date) -> String {
        let wd = cal.component(.weekday, from: date)
        let dayName: String
        switch wd {
        case 2: dayName = "Thứ Hai"
        case 3: dayName = "Thứ Ba"
        case 4: dayName = "Thứ Tư"
        case 5: dayName = "Thứ Năm"
        case 6: dayName = "Thứ Sáu"
        case 7: dayName = "Thứ Bảy"
        default: dayName = "Chủ Nhật"
        }
        let d = cal.component(.day, from: date)
        let m = cal.component(.month, from: date)
        return "\(dayName), \(d) tháng \(m)"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    // 1. Top Segmented Bar: [Ngày | Tháng N (count)] + Hôm nay
                    HStack {
                        HStack(spacing: 2) {
                            Button {
                                dayMode = true
                            } label: {
                                Text("Ngày")
                                    .font(.bodySans(13, weight: dayMode ? .semibold : .regular))
                                    .foregroundStyle(dayMode ? BeigeColors.espresso : BeigeColors.taupe)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(dayMode ? BeigeColors.ivoryCard : Color.clear)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                dayMode = false
                            } label: {
                                HStack(spacing: 6) {
                                    Text("Tháng \(cal.component(.month, from: store.selectedMonth))")
                                        .font(.bodySans(13, weight: !dayMode ? .semibold : .regular))
                                        .foregroundStyle(!dayMode ? BeigeColors.espresso : BeigeColors.taupe)
                                    Text("\(monthOrdersFiltered.count)")
                                        .font(.bodySans(11, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 1)
                                        .background(BeigeColors.terracotta)
                                        .clipShape(Capsule())
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(!dayMode ? BeigeColors.ivoryCard : Color.clear)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(3)
                        .background(BeigeColors.creamSoft)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(BeigeColors.sandBorder, lineWidth: 1))

                        Spacer()

                        Button {
                            let now = Date()
                            store.selectedDate = now
                            store.selectedMonth = now
                        } label: {
                            Text("Hôm nay")
                                .font(.bodySans(12, weight: .semibold))
                                .foregroundStyle(BeigeColors.espresso)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(BeigeColors.creamSoft)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(BeigeColors.sandBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    // 2. Two KPI Summary Pills: Chi phí | Doanh thu
                    HStack(spacing: 10) {
                        // Expense Pill
                        Button {
                            showAddExpense = true
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(BeigeColors.clayRed)
                                    .frame(width: 26, height: 26)
                                    .overlay(
                                        Image(systemName: "arrow.up.right")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(.white)
                                    )
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(hideAmounts ? "••••••" : wonPrefix(monthExpenses))
                                        .font(.bodySans(14, weight: .bold))
                                        .foregroundStyle(BeigeColors.espresso)
                                        .lineLimit(1)
                                    Text("Chi phí (+)")
                                        .font(.bodySans(10))
                                        .foregroundStyle(BeigeColors.driftwood)
                                }
                                Spacer(minLength: 0)
                                Button {
                                    hideAmounts.toggle()
                                } label: {
                                    Image(systemName: hideAmounts ? "eye.slash" : "eye")
                                        .font(.system(size: 13))
                                        .foregroundStyle(BeigeColors.taupe)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 12)
                            .background(BeigeColors.ivoryCard)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(BeigeColors.sandBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        // Revenue Pill
                        HStack(spacing: 8) {
                            Circle()
                                .fill(BeigeColors.sage)
                                .frame(width: 26, height: 26)
                                .overlay(
                                    Image(systemName: "arrow.down.left")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.white)
                                )
                            VStack(alignment: .leading, spacing: 1) {
                                Text(hideAmounts ? "••••••" : wonPrefix(monthRevenue))
                                    .font(.bodySans(14, weight: .bold))
                                    .foregroundStyle(BeigeColors.espresso)
                                    .lineLimit(1)
                                Text("Doanh thu")
                                    .font(.bodySans(10))
                                    .foregroundStyle(BeigeColors.driftwood)
                            }
                            Spacer(minLength: 0)
                            Button {
                                hideAmounts.toggle()
                            } label: {
                                Image(systemName: hideAmounts ? "eye.slash" : "eye")
                                    .font(.system(size: 13))
                                    .foregroundStyle(BeigeColors.taupe)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 12)
                        .background(BeigeColors.ivoryCard)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(BeigeColors.sandBorder, lineWidth: 1))
                    }

                    // 3. Filter Pills + Quick "+ Chi"
                    HStack(spacing: 8) {
                        filterPill("Tất cả", selected: filterMode == 0) { filterMode = 0 }
                        filterPill("Đã thu", selected: filterMode == 1) { filterMode = 1 }
                        filterPill("Chưa thu", selected: filterMode == 2) { filterMode = 2 }
                        Spacer()
                        Button {
                            showAddExpense = true
                        } label: {
                            Text("+ Chi")
                                .font(.bodySans(12, weight: .semibold))
                                .foregroundStyle(BeigeColors.clayRed)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(BeigeColors.clayRedSoft)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    // 4. Monthly Photo-Calendar Card OR Day Mode
                    if !dayMode {
                        photoCalendarCard
                    } else {
                        let dayList = orders(on: store.selectedDate)
                        let daySum = dayList.reduce(Int64(0)) { $0 + $1.totalAmount }
                        BeigeCard(cornerRadius: 22, padding: 16) {
                            Text(vnFullDate(store.selectedDate))
                                .font(.bodySans(14, weight: .medium))
                                .foregroundStyle(BeigeColors.taupe)
                            Text("+\(wonPrefix(daySum))")
                                .font(.displaySerif(24, weight: .bold))
                                .foregroundStyle(BeigeColors.sage)
                                .padding(.top, 2)
                                .padding(.bottom, 12)

                            if dayList.isEmpty {
                                Text("Chưa có đơn hoa nào trong ngày này.")
                                    .font(.bodySans(13))
                                    .foregroundStyle(BeigeColors.driftwood)
                                    .padding(.vertical, 14)
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(dayList) { o in
                                        dayOrderRow(o) { diagramOrderId = o.id }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 104)
            }
            .background(BeigeColors.linenBg)

            // Floating Terracotta "+" Button
            Button {
                onNewOrderForDate(store.selectedDate)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(BeigeColors.terracotta)
                    .clipShape(Circle())
                    .shadow(color: BeigeColors.espresso.opacity(0.18), radius: 10, y: 5)
            }
            .padding(.trailing, 18)
            .padding(.bottom, 90)
        }
        // Day Orders Popup Sheet
        .sheet(isPresented: Binding(
            get: { popupDate != nil },
            set: { if !$0 { popupDate = nil } }
        )) {
            if let d = popupDate {
                dayOrdersSheet(for: d)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
        // 3-Step Bouquet Status Diagram Popup
        .sheet(isPresented: Binding(
            get: { diagramOrderId != nil },
            set: { if !$0 { diagramOrderId = nil } }
        )) {
            if let id = diagramOrderId, let order = store.order(byId: id) {
                bouquetDiagramSheet(order: order)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
        // Quick Expense Sheet
        .sheet(isPresented: $showAddExpense) {
            QuickExpenseSheetView(store: store, date: store.selectedDate)
                .presentationDetents([.height(320)])
        }
    }

    private var photoCalendarCard: some View {
        let monthNum = cal.component(.month, from: store.selectedMonth)
        return ZStack {
            // Subtle watermark month number
            Text("\(monthNum)")
                .font(.system(size: 185, weight: .heavy))
                .foregroundStyle(BeigeColors.terracotta.opacity(0.065))

            VStack(spacing: 12) {
                // Header: <  T2..CN  >
                HStack {
                    Button {
                        if let prev = cal.date(byAdding: .month, value: -1, to: store.selectedMonth) {
                            store.selectedMonth = prev
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(BeigeColors.terracotta)
                            .frame(width: 28, height: 28)
                    }

                    HStack(spacing: 0) {
                        ForEach(weekdays, id: \.self) { wd in
                            Text(wd)
                                .font(.bodySans(12, weight: .medium))
                                .foregroundStyle(BeigeColors.taupe)
                                .frame(maxWidth: .infinity)
                        }
                    }

                    Button {
                        if let next = cal.date(byAdding: .month, value: 1, to: store.selectedMonth) {
                            store.selectedMonth = next
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(BeigeColors.terracotta)
                            .frame(width: 28, height: 28)
                    }
                }

                let cols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(Array(monthDays.enumerated()), id: \.offset) { _, dateOpt in
                        if let d = dateOpt {
                            let dayList = orders(on: d)
                            let isToday = cal.isDateInToday(d)
                            dayPhotoCell(date: d, dayList: dayList, isToday: isToday)
                        } else {
                            Color.clear.frame(height: 54)
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 14)
        }
        .background(BeigeColors.ivoryCard)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(BeigeColors.sandBorder, lineWidth: 1))
    }

    private func dayPhotoCell(date: Date, dayList: [FlowerOrder], isToday: Bool) -> some View {
        let dayNum = cal.component(.day, from: date)
        return Button {
            store.selectedDate = date
            if dayList.isEmpty {
                onNewOrderForDate(date)
            } else {
                popupDate = date
            }
        } label: {
            VStack(spacing: 4) {
                if dayList.isEmpty {
                    Circle()
                        .stroke(BeigeColors.sandStrong, lineWidth: 1)
                        .frame(width: 40, height: 40)
                        .overlay(
                            Text("+")
                                .font(.system(size: 17, weight: .light))
                                .foregroundStyle(BeigeColors.driftwood)
                        )
                } else {
                    let firstImg = dayList.compactMap { $0.primaryPhoto }.first.flatMap { store.loadPhotoImage(path: $0) }
                    let secondImg = dayList.count >= 2 ? dayList.dropFirst().compactMap { $0.primaryPhoto }.first.flatMap { store.loadPhotoImage(path: $0) } : nil

                    ZStack(alignment: .bottom) {
                        if dayList.count >= 2 {
                            Group {
                                if let img = secondImg ?? firstImg {
                                    Image(uiImage: img).resizable().scaledToFill()
                                } else {
                                    BeigeColors.oatmeal
                                }
                            }
                            .frame(width: 35, height: 35)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(BeigeColors.terracotta.opacity(0.6), lineWidth: 1.2))
                            .rotationEffect(.degrees(-10))
                            .offset(x: -4, y: -2)
                        }

                        Group {
                            if let img = firstImg {
                                Image(uiImage: img).resizable().scaledToFill()
                            } else {
                                BeigeColors.terracottaSoft
                                    .overlay(
                                        Image(systemName: "camera.macro")
                                            .font(.system(size: 16))
                                            .foregroundStyle(BeigeColors.terracotta)
                                    )
                            }
                        }
                        .frame(width: 38, height: 38)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(BeigeColors.terracotta, lineWidth: 1.5))
                        .rotationEffect(.degrees(dayList.count >= 2 ? 4 : 6))
                        .offset(x: dayList.count >= 2 ? 2 : 0)

                        if dayList.count >= 2 {
                            Text("+\(dayList.count - 1)")
                                .font(.bodySans(9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(BeigeColors.terracotta)
                                .clipShape(Capsule())
                                .offset(y: 4)
                        }
                    }
                    .frame(width: 44, height: 42)
                }

                Text("\(dayNum)")
                    .font(.bodySans(11, weight: isToday || !dayList.isEmpty ? .semibold : .regular))
                    .foregroundStyle(isToday ? BeigeColors.terracotta : BeigeColors.taupe)

                if isToday {
                    Circle().fill(BeigeColors.terracotta).frame(width: 4, height: 4)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func dayOrdersSheet(for date: Date) -> some View {
        let dayList = orders(on: date)
        let daySum = dayList.reduce(Int64(0)) { $0 + $1.totalAmount }

        return VStack(alignment: .leading, spacing: 0) {
            Text(vnFullDate(date))
                .font(.bodySans(14, weight: .medium))
                .foregroundStyle(BeigeColors.taupe)
            Text("+\(wonPrefix(daySum))")
                .font(.displaySerif(26, weight: .bold))
                .foregroundStyle(BeigeColors.sage)
                .padding(.top, 2)
                .padding(.bottom, 14)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(dayList) { o in
                        dayOrderRow(o) {
                            popupDate = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                diagramOrderId = o.id
                            }
                        }
                    }
                }
            }

            HStack(spacing: 10) {
                Button {
                    popupDate = nil
                } label: {
                    Text("Đóng")
                        .font(.bodySans(14, weight: .semibold))
                        .foregroundStyle(BeigeColors.espresso)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(BeigeColors.creamSoft)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(BeigeColors.sandBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button {
                    popupDate = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        onNewOrderForDate(date)
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(BeigeColors.terracotta)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 14)
        }
        .padding(18)
        .background(BeigeColors.ivoryCard.ignoresSafeArea())
    }

    private func dayOrderRow(_ order: FlowerOrder, onTap: @escaping () -> Void) -> some View {
        let payTag = order.paymentStatus == .paid ? "Đã chuyển" : (order.paymentStatus == .deposit ? "Cọc 50%" : "Chưa thu")
        let stTag = order.status == .delivered ? "Đã gửi" : (order.status == .preparing || order.status == .delivering ? "Đã làm xong" : "Mới nhận")

        return Button(action: onTap) {
            HStack(spacing: 12) {
                Group {
                    if let path = order.primaryPhoto, let img = store.loadPhotoImage(path: path) {
                        Image(uiImage: img).resizable().scaledToFill()
                    } else {
                        BeigeColors.terracottaSoft
                            .overlay(Image(systemName: "camera.macro").foregroundStyle(BeigeColors.terracotta))
                    }
                }
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(BeigeColors.sandBorder, lineWidth: 1))

                VStack(alignment: .leading, spacing: 2) {
                    Text(order.recipientName.isEmpty ? "Đơn \(order.orderCode)" : order.recipientName)
                        .font(.bodySans(15, weight: .semibold))
                        .foregroundStyle(BeigeColors.espresso)
                        .lineLimit(1)
                    Text("\(payTag) · \(stTag) · \(Formatters.time(order.deliveryDate))")
                        .font(.bodySans(12))
                        .foregroundStyle(BeigeColors.taupe)
                        .lineLimit(1)
                }

                Spacer()

                Text("+\(wonPrefix(order.totalAmount))")
                    .font(.bodySans(15, weight: .bold))
                    .foregroundStyle(BeigeColors.sage)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    private func bouquetDiagramSheet(order: FlowerOrder) -> some View {
        let isPaid100 = order.paymentStatus == .paid
        let isPaid50 = order.paymentStatus == .deposit
        let step1Done = isPaid100 || isPaid50
        let step2Done = order.status == .preparing || order.status == .delivering || order.status == .delivered
        let step3Done = order.status == .delivered

        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                Group {
                    if let path = order.primaryPhoto, let img = store.loadPhotoImage(path: path) {
                        Image(uiImage: img).resizable().scaledToFill()
                    } else {
                        BeigeColors.terracottaSoft
                            .overlay(Image(systemName: "camera.macro").foregroundStyle(BeigeColors.terracotta))
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(order.recipientName.isEmpty ? "Đơn \(order.orderCode)" : order.recipientName)
                        .font(.bodySans(16, weight: .bold))
                        .foregroundStyle(BeigeColors.espresso)
                    Text("+\(wonPrefix(order.totalAmount)) · \(Formatters.time(order.deliveryDate))")
                        .font(.bodySans(13, weight: .semibold))
                        .foregroundStyle(BeigeColors.sage)
                }

                Spacer()

                Button {
                    let id = order.id
                    diagramOrderId = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        onSelectOrder(id)
                    }
                } label: {
                    Text("Chi tiết")
                        .font(.bodySans(12, weight: .semibold))
                        .foregroundStyle(BeigeColors.terracottaDark)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(BeigeColors.terracottaSoft)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(BeigeColors.oatmeal).padding(.vertical, 12)

            // 1. Chuyển tiền (Đã chuyển | Cọc 50%)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    stepBadge("1", done: step1Done)
                    Text("Chuyển tiền")
                        .font(.bodySans(14.5, weight: .semibold))
                        .foregroundStyle(BeigeColors.espresso)
                }
                HStack(spacing: 10) {
                    diagramCheckTile("Đã chuyển", checked: isPaid100, color: BeigeColors.sage) {
                        store.updateOrderPayment(orderId: order.id, percentage: 100)
                    }
                    diagramCheckTile("Cọc 50%", checked: isPaid50, color: BeigeColors.ochre) {
                        store.updateOrderPayment(orderId: order.id, percentage: 50)
                    }
                }
            }
            .padding(14)
            .background(step1Done ? BeigeColors.sageSoft.opacity(0.6) : BeigeColors.creamSoft)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(step1Done ? BeigeColors.sage.opacity(0.45) : BeigeColors.sandBorder, lineWidth: 1))

            Text("↓")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(step1Done ? BeigeColors.sage : BeigeColors.driftwood)
                .padding(.vertical, 3)

            // 2. Đã làm xong
            diagramStepCard("2", title: "Đã làm xong", subtitle: step2Done ? "Đã hoàn thiện bó hoa" : "Chạm để tích đã làm xong", done: step2Done) {
                store.updateOrderStatus(orderId: order.id, status: .preparing)
            }

            Text("↓")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(step2Done ? BeigeColors.sage : BeigeColors.driftwood)
                .padding(.vertical, 3)

            // 3. Đã gửi
            diagramStepCard("3", title: "Đã gửi", subtitle: step3Done ? "Đơn hoa đã gửi thành công" : "Chạm để tích đã gửi hoa", done: step3Done) {
                store.updateOrderStatus(orderId: order.id, status: .delivered)
            }

            Spacer(minLength: 14)

            Button {
                diagramOrderId = nil
            } label: {
                Text("Xong")
                    .font(.bodySans(14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(BeigeColors.terracotta)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(BeigeColors.ivoryCard.ignoresSafeArea())
    }

    private func stepBadge(_ n: String, done: Bool) -> some View {
        Circle()
            .fill(done ? BeigeColors.sage : BeigeColors.sandBorder)
            .frame(width: 22, height: 22)
            .overlay(
                Group {
                    if done {
                        Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                    } else {
                        Text(n).font(.bodySans(11, weight: .bold)).foregroundStyle(BeigeColors.espresso)
                    }
                }
            )
    }

    private func diagramCheckTile(_ label: String, checked: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 5)
                    .fill(checked ? color : Color.clear)
                    .frame(width: 18, height: 18)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(checked ? color : BeigeColors.driftwood, lineWidth: 1.5))
                    .overlay(
                        checked ? Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white) : nil
                    )
                Text(label)
                    .font(.bodySans(13, weight: checked ? .bold : .medium))
                    .foregroundStyle(checked ? color : BeigeColors.espresso)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(checked ? color.opacity(0.14) : BeigeColors.ivoryCard)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(checked ? color : BeigeColors.sandBorder, lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }

    private func diagramStepCard(_ n: String, title: String, subtitle: String, done: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                stepBadge(n, done: done)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.bodySans(14.5, weight: .semibold))
                        .foregroundStyle(done ? BeigeColors.sage : BeigeColors.espresso)
                    Text(subtitle)
                        .font(.bodySans(11.5))
                        .foregroundStyle(done ? BeigeColors.sage.opacity(0.8) : BeigeColors.taupe)
                }
                Spacer()
                RoundedRectangle(cornerRadius: 6)
                    .fill(done ? BeigeColors.sage : Color.clear)
                    .frame(width: 22, height: 22)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(done ? BeigeColors.sage : BeigeColors.driftwood, lineWidth: 1.5))
                    .overlay(
                        done ? Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white) : nil
                    )
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(done ? BeigeColors.sageSoft.opacity(0.7) : BeigeColors.creamSoft)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(done ? BeigeColors.sage.opacity(0.5) : BeigeColors.sandBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func filterPill(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.bodySans(12, weight: selected ? .bold : .medium))
                .foregroundStyle(selected ? .white : BeigeColors.taupe)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(selected ? BeigeColors.terracotta : BeigeColors.creamSoft)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(selected ? Color.clear : BeigeColors.sandBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct QuickExpenseSheetView: View {
    @Bindable var store: ShopStore
    let date: Date
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var amountText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Thêm khoản chi") {
                    TextField("Nội dung chi (VD: Nhập hoa)", text: $title)
                    TextField("Số tiền (₩)", text: $amountText)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("Thêm khoản chi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Huỷ") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu chi") {
                        let amt = Int64(amountText.filter(\.isNumber)) ?? 0
                        if !title.trimmingCharacters(in: .whitespaces).isEmpty && amt > 0 {
                            store.saveExpense(Expense(title: title.trimmingCharacters(in: .whitespaces), amount: amt, category: .flowers, date: date))
                            dismiss()
                        }
                    }
                    .foregroundStyle(BeigeColors.clayRed)
                }
            }
        }
    }
}
