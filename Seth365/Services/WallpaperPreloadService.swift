//
//  WallpaperPreloadService.swift
//  Seth365
//
//  壁纸预加载服务（新版起不再批量下载，只保留状态接口；单张图按需联网见 ImageCacheService）
//

import Foundation
// UIImage 在 macOS 上是 NSImage 的别名，见 Platform.swift
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif
import Combine

/// 壁纸预加载服务
class WallpaperPreloadService: ObservableObject {
    /// 共享实例
    @MainActor static let shared = WallpaperPreloadService()

    /// 是否正在加载
    @Published var isLoading = false

    /// 当前加载进度 (0.0 - 1.0)
    @Published var progress: Double = 0.0

    /// 加载状态消息
    @Published var statusMessage: String = ""

    /// 已下载数量
    @Published var downloadedCount: Int = 0

    /// 总数量
    @Published var totalCount: Int = 0

    /// 是否有错误
    @Published var hasError = false

    /// 错误消息
    @Published var errorMessage: String = ""

    /// 后台下载管理器
    private let backgroundDownloader = BackgroundDownloadManager.shared

    /// Combine 订阅
    private var cancellables = Set<AnyCancellable>()

    private init() {
        // 监听后台下载进度
        setupBackgroundDownloadObservers()
    }

    /// 设置后台下载监听
    private func setupBackgroundDownloadObservers() {
        // 监听下载进度
        backgroundDownloader.$progress
            .receive(on: DispatchQueue.main)
            .sink { [weak self] progress in
                self?.progress = progress
            }
            .store(in: &cancellables)

        // 监听完成数量
        backgroundDownloader.$completedCount
            .receive(on: DispatchQueue.main)
            .sink { [weak self] count in
                self?.downloadedCount = count
            }
            .store(in: &cancellables)

        // 监听总数量
        backgroundDownloader.$totalCount
            .receive(on: DispatchQueue.main)
            .sink { [weak self] count in
                if count > 0 {
                    self?.totalCount = count
                }
            }
            .store(in: &cancellables)

        // 监听下载状态
        backgroundDownloader.$isDownloading
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isDownloading in
                self?.isLoading = isDownloading
                if !isDownloading && (self?.totalCount ?? 0) > 0 {
                    self?.statusMessage = "下载完成"
                }
            }
            .store(in: &cancellables)

        // 监听错误
        backgroundDownloader.$errorMessage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                if let error = error {
                    self?.hasError = true
                    self?.errorMessage = error
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - 主同步方法

    /// 预加载壁纸
    /// 新版起不再批量下载：2026年12月和2027年的图都内置在安装包里，
    /// 更早的图（只有老用户能看）在翻看时按需联网取一张、存进缓存（见 ImageCacheService.getOrDownloadImage）。
    /// 这里直接报告「已就绪」，不发起任何下载，也不留下转圈状态。
    @MainActor
    func preloadWallpapers() async {
        markReadyWithoutDownloading()
    }

    /// 预加载壁纸（前台同步模式）——同样不再批量下载，直接报告「已就绪」
    @MainActor
    func preloadWallpapersSync() async {
        markReadyWithoutDownloading()
    }

    // MARK: - 检查待下载资源

    /// 检查待下载的壁纸数量和大小（不实际下载）
    /// 新版不再批量下载，固定返回 0 张
    /// - Returns: (count: 待下载数量, size: 估算大小字符串)
    @MainActor
    func checkPendingDownloads() async -> (count: Int, size: String) {
        return (0, "0 MB")
    }

    // MARK: - 辅助方法

    /// 把状态复位为「已就绪、无下载」
    @MainActor
    private func markReadyWithoutDownloading() {
        isLoading = false
        progress = 0.0
        downloadedCount = 0
        totalCount = 0
        hasError = false
        errorMessage = ""
        statusMessage = "壁纸已就绪"
        appLog(.info, "新版不再批量下载壁纸，跳过预加载", source: "Preload")
    }

    /// 仅预加载今日壁纸
    @MainActor
    func preloadTodayWallpapers() async {
        isLoading = true
        progress = 0.0
        downloadedCount = 0

        let wallpapers = Wallpaper.allWallpapers(for: Date())
        totalCount = wallpapers.count
        statusMessage = "正在下载今日壁纸..."

        for (index, wallpaper) in wallpapers.enumerated() {
            do {
                _ = try await ImageCacheService.shared.getOrDownloadImage(for: wallpaper)
            } catch {
                // 忽略错误，继续下载
            }

            downloadedCount = index + 1
            progress = Double(downloadedCount) / Double(totalCount)
        }

        statusMessage = "今日壁纸已准备就绪"
        isLoading = false
    }

    /// 检查是否需要预加载
    func shouldPreload() -> Bool {
        // 简单检查：版本号为0表示从未同步过
        return UserDefaultsManager.shared.wallpaperVersion == 0
    }

    // MARK: - 强制更新

    /// 清除缓存并重新下载
    @MainActor
    func clearAndRedownload() async {
        appLog(.info, "开始强制更新...", source: "Preload")

        // 1. 清除图片缓存
        appLog(.info, "清除图片缓存...", source: "Preload")
        await ImageCacheService.shared.clearAllCache()

        // 2. 清除 URLSession 缓存
        appLog(.info, "清除网络缓存...", source: "Preload")
        URLCache.shared.removeAllCachedResponses()

        // 3. 清除壁纸版本号（强制重新同步）
        UserDefaultsManager.shared.clearWallpaperVersion()

        // 4. 重新同步
        appLog(.info, "开始重新同步...", source: "Preload")
        await preloadWallpapers()
    }

    // MARK: - 检查更新

    /// 检查是否有新壁纸（不下载，只检查）
    @MainActor
    func checkForUpdates() async -> Bool {
        let config = await WallpaperConfigService.shared.fetchConfig()
        let localVersion = UserDefaultsManager.shared.wallpaperVersion
        return config.version > localVersion
    }
}
