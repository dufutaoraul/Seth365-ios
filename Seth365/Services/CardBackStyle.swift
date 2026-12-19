//
//  CardBackStyle.swift
//  Seth365
//
//  「十二月令」12 款心灵家园专属牌背：
//  - 默认跟随当月自动切换（auto）
//  - 也支持手动固定任意一个月度款式（01..12）
//  - 资源位于 Bundle 内 CardBacks/month_01.webp .. month_12.webp（由 Xcode 构建脚本复制）
//

import Foundation
import SwiftUI
import ImageIO
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// 牌背样式选项
enum CardBackChoice: String, CaseIterable, Identifiable {
    case auto = "auto"
    case m01 = "01"
    case m02 = "02"
    case m03 = "03"
    case m04 = "04"
    case m05 = "05"
    case m06 = "06"
    case m07 = "07"
    case m08 = "08"
    case m09 = "09"
    case m10 = "10"
    case m11 = "11"
    case m12 = "12"

    var id: String { rawValue }

    /// 12 款月度主题（按 1–12 月顺序）
    static var monthlyCases: [CardBackChoice] {
        [.m01, .m02, .m03, .m04, .m05, .m06, .m07, .m08, .m09, .m10, .m11, .m12]
    }

    /// 固定的月份（auto 为 nil，其余为 1...12）
    var fixedMonth: Int? {
        guard self != .auto, let m = Int(rawValue), (1...12).contains(m) else { return nil }
        return m
    }

    /// 结合给定日期解析实际展示的月份（1...12）
    func resolvedMonth(for date: Date) -> Int {
        if let fixedMonth { return fixedMonth }
        let m = DateUtils.calendar.component(.month, from: date)
        return min(max(m, 1), 12)
    }

    /// 本地化名称（例如「跟随当月自动换」「1月 · 象牙棉纸」）
    var localizedName: String {
        "card_back.\(rawValue)".localized
    }

    /// 本地化月度主题副标题（auto 为 nil）
    var localizedTheme: String? {
        guard self != .auto else { return nil }
        return "card_back.theme.\(rawValue)".localized
    }
}

/// 牌背图片读取与内存缓存（iOS / macOS 共用）
final class CardBackStore {
    static let shared = CardBackStore()

    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 48
    }

    /// 读取指定月份（1...12）的牌背图。maxPixel == 0 表示原图分辨率（941×1672）。
    func image(forMonth month: Int, maxPixel: Int = 0) -> UIImage? {
        let m = min(max(month, 1), 12)
        let key = "\(m)-\(maxPixel)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        guard let resourcePath = Bundle.main.resourcePath else { return nil }
        let fileName = String(format: "month_%02d.webp", m)
        let fullPath = "\(resourcePath)/CardBacks/\(fileName)"
        guard let data = FileManager.default.contents(atPath: fullPath),
              let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }

        let cgImage: CGImage?
        if maxPixel > 0 {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixel
            ]
            cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        } else {
            cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
        }
        guard let cg = cgImage else { return nil }

        #if os(macOS)
        let result = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        #else
        let result = UIImage(cgImage: cg)
        #endif
        cache.setObject(result, forKey: key)
        return result
    }

    /// 根据日期与用户偏好读取牌背图
    func image(for date: Date, choice: CardBackChoice, maxPixel: Int = 0) -> UIImage? {
        image(forMonth: choice.resolvedMonth(for: date), maxPixel: maxPixel)
    }
}
