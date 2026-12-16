//
//  PhotoSaver.swift
//  Seth365
//
//  「保存到相册」「设为壁纸」两个按钮背后的动作（原 WallpaperDetailView 里的保存逻辑搬到这里）。
//  iOS 没有公开接口能直接设壁纸：「设为壁纸」= 存进相册 + 告诉用户去「照片」里用作壁纸。
//  macOS 上「设为壁纸」直接设成桌面背景。
//

import SwiftUI
import Photos
import Combine
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

@MainActor
final class PhotoSaver: ObservableObject {
    @Published var isSaving = false
    @Published var showSaved = false
    @Published var showGuide = false
    @Published var showDesktopDone = false
    @Published var errorMessage: String?

    /// macOS：已存到「下载」文件夹的提示
    @Published var showSavedToDownloads = false

    /// 存进相册（macOS 上存到「下载」文件夹）。showGuide = true 时成功后弹「怎么设成壁纸」的步骤
    func save(image: UIImage?, showGuide guide: Bool, wallpaper: Wallpaper) {
        guard let image, !isSaving else { return }
        #if os(macOS)
        // 工程开了 Hardened Runtime 却没有「照片」权限的 entitlements，存「照片」会被系统拒；
        // 苹果电脑上改为存进「下载」文件夹并在访达里选中它
        saveToDownloads(image: image, wallpaper: wallpaper)
        return
        #endif
        isSaving = true
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if Self.canAdd(status) {
            perform(image: image, guide: guide)
        } else if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { newStatus in
                DispatchQueue.main.async {
                    if Self.canAdd(newStatus) {
                        self.perform(image: image, guide: guide)
                    } else {
                        self.isSaving = false
                        self.errorMessage = "save.permission.denied".localized
                    }
                }
            }
        } else {
            isSaving = false
            errorMessage = "save.permission.denied".localized
        }
    }

    /// 有没有往相册里加图的权限（「部分照片」只有 iOS 有）
    private nonisolated static func canAdd(_ status: PHAuthorizationStatus) -> Bool {
        #if os(iOS)
        return status == .authorized || status == .limited
        #else
        return status == .authorized
        #endif
    }

    func setAsWallpaper(image: UIImage?, wallpaper: Wallpaper) {
        #if os(macOS)
        setDesktop(image: image, wallpaper: wallpaper)
        #else
        save(image: image, showGuide: true, wallpaper: wallpaper)
        #endif
    }

    private func perform(image: UIImage, guide: Bool) {
        let data = image.pngData() ?? Data()
        PHPhotoLibrary.shared().performChanges({
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
        }) { success, error in
            DispatchQueue.main.async {
                self.isSaving = false
                if success {
                    if guide { self.showGuide = true } else { self.showSaved = true }
                } else {
                    self.errorMessage = error?.localizedDescription ?? "save.failed".localized
                }
            }
        }
    }

    /// 打开「照片」App
    func openPhotos() {
        #if os(iOS)
        if let url = URL(string: "photos-redirect://") {
            UIApplication.shared.open(url)
        }
        #endif
    }

    #if os(macOS)
    private func saveToDownloads(image: UIImage, wallpaper: Wallpaper) {
        guard let data = image.pngData() else { errorMessage = "save.failed".localized; return }
        do {
            let dir = try FileManager.default.url(for: .downloadsDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            let url = dir.appendingPathComponent("Seth365-\(wallpaper.baseName).png")
            try data.write(to: url)
            NSWorkspace.shared.activateFileViewerSelecting([url])
            showSavedToDownloads = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func setDesktop(image: UIImage?, wallpaper: Wallpaper) {
        guard let image, let data = image.pngData(), let screen = NSScreen.main else { return }
        do {
            let dir = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                .appendingPathComponent("Seth365", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            // 文件名每次不同，否则系统以为桌面图没变不刷新
            let url = dir.appendingPathComponent("desktop-\(wallpaper.baseName)-\(Int(Date().timeIntervalSince1970)).png")
            try data.write(to: url)
            try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
            showDesktopDone = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    #endif
}

extension View {
    /// 保存 / 设壁纸的几个结果提示
    func photoSaverAlerts(_ saver: PhotoSaver) -> some View {
        modifier(PhotoSaverAlerts(saver: saver))
    }
}

private struct PhotoSaverAlerts: ViewModifier {
    @ObservedObject var saver: PhotoSaver

    func body(content: Content) -> some View {
        content
            .alert("save.success.title".localized, isPresented: $saver.showSaved) {
                Button("common.ok".localized) { }
            } message: {
                Text("save.success.message".localized)
            }
            .alert("save.success.title".localized, isPresented: $saver.showGuide) {
                Button("common.ok".localized) { }
                #if os(iOS)
                Button("save.open_photos".localized) { saver.openPhotos() }
                #endif
            } message: {
                Text("save.guide.message".localized)
            }
            .alert("save.downloads.done".localized, isPresented: $saver.showSavedToDownloads) {
                Button("common.ok".localized) { }
            }
            .alert("desktop.done".localized, isPresented: $saver.showDesktopDone) {
                Button("common.ok".localized) { }
            }
            .alert("save.failed".localized, isPresented: Binding(get: { saver.errorMessage != nil }, set: { if !$0 { saver.errorMessage = nil } })) {
                Button("common.ok".localized) { saver.errorMessage = nil }
            } message: {
                Text(saver.errorMessage ?? "")
            }
    }
}
