//
//  AppUpdateService.swift
//  Seth365
//
//  App Store 版本检测服务
//

import Foundation
import Combine

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// App Store 版本检测服务
class AppUpdateService: ObservableObject {
    /// 共享实例
    static let shared = AppUpdateService()

    private static let appStoreID = "6756804155"

    /// 是否正在检查
    @Published var isChecking = false

    /// 最新版本号
    @Published var latestVersion: String?

    /// 是否有新版本
    @Published var hasUpdate = false

    /// 检查错误信息
    @Published var errorMessage: String?

    /// App Store 链接
    @Published var appStoreURL: URL?

    /// 上次检查时间
    @Published var lastCheckTime: Date?

    private init() {}

    // MARK: - iTunes Lookup API

    /// iTunes Lookup API 响应结构
    private struct iTunesLookupResponse: Decodable {
        let resultCount: Int
        let results: [AppInfo]

        struct AppInfo: Decodable {
            let version: String
            let trackViewUrl: String
            let trackId: Int
        }
    }

    // MARK: - 检查更新

    /// 检查 App Store 是否有新版本
    @MainActor
    func checkForUpdate() async {
        isChecking = true
        errorMessage = nil

        // iTunes Lookup API URL（优先中国区，无结果时回退全球区；带时间戳防缓存）
        let ts = Int(Date().timeIntervalSince1970)
        let urls = [
            "https://itunes.apple.com/cn/lookup?id=\(Self.appStoreID)&_t=\(ts)",
            "https://itunes.apple.com/lookup?id=\(Self.appStoreID)&_t=\(ts)"
        ].compactMap { URL(string: $0) }

        guard !urls.isEmpty else {
            errorMessage = "无法构建请求 URL"
            isChecking = false
            return
        }

        do {
            var matched: iTunesLookupResponse.AppInfo?
            for url in urls {
                var request = URLRequest(url: url)
                request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      httpResponse.statusCode == 200 else {
                    continue
                }

                let lookupResponse = try JSONDecoder().decode(iTunesLookupResponse.self, from: data)
                if let first = lookupResponse.results.first {
                    matched = first
                    break
                }
            }

            if let appInfo = matched {
                latestVersion = appInfo.version
                appStoreURL = URL(string: appInfo.trackViewUrl)

                let currentVersion = AppInfo.version
                hasUpdate = isVersion(appInfo.version, newerThan: currentVersion)

                lastCheckTime = Date()
            } else {
                latestVersion = nil
                hasUpdate = false
                errorMessage = "App 尚未上架 App Store"
            }
        } catch {
            errorMessage = "检查更新失败: \(error.localizedDescription)"
        }

        isChecking = false
    }

    // MARK: - 版本比较

    /// 比较两个版本号，判断 version1 是否比 version2 更新
    private func isVersion(_ version1: String, newerThan version2: String) -> Bool {
        let v1Components = version1.split(separator: ".").compactMap { Int($0) }
        let v2Components = version2.split(separator: ".").compactMap { Int($0) }

        // 补齐版本号位数
        let maxCount = max(v1Components.count, v2Components.count)
        var v1 = v1Components
        var v2 = v2Components

        while v1.count < maxCount { v1.append(0) }
        while v2.count < maxCount { v2.append(0) }

        // 逐位比较
        for i in 0..<maxCount {
            if v1[i] > v2[i] {
                return true
            } else if v1[i] < v2[i] {
                return false
            }
        }

        return false
    }

    // MARK: - 打开 App Store

    /// 打开 App Store 页面
    func openAppStore() {
        guard let url = appStoreURL ?? URL(string: "https://apps.apple.com/app/id\(Self.appStoreID)") else { return }
        #if os(iOS)
        UIApplication.shared.open(url)
        #elseif os(macOS)
        // 苹果电脑上没有 UIApplication：用系统默认方式打开链接
        NSWorkspace.shared.open(url)
        #endif
    }
}
