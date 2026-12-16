//
//  AppDelegate.swift
//  Seth365
//
//  处理后台下载回调
//

#if os(iOS)
import UIKit

class AppDelegate: NSObject, UIApplicationDelegate {

    /// 处理后台 URLSession 事件
    /// iOS 在后台下载完成时会调用此方法
    func application(
        _ application: UIApplication,
        handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        appLog(.info, "收到后台会话事件: \(identifier)", source: "AppDelegate")

        if identifier == BackgroundDownloadManager.backgroundSessionIdentifier {
            // 保存完成回调，等所有下载事件处理完后调用
            BackgroundDownloadManager.shared.backgroundCompletionHandler = completionHandler
        } else {
            completionHandler()
        }
    }

    /// App 启动完成
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        appLog(.info, "App 启动完成", source: "AppDelegate")

        // 新版不再批量下载壁纸：不再恢复旧版留下的后台下载任务，
        // 而是把它们全部取消，避免升级后继续在后台下载几个 G 的图
        BackgroundDownloadManager.shared.cancelAllDownloads()

        return true
    }
}
#endif
