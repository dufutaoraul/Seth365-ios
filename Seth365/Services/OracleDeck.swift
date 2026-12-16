//
//  OracleDeck.swift
//  Seth365
//
//  「每日一牌」的记忆与抽牌：
//  - 今天自动翻过没有（一天只自动翻一次）
//  - 用户上次看的是哪一种牌（中/英 × 竖/横 × 1/2）
//  - 「抽一张」：只从设备上已经有图、且已解锁的日子里抽，绝不联网（决策 27）
//

import SwiftUI
import ImageIO
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// 这张牌是怎么来的：决定顶部小标题和左上角按钮
enum CardSource: Equatable {
    case today, past, drawn
}

/// 「今日」页签当前显示哪张牌
enum TodayRoute: Equatable {
    case today
    case day(date: Date, source: CardSource, kind: String?)
}

/// 「今日」视作哪一天。调试包可用启动参数 -uiTodayDate 2027-01-05 指定（云端截图自查用），正式包恒为今天
enum AppClock {
    static var today: Date {
        #if DEBUG
        if let text = UserDefaults.standard.string(forKey: "uiTodayDate") {
            let f = DateFormatter()
            f.calendar = DateUtils.calendar
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "yyyy-MM-dd"
            f.timeZone = TimeZone.current
            if let d = f.date(from: text) { return DateUtils.calendar.startOfDay(for: d) }
        }
        #endif
        return DateUtils.today()
    }
}

enum OracleDeck {
    private static let revealedKey = "oracleRevealedDate"
    private static let kindKey = "oraclePreferredKind"
    private static var defaults: UserDefaults { .standard }

    // MARK: - 今天翻过没有

    static func isRevealed(_ date: Date) -> Bool {
        defaults.string(forKey: revealedKey) == DateUtils.formatDayString(date)
    }

    static func markRevealed(_ date: Date) {
        defaults.set(DateUtils.formatDayString(date), forKey: revealedKey)
    }

    // MARK: - 偏好的那一种牌

    /// 牌的种类码，如 "CS1"
    static func kind(of wallpaper: Wallpaper) -> String {
        "\(wallpaper.language.rawValue)\(wallpaper.orientation.rawValue)\(wallpaper.index)"
    }

    /// 界面语言是不是中文
    static var prefersChineseUI: Bool {
        (Bundle.main.preferredLocalizations.first ?? "zh").hasPrefix("zh")
    }

    /// 偏好的语言：设置页选了就用设置页的；选「全部」时用上次看的；都没有按界面语言
    static var preferredLanguage: WallpaperLanguage {
        if let lang = UserDefaultsManager.shared.preferredLanguage { return lang }
        if let saved = defaults.string(forKey: kindKey), let first = saved.first,
           let lang = WallpaperLanguage(rawValue: String(first)) { return lang }
        return prefersChineseUI ? .chinese : .english
    }

    /// 偏好的方向：设置页选了就用设置页的；选「全部」时用上次看的；都没有用竖版
    static var preferredOrientation: WallpaperOrientation {
        if let o = UserDefaultsManager.shared.preferredOrientation { return o }
        if let saved = defaults.string(forKey: kindKey), saved.count == 3,
           let o = WallpaperOrientation(rawValue: String(saved[saved.index(after: saved.startIndex)])) { return o }
        return .portrait
    }

    /// 抽牌出哪种语言：设置页明确选了就用它，否则跟界面语言走。
    /// 不跟「上次点过哪张小牌」走：点过一次英文牌，之后就全抽成英文了（陶子 12-16 真机发现）
    static var drawLanguage: WallpaperLanguage {
        UserDefaultsManager.shared.preferredLanguage ?? (prefersChineseUI ? .chinese : .english)
    }

    /// 进今日页时默认显示哪一种（语言、方向按偏好；第几张按上次看的）
    static var preferredKind: String {
        var index = "1"
        if let saved = defaults.string(forKey: kindKey), saved.count == 3, let last = saved.last, last == "2" { index = "2" }
        return "\(preferredLanguage.rawValue)\(preferredOrientation.rawValue)\(index)"
    }

    static func setPreferredKind(_ wallpaper: Wallpaper) {
        defaults.set(kind(of: wallpaper), forKey: kindKey)
    }

    // MARK: - 本地有没有图（不联网）

    /// 这张图在设备上有没有：安装包里有，或联网看过已缓存到本地
    static func hasLocalImage(_ wallpaper: Wallpaper) -> Bool {
        if wallpaper.isInBundle { return true }
        return FileManager.default.fileExists(atPath: ImageCacheService.shared.cacheURL(for: wallpaper).path)
    }

    /// 本地图片文件的数据（安装包优先，其次缓存），没有就是 nil
    static func localImageData(_ wallpaper: Wallpaper) -> Data? {
        if let path = wallpaper.bundleFullPath, let data = FileManager.default.contents(atPath: path) { return data }
        return FileManager.default.contents(atPath: ImageCacheService.shared.cacheURL(for: wallpaper).path)
    }

    /// 从本地文件解出一张小图（只解到 maxPixel 大小，省内存）；本地没有返回 nil
    static func localThumbnail(_ wallpaper: Wallpaper, maxPixel: Int) -> UIImage? {
        guard let data = localImageData(wallpaper),
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        #if os(macOS)
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        #else
        return UIImage(cgImage: cg)
        #endif
    }

    // MARK: - 抽一张

    /// 牌池：从当前用户的起始日（新用户 2026-12-01，老用户 2025-12-21）到今天，
    /// 偏好语言 + 方向的第 1 或第 2 张在本地有图的日子
    static func drawPool(today: Date = AppClock.today) -> [Date] {
        let cal = DateUtils.calendar
        let last = min(cal.startOfDay(for: today), cal.startOfDay(for: DateUtils.endDate))
        var day = cal.startOfDay(for: DateUtils.startDate)
        let lang = drawLanguage, orient = WallpaperOrientation.portrait
        var pool: [Date] = []
        while day <= last {
            if localKinds(on: day, language: lang, orientation: orient).isEmpty == false {
                pool.append(day)
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = cal.startOfDay(for: next)
        }
        return pool
    }

    /// 某天偏好语言 + 方向的第 1、2 张里，本地有图的是哪几张
    private static func localKinds(on day: Date, language: WallpaperLanguage, orientation: WallpaperOrientation) -> [Int] {
        [1, 2].filter { hasLocalImage(Wallpaper(date: day, language: language, orientation: orientation, index: $0)) }
    }

    /// 抽牌结果
    struct Draw {
        let date: Date
        let kind: String
        /// 牌池一共几天（0 = 没得抽；1 = 只有这一天）
        let poolSize: Int
    }

    /// 真随机抽一天；尽量不抽到正在看的那天。抽到后在偏好语言＋方向里随机出第 1 或第 2 张（决策 20）
    /// 牌池为空返回 nil
    static func draw(avoiding current: Date?) -> Draw? {
        let pool = drawPool()
        guard !pool.isEmpty else { return nil }
        var candidates = pool
        if let current, pool.count > 1 {
            let cur = DateUtils.calendar.startOfDay(for: current)
            candidates = pool.filter { $0 != cur }
        }
        guard let date = candidates.randomElement() else { return nil }
        let lang = drawLanguage, orient = WallpaperOrientation.portrait
        let index = localKinds(on: date, language: lang, orientation: orient).randomElement() ?? 1
        return Draw(date: date, kind: "\(lang.rawValue)\(orient.rawValue)\(index)", poolSize: pool.count)
    }
}
