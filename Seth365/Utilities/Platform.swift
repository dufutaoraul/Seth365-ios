//
//  Platform.swift
//  Seth365
//
//  苹果手机 / 苹果电脑共用一套代码的垫片：
//  iOS 上什么都不做；macOS 上把 UIImage / UIColor 映射成 AppKit 的同类，
//  并补上几个 iOS 专有的写法，让同一份界面代码两边都能编过。
//

import SwiftUI

#if os(macOS)
import AppKit

typealias UIImage = NSImage
typealias UIColor = NSColor

extension NSImage {
    /// 与 UIImage.pngData() 同名的 PNG 导出
    func pngData() -> Data? {
        guard let tiff = tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }
}

extension Image {
    /// 与 iOS 的 Image(uiImage:) 同名
    init(uiImage: NSImage) {
        self.init(nsImage: uiImage)
    }
}

extension NSColor {
    static var systemBackground: NSColor { .windowBackgroundColor }
    static var secondarySystemBackground: NSColor { .controlBackgroundColor }
    static var systemGroupedBackground: NSColor { .windowBackgroundColor }
}
#endif

extension View {
    /// 导航栏标题用小号居中样式（只有 iOS 有这个概念，macOS 上原样返回）
    @ViewBuilder
    func inlineNavigationTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    /// 整屏弹出：iOS 用全屏覆盖，macOS 没有全屏覆盖就用普通弹窗
    @ViewBuilder
    func oracleFullScreen<Content: View>(isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) -> some View {
        #if os(iOS)
        self.fullScreenCover(isPresented: isPresented, content: content)
        #else
        self.sheet(isPresented: isPresented) {
            content().frame(minWidth: 640, minHeight: 640)
        }
        #endif
    }
}
