//
//  DateUtils.swift
//  Seth365
//
//  日期工具类
//

import Foundation

/// 日期单元格状态
enum DateCellState {
    case test       // 不在可看范围内（早于起始日 / 晚于结束日）：🚫，不可点击
    case unlocked   // 已解锁（起始日-今天）：可点击
    case locked     // 未来日期：🔒，点击提示
}

/// 日期工具类
enum DateUtils {
    /// 共享的日历实例
    static let calendar: Calendar = {
        // 固定用公历：系统设成佛历、日本历等时，年份不能跟着变（文件名、起止日都按公历年算）
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.current
        return calendar
    }()

    // MARK: - 起止日期（全工程只在这里定义，别处一律引用）

    /// 老用户（升级前就装过旧版）可看的起始日：2025年12月21日（原正式上线日）
    static let legacyUserStartDate: Date = {
        var components = DateComponents()
        components.year = 2025
        components.month = 12
        components.day = 21
        return calendar.date(from: components) ?? Date()
    }()

    /// 新用户（第一次装的就是新版）可看的起始日：2026年12月1日
    static let newUserStartDate: Date = {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = 1
        return calendar.date(from: components) ?? Date()
    }()

    /// 两类用户共同的结束日：2027年12月31日
    static let endDate: Date = {
        var components = DateComponents()
        components.year = 2027
        components.month = 12
        components.day = 31
        return calendar.date(from: components) ?? Date()
    }()

    /// 自动换壁纸（快捷指令）只从这一天起挑：2026年12月1日起的图都内置在安装包里，不依赖网络
    static let switchStartDate: Date = newUserStartDate

    /// 当前用户可看的起始日（按新老用户区分）
    static var startDate: Date {
        // 决策 28（2026-12-16）：往年牌一律不保留，老用户也从 2026-12-01 起，不再联网看往年图
        newUserStartDate
    }

    /// 获取日期的单元格状态
    /// - Parameter date: 要检查的日期
    /// - Returns: 日期单元格状态
    static func cellState(for date: Date) -> DateCellState {
        let today = calendar.startOfDay(for: Date())
        let dateStart = calendar.startOfDay(for: date)
        let rangeStart = calendar.startOfDay(for: startDate)
        let rangeEnd = calendar.startOfDay(for: endDate)

        // 早于起始日 / 晚于结束日：不可点
        if dateStart < rangeStart || dateStart > rangeEnd {
            return .test
        }

        // 未来日期
        if dateStart > today {
            return .locked
        }

        // 已解锁: 从起始日到今天
        return .unlocked
    }

    /// 获取所有可用月份（「起始日所在月 … 今天所在月」中有已解锁日子的月份，可跨年）
    static func getAllAvailableMonths() -> [Date] {
        var months: [Date] = []
        let today = calendar.startOfDay(for: Date())
        // 今天晚于结束日时，最多列到结束日所在月
        let lastDay = min(today, calendar.startOfDay(for: endDate))

        guard let firstMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: startDate)),
              let lastMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: lastDay)) else {
            return []
        }

        var month = firstMonth
        while month <= lastMonth {
            // 检查这个月是否有解锁的日期
            if hasUnlockedDays(in: month) {
                months.append(month)
            }
            guard let next = calendar.date(byAdding: .month, value: 1, to: month) else { break }
            month = next
        }
        return months
    }

    /// 检查指定月份是否有解锁的日期
    static func hasUnlockedDays(in monthDate: Date) -> Bool {
        getDaysInMonth(monthDate).contains { cellState(for: $0) == .unlocked }
    }

    /// 指定月份是否早于起始日所在月（月份导航用，不能往前翻过起始月）
    static func isMonthBeforeStart(_ monthDate: Date) -> Bool {
        let target = calendar.dateComponents([.year, .month], from: monthDate)
        let start = calendar.dateComponents([.year, .month], from: startDate)
        guard let targetYear = target.year, let targetMonth = target.month,
              let startYear = start.year, let startMonth = start.month else {
            return true
        }
        return targetYear < startYear || (targetYear == startYear && targetMonth < startMonth)
    }

    /// 最近一个可看的日子：今天（不晚于结束日）；今天早于起始日时返回起始日
    static func latestUnlockedDate() -> Date {
        let today = calendar.startOfDay(for: Date())
        let rangeStart = calendar.startOfDay(for: startDate)
        let rangeEnd = calendar.startOfDay(for: endDate)
        if today < rangeStart {
            return rangeStart
        }
        return min(today, rangeEnd)
    }

    // MARK: - 自动换壁纸（快捷指令）可选日期

    /// 某天能否用于自动换壁纸：在 2026-12-01 … 结束日之间，且已解锁（不晚于今天）
    static func isSwitchableDate(_ date: Date) -> Bool {
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: Date())
        return day >= calendar.startOfDay(for: switchStartDate)
            && day <= calendar.startOfDay(for: endDate)
            && day <= today
    }

    /// 自动换壁纸可用的日子（升序，都是当天零点）
    /// - Parameter lastDays: 只取最近 N 天（含今天）；传 nil 表示全部已解锁
    /// - Returns: 2026-12-01 之后、已解锁、且不晚于结束日的日子
    static func switchableDates(lastDays: Int? = nil) -> [Date] {
        let today = calendar.startOfDay(for: Date())
        let lastDay = min(today, calendar.startOfDay(for: endDate))
        var firstDay = calendar.startOfDay(for: switchStartDate)

        if let n = lastDays, n > 0,
           let windowStart = calendar.date(byAdding: .day, value: -(n - 1), to: today) {
            firstDay = max(firstDay, calendar.startOfDay(for: windowStart))
        }

        var dates: [Date] = []
        var current = firstDay
        while current <= lastDay {
            dates.append(current)
            guard let next = calendar.date(byAdding: .day, value: 1, to: current) else { break }
            current = calendar.startOfDay(for: next)
        }
        return dates
    }

    /// 获取指定月份的所有天数
    /// - Parameter monthDate: 月份的任意一天
    /// - Returns: 该月所有日期的数组
    static func getDaysInMonth(_ monthDate: Date) -> [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: monthDate),
              let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: monthDate)) else {
            return []
        }

        return range.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: monthStart)
        }
    }

    /// 获取月份的第一天是星期几 (0 = 周日, 1 = 周一, ...)
    /// - Parameter monthDate: 月份的任意一天
    /// - Returns: 星期几的索引
    static func firstWeekdayOfMonth(_ monthDate: Date) -> Int {
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: monthDate)) else {
            return 0
        }
        return calendar.component(.weekday, from: monthStart) - 1
    }

    /// 格式化日期为 "x月x日"
    static func formatMonthDay(_ date: Date) -> String {
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        return "\(month)月\(day)日"
    }

    /// 格式化日期为 "yyyy年x月"
    static func formatYearMonth(_ date: Date) -> String {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return "\(year)年\(month)月"
    }

    /// 格式化日期为 "2025.12.21"
    static func formatDotted(_ date: Date) -> String {
        let comp = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%d.%02d.%02d", comp.year ?? 0, comp.month ?? 0, comp.day ?? 0)
    }

    /// 格式化日期为 "2025-12-21"（按本地日历取年月日，不做时区换算）
    static func formatDayString(_ date: Date) -> String {
        let comp = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comp.year ?? 0, comp.month ?? 0, comp.day ?? 0)
    }

    /// 当前用户的壁纸周期文案，如 "2025.12.21 - 2027.12.31"
    static var availablePeriodText: String {
        "\(formatDotted(startDate)) - \(formatDotted(endDate))"
    }

    /// 检查日期是否为今天
    static func isToday(_ date: Date) -> Bool {
        calendar.isDateInToday(date)
    }

    /// 检查日期是否在当前用户的可看范围内（起始日 … 结束日）
    static func isInAvailableRange(_ date: Date) -> Bool {
        let day = calendar.startOfDay(for: date)
        return day >= calendar.startOfDay(for: startDate) && day <= calendar.startOfDay(for: endDate)
    }

    /// 检查日期是否已解锁（日期 <= 今天）
    static func isUnlocked(_ date: Date) -> Bool {
        let today = calendar.startOfDay(for: Date())
        let targetDay = calendar.startOfDay(for: date)
        return targetDay <= today
    }

    /// 获取今天的日期（不含时间）
    static func today() -> Date {
        calendar.startOfDay(for: Date())
    }

    /// 创建指定年月日的日期
    static func date(year: Int, month: Int, day: Int) -> Date? {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return calendar.date(from: components)
    }
}
