//
//  AlbumView.swift
//  Seth365
//
//  牌册（原「日历」页，照安卓牌版 ui/screens/AlbumScreen.kt）：一个月一页。
//  已经到的日子是翻开的牌（当天壁纸小图），还没到的日子是牌背，范围外的日子是暗格。
//  月份范围沿用原规则：不早于当前用户的起始月，不晚于当前月；日历固定公历。
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

struct AlbumView: View {
    let onDayTap: (Date) -> Void

    @State private var months: [Date] = DateUtils.getAllAvailableMonths()
    @State private var monthIndex: Int
    @State private var thumbs: [Int: UIImage] = [:]
    @State private var lockedDate: Date?

    private static let gap: CGFloat = 6

    init(onDayTap: @escaping (Date) -> Void) {
        self.onDayTap = onDayTap
        let all = DateUtils.getAllAvailableMonths()
        var index = max(0, all.count - 1)
        #if DEBUG
        // 调试包可用启动参数 -uiMonthBack N 把牌册往前翻 N 个月（云端截图自查用）
        let back = UserDefaults.standard.integer(forKey: "uiMonthBack")
        if back > 0 { index = max(0, index - back) }
        #endif
        _monthIndex = State(initialValue: index)
    }

    private var month: Date {
        months.indices.contains(monthIndex) ? months[monthIndex] : DateUtils.today()
    }

    private var days: [Date] { DateUtils.getDaysInMonth(month) }

    var body: some View {
        VStack(spacing: 0) {
            header
            weekHeader
            grid
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity)
        .task(id: monthIndex) { await loadThumbs() }
        .alert("calendar.alert.locked".localized, isPresented: Binding(get: { lockedDate != nil }, set: { if !$0 { lockedDate = nil } })) {
            Button("calendar.alert.ok".localized) { lockedDate = nil }
        } message: {
            Text(lockedDate.map(Self.lockedMessage) ?? "")
        }
    }

    // MARK: - 月份标题 + 前后翻（高度随字，不定死）

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("oracle.tab.album".localized)
                    .oracleFont(11)
                    .tracking(4)
                    .foregroundColor(Oracle.gold)
                    .lineLimit(1)
                Text(String(format: "oracle.month_title".localized,
                            DateUtils.calendar.component(.year, from: month),
                            DateUtils.calendar.component(.month, from: month)))
                    .oracleFont(22, .bold, serif: true)
                    .foregroundColor(Oracle.ink)
                    .lineLimit(1)
                    .fixedSize()
            }
            Spacer(minLength: 8)
            HStack(spacing: 10) {
                roundArrow("chevron.left", enabled: monthIndex > 0) { monthIndex -= 1 }
                roundArrow("chevron.right", enabled: monthIndex < months.count - 1) { monthIndex += 1 }
            }
        }
        .padding(.top, 12)
        .padding(.bottom, 14)
    }

    private func roundArrow(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { if enabled { action() } }) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(enabled ? Oracle.goldBright : Oracle.inkFaint.opacity(0.4))
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.white.opacity(enabled ? 0.10 : 0.04)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 星期表头（周日开头）

    private var weekHeader: some View {
        let keys = ["weekday.sun", "weekday.mon", "weekday.tue", "weekday.wed", "weekday.thu", "weekday.fri", "weekday.sat"]
        return HStack(spacing: Self.gap) {
            ForEach(keys, id: \.self) { key in
                Text(key.localized)
                    .oracleFont(11)
                    .foregroundColor(Oracle.inkFaint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.bottom, 8)
    }

    // MARK: - 牌阵：每行 7 张，9:16 竖长；屏幕矮放不下时整体压矮，保证一屏看全

    private var grid: some View {
        let leading = DateUtils.firstWeekdayOfMonth(month)
        let cells: [Date?] = Array(repeating: nil, count: leading) + days.map { Optional($0) }
        let rows = stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<min($0 + 7, cells.count)]) }
        let unlocked = days.filter { DateUtils.cellState(for: $0) == .unlocked }.count

        return GeometryReader { geo in
            let cardW = (geo.size.width - Self.gap * 6) / 7
            let footer: CGFloat = 96
            let fitH = (geo.size.height - footer - Self.gap * CGFloat(rows.count - 1)) / CGFloat(max(rows.count, 1))
            let cardH = max(min(cardW * 16 / 9, fitH), cardW)
            VStack(spacing: Self.gap) {
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: Self.gap) {
                        ForEach(0..<7, id: \.self) { i in
                            let date = i < rows[r].count ? rows[r][i] : nil
                            ZStack {
                                if let date { dayCard(date) }
                            }
                            .frame(width: cardW, height: cardH)
                        }
                    }
                }
                progressFooter(unlocked: unlocked, total: days.count)
                    .padding(.top, 10)
                Spacer(minLength: 0)
            }
        }
    }

    private func progressFooter(unlocked: Int, total: Int) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                Text("oracle.album_progress".localized)
                    .oracleFont(12)
                    .foregroundColor(Oracle.inkSoft)
                    .lineLimit(1)
                    .fixedSize()
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.10))
                        Capsule().fill(Oracle.goldGradient)
                            .frame(width: g.size.width * CGFloat(unlocked) / CGFloat(max(total, 1)))
                    }
                }
                .frame(height: 3)
                Text("\(unlocked) / \(total)")
                    .oracleFont(12, serif: true)
                    .foregroundColor(Oracle.goldBright)
                    .lineLimit(1)
                    .fixedSize()
            }
            .padding(.horizontal, 4)
            Text("oracle.album_hint".localized)
                .oracleFont(11)
                .foregroundColor(Oracle.inkFaint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    /// 一张小牌：日期数字一律在牌底居中
    @ViewBuilder
    private func dayCard(_ date: Date) -> some View {
        let day = DateUtils.calendar.component(.day, from: date)
        let isToday = DateUtils.isToday(date)
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        switch DateUtils.cellState(for: date) {
        case .unlocked:
            ZStack(alignment: .bottom) {
                // 图按牌的大小裁（放在 overlay 里，图再大也不会把牌撑大、压到下一行）
                Oracle.panel.overlay {
                    if let thumb = thumbs[day] {
                        Image(uiImage: thumb)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    }
                }
                .clipped()
                // 牌底压一条暗色，保证日期数字在任何图上都看得清
                LinearGradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black.opacity(0.62), location: 0.4),
                    .init(color: .black.opacity(0.9), location: 1)
                ], startPoint: .top, endPoint: .bottom)
                    .frame(height: 30)
                Text("\(day)")
                    .oracleFont(11, .semibold, serif: true)
                    .foregroundColor(isToday ? Oracle.goldBright : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.bottom, 4)
            }
            .clipShape(shape)
            .overlay(shape.stroke(isToday ? Oracle.goldBright : Oracle.gold.opacity(0.45), lineWidth: isToday ? 2 : 0.5))
            .contentShape(shape)
            .onTapGesture { onDayTap(date) }
        case .locked:
            OracleCardBack(date: date, corner: 6, label: "\(day)", compact: true)
                .contentShape(shape)
                .onTapGesture { lockedDate = date }
        case .test:
            ZStack(alignment: .bottom) {
                Color.white.opacity(0.04)
                Text("\(day)")
                    .oracleFont(11, serif: true)
                    .foregroundColor(Oracle.inkFaint.opacity(0.5))
                    .lineLimit(1)
                    .padding(.bottom, 4)
            }
            .clipShape(shape)
        }
    }

    // MARK: - 小图：只读本地（安装包 / 已缓存），不联网

    private func loadThumbs() async {
        thumbs = [:]
        let lang = OracleDeck.preferredLanguage
        var loaded: [Int: UIImage] = [:]
        for (i, date) in days.enumerated() where DateUtils.cellState(for: date) == .unlocked {
            if Task.isCancelled { return }
            let cover = Wallpaper(date: date, language: lang, orientation: .portrait, index: 1)
            let img = await Task.detached(priority: .userInitiated) {
                OracleDeck.localThumbnail(cover, maxPixel: 120)
            }.value
            if let img { loaded[i + 1] = img }
            if i % 4 == 3 { thumbs = loaded }
        }
        thumbs = loaded
    }

    // MARK: - 还没到的日子：俏皮提示

    private static func lockedMessage(_ date: Date) -> String {
        let cal = DateUtils.calendar
        let m = cal.component(.month, from: date), d = cal.component(.day, from: date)
        let daysLeft = cal.dateComponents([.day], from: DateUtils.today(), to: cal.startOfDay(for: date)).day ?? 0
        let messages = [
            String(format: "oracle.locked.1".localized, m, d),
            String(format: "oracle.locked.2".localized, m, d),
            String(format: "oracle.locked.3".localized, m, d),
            String(format: "oracle.locked.4".localized, m, d),
            String(format: "oracle.locked.5".localized, m, d),
            String(format: "oracle.locked.6".localized, daysLeft)
        ]
        return messages[d % messages.count]
    }
}
