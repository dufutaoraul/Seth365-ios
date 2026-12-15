//
//  AppInfo.swift
//  Seth365
//
//  应用信息工具类
//

import Foundation

/// 应用信息工具类
enum AppInfo {
    /// 应用版本号（如 "1.0.0"）
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    /// 构建号（如 "1"）
    static var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    /// 完整版本字符串（如 "1.0.0 (1)"）
    static var fullVersion: String {
        "\(version) (\(build))"
    }

    /// 应用名称
    static var appName: String {
        Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String
            ?? Bundle.main.infoDictionary?["CFBundleName"] as? String
            ?? "Seth365"
    }

    /// Bundle ID
    static var bundleID: String {
        Bundle.main.bundleIdentifier ?? "com.futuremind2075.Seth365"
    }

    /// 内置壁纸信息（如 "2026.12: 248张, 2027.1: 248张"）
    static var bundledWallpaperInfo: String {
        let info = bundledWallpaperCounts().map { "\($0.year).\($0.month): \($0.count)张" }
        return info.isEmpty ? "暂无内置壁纸" : info.joined(separator: ", ")
    }

    /// 内置壁纸总数
    static var totalBundledWallpapers: Int {
        bundledWallpaperCounts().reduce(0) { $0 + $1.count }
    }

    /// 遍历 Bundle 里 Wallpapers/ 下实际存在的「年/月」目录（如 Wallpapers/27/03），
    /// 统计每个目录里的壁纸数量（.heic 和 .webp 都算）
    /// - Returns: 按年月升序的 (年, 月, 张数)，只含张数大于 0 的目录
    private static func bundledWallpaperCounts() -> [(year: Int, month: Int, count: Int)] {
        guard let resourcePath = Bundle.main.resourcePath else { return [] }
        let fileManager = FileManager.default
        let rootPath = "\(resourcePath)/Wallpapers"

        guard let yearDirs = try? fileManager.contentsOfDirectory(atPath: rootPath) else { return [] }

        var result: [(year: Int, month: Int, count: Int)] = []
        for yearDir in yearDirs {
            // 只认数字命名的年份目录（年后两位，如 26、27）
            guard let yearPrefix = Int(yearDir),
                  let monthDirs = try? fileManager.contentsOfDirectory(atPath: "\(rootPath)/\(yearDir)") else {
                continue
            }
            for monthDir in monthDirs {
                // 只认数字命名的月份目录（如 01、12）
                guard let month = Int(monthDir),
                      let files = try? fileManager.contentsOfDirectory(atPath: "\(rootPath)/\(yearDir)/\(monthDir)") else {
                    continue
                }
                let count = files.filter { isWallpaperFile($0) }.count
                if count > 0 {
                    result.append((year: 2000 + yearPrefix, month: month, count: count))
                }
            }
        }

        return result.sorted { ($0.year, $0.month) < ($1.year, $1.month) }
    }

    /// 是否是壁纸图片文件（内置格式：.heic 或 .webp）
    private static func isWallpaperFile(_ fileName: String) -> Bool {
        let lowercased = fileName.lowercased()
        return lowercased.hasSuffix(".heic") || lowercased.hasSuffix(".webp")
    }
}
