//
//  TodayCardView.swift
//  Seth365
//
//  今日一牌 / 某一天的牌（照安卓牌版 ui/screens/TodayScreen.kt）。
//  - 今天还没自动翻过：先亮牌背，稍停后自动翻开（每天只这一次，带翻牌声）；也可以轻点提前翻
//  - 抽到的牌：亮牌背后翻开，带翻牌声
//  - 其余情况：进来时快速翻开一次，不出声
//  - 下方一排是这一天的 8 张（语言 × 方向 × 第 1/2 张），点哪张主牌就换成哪张
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

struct TodayCardView: View {
    let date: Date
    let source: CardSource
    var initialKind: String? = nil
    let onDraw: () -> Void
    let onBackToToday: () -> Void
    /// 能不能开始翻牌：启动页已消失、今日页真正可见、App 在前台（由 ContentView 给）
    let canReveal: Bool
    /// 进来时这张牌已经翻过（同一次抽牌切页签回来）：直接显示翻开的，不再翻、不再响
    let alreadyRevealed: Bool
    /// 翻开那一刻通知外面（ContentView 用来记住「这次抽牌已经翻过」）
    var onRevealed: () -> Void = {}

    private let wallpapers: [Wallpaper]
    @State private var selected: Wallpaper
    @State private var mainImage: UIImage?
    @State private var mainLoadedKey: String?
    @State private var thumbs: [String: UIImage] = [:]
    @State private var flipped = false
    @State private var needsRitual: Bool
    @State private var showFull = false
    @State private var errorMessage: String?
    @State private var showMissingMonthUpdateAlert = false
    /// 本页是否已提示过加载失败（一天 8 张同时加载，断网只提示一次）
    @State private var loadErrorShown = false
    @StateObject private var saver = PhotoSaver()

    init(date: Date, source: CardSource, initialKind: String? = nil,
         canReveal: Bool, alreadyRevealed: Bool = false,
         onDraw: @escaping () -> Void, onBackToToday: @escaping () -> Void, onRevealed: @escaping () -> Void = {}) {
        self.date = date
        self.source = source
        self.initialKind = initialKind
        self.canReveal = canReveal
        self.alreadyRevealed = alreadyRevealed
        self.onDraw = onDraw
        self.onBackToToday = onBackToToday
        self.onRevealed = onRevealed
        let all = Wallpaper.allWallpapers(for: date)
        self.wallpapers = all
        let kind = initialKind ?? OracleDeck.preferredKind
        _selected = State(initialValue: all.first { OracleDeck.kind(of: $0) == kind } ?? all[0])
        _needsRitual = State(initialValue: !alreadyRevealed && (source == .drawn || (source == .today && !OracleDeck.isRevealed(date))))
        _flipped = State(initialValue: alreadyRevealed)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            titleBlock
            mainCard
            hintLine
            thumbStrip
            Spacer().frame(height: 10)
            actionButtons
            Spacer().frame(height: 12)
        }
        .padding(.horizontal, 22)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .task(id: OracleDeck.kind(of: selected)) { await loadMain() }
        .task { await loadThumbs() }
        // 启动页消失、App 回到前台时 canReveal 变 true 才开始计时；中途变 false（切后台）任务被取消，回来再重新计时
        .task(id: canReveal) { await flipWhenReady() }
        .oracleFullScreen(isPresented: $showFull) {
            FullCardView(image: mainImage) { showFull = false }
        }
        .alert("common.tip".localized, isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok".localized) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .alert("需要更新版本", isPresented: $showMissingMonthUpdateAlert) {
            Button("前往更新") { AppUpdateService.shared.openAppStore() }
            Button("稍后", role: .cancel) {}
        } message: {
            Text("当前版本暂未包含该月壁纸，前往 App Store 更新至最新版本即可解锁。")
        }
        .photoSaverAlerts(saver)
    }

    // MARK: - 顶栏：品牌 + 右侧「抽一张」

    private var header: some View {
        HStack {
            if source == .today {
                Text("SETH · 365")
                    .oracleFont(12)
                    .tracking(4)
                    .foregroundColor(Oracle.gold)
                    .lineLimit(1)
                    .fixedSize()
            } else {
                OracleHeaderPill(title: "oracle.back_today".localized, systemImage: "chevron.left", action: onBackToToday)
            }
            Spacer(minLength: 8)
            OracleHeaderPill(
                title: (source == .drawn ? "oracle.draw_again" : "oracle.draw").localized,
                systemImage: "sparkles",
                gold: true,
                action: onDraw
            )
        }
        .frame(minHeight: 48)
    }

    // MARK: - 小标题 + 日期

    private var titleBlock: some View {
        VStack(spacing: 2) {
            Text(sourceTitle)
                .oracleFont(11)
                .tracking(3)
                .foregroundColor(Oracle.inkFaint)
                .lineLimit(1)
            Text(Self.dateTitle(date))
                .oracleFont(20, .bold, serif: true)
                .tracking(2)
                .foregroundColor(Oracle.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    private var sourceTitle: String {
        switch source {
        case .today: return "oracle.today_card".localized
        case .past: return "oracle.past_card".localized
        case .drawn: return "oracle.drawn_card".localized
        }
    }

    /// 「12月16日 星期三」/「Wednesday, 12/16」（固定公历）
    static func dateTitle(_ date: Date) -> String {
        let cal = DateUtils.calendar
        let f = DateFormatter()
        f.calendar = cal
        f.locale = Locale(identifier: OracleDeck.prefersChineseUI ? "zh_Hans" : "en_US")
        f.dateFormat = "EEEE"
        return String(format: "oracle.date_title".localized,
                      cal.component(.month, from: date), cal.component(.day, from: date), f.string(from: date))
    }

    // MARK: - 主牌

    private var mainCard: some View {
        GeometryReader { geo in
            let portrait = selected.orientation == .portrait
            let ratio: CGFloat = portrait ? 9.0 / 16.0 : 16.0 / 9.0
            let availW = geo.size.width
            let availH = max(geo.size.height - 8, 10)
            let size: CGSize = availW / availH > ratio
                ? CGSize(width: availH * ratio, height: availH)
                : CGSize(width: availW, height: availW / ratio)
            ZStack {
                // 牌后面的一团金色光晕
                RadialGradient(colors: [Oracle.gold.opacity(flipped ? 0.28 : 0.12), .clear],
                               center: .center, startRadius: 0, endRadius: max(size.width, size.height) * 0.62)
                    .frame(width: size.width * 1.25, height: size.height * 1.1)
                OracleFlipCard(
                    angle: flipped ? 180 : 0,
                    back: OracleCardBack(date: date, corner: 16),
                    front: OracleCardFace(image: mainLoadedKey == selected.cacheKey ? mainImage : nil, corner: 16, borderWidth: 2)
                )
                .frame(width: size.width, height: size.height)
                .shadow(color: .black.opacity(0.5), radius: 18, y: 6)
                .animation(.easeInOut(duration: needsRitual ? 1.0 : 0.6), value: flipped)
                .contentShape(Rectangle())
                .onTapGesture {
                    if !flipped {
                        reveal(withSound: needsRitual)
                    } else if mainImage != nil {
                        showFull = true
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    // MARK: - 提示一行

    private var hintLine: some View {
        Text((flipped ? "oracle.view_hint" : "oracle.reveal_hint").localized)
            .oracleFont(11)
            .tracking(1)
            .foregroundColor(Oracle.inkFaint)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(minHeight: 26)
    }

    // MARK: - 这一天的 8 张小牌

    /// 下方那排小牌显示哪几张：抽到的牌只显示设备里已经有图的（被抽中的那张一定显示），不为此联网；
    /// 今日页、从牌册点进来的那一天照旧 8 张都显示
    private var stripWallpapers: [Wallpaper] {
        guard source == .drawn else { return wallpapers }
        return wallpapers.filter { $0.id == selected.id || OracleDeck.hasLocalImage($0) }
    }

    private var thumbStrip: some View {
        let items = stripWallpapers
        return HStack(spacing: 0) {
            ForEach(items) { w in
                let isSel = w.id == selected.id
                let portrait = w.orientation == .portrait
                let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
                ZStack {
                    if flipped, let thumb = thumbs[w.cacheKey] {
                        Image(uiImage: thumb)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .opacity(isSel ? 1 : 0.55)
                    } else {
                        OracleCardBack(date: date, corner: 4, label: nil, compact: true)
                    }
                }
                .frame(width: portrait ? 28 : 34, height: portrait ? 50 : 20)
                .clipShape(shape)
                .overlay(shape.stroke(isSel ? Oracle.goldBright : Oracle.gold.opacity(0.35), lineWidth: isSel ? 1.5 : 0.5))
                .frame(maxWidth: items.count == wallpapers.count ? .infinity : 40, minHeight: 54)
                .contentShape(Rectangle())
                .onTapGesture {
                    if flipped && !isSel {
                        selected = w
                        OracleDeck.setPreferredKind(w)
                    }
                }
            }
        }
        .frame(height: 58)
    }

    // MARK: - 操作按钮

    private var actionButtons: some View {
        HStack(spacing: 10) {
            OracleOutlineButton(title: "oracle.save".localized) {
                saver.save(image: currentImage, showGuide: false, wallpaper: selected)
            }
            OracleGoldButton(title: "oracle.set_wallpaper".localized) {
                saver.setAsWallpaper(image: currentImage, wallpaper: selected)
            }
        }
        // 牌没翻开、或图还没加载好时按钮不可点（变暗），免得点了没反应
        .disabled(!flipped || currentImage == nil)
    }

    private var currentImage: UIImage? {
        mainLoadedKey == selected.cacheKey ? mainImage : nil
    }

    // MARK: - 翻牌

    private func flipWhenReady() async {
        #if DEBUG
        // 调试包启动参数 -uiHoldBack YES：一直停在牌背（云端截「牌背未翻」用）
        if UserDefaults.standard.bool(forKey: "uiHoldBack") { return }
        #endif
        guard canReveal, !flipped else { return }
        do {
            try await Task.sleep(nanoseconds: needsRitual ? 1_100_000_000 : 250_000_000)
        } catch {
            return      // 被取消（切走页签 / 切到后台）：不翻、不响、不记
        }
        guard !Task.isCancelled, canReveal, !flipped else { return }
        reveal(withSound: needsRitual)
    }

    private func reveal(withSound: Bool) {
        // 只有 App 在前台、今日页可见时才出声（canReveal 已包含这两个条件）
        if withSound && canReveal { FlipSound.shared.play() }
        flipped = true
        if source == .today { OracleDeck.markRevealed(date) }
        onRevealed()
    }

    // MARK: - 读图（读图顺序沿用 ImageCacheService：内存 → 磁盘缓存 → 安装包 → 联网）

    private func loadMain() async {
        let w = selected
        do {
            let image = try await ImageCacheService.shared.getOrDownloadImage(for: w)
            if w == selected {
                mainImage = image
                mainLoadedKey = w.cacheKey
            }
        } catch {
            if !OracleDeck.hasLocalImage(w) {
                showMissingMonthUpdateAlert = true
            } else {
                showLoadErrorOnce()
            }
        }
    }

    private func loadThumbs() async {
        for w in stripWallpapers {
            if Task.isCancelled { return }
            if let t = await Self.thumbnail(for: w) {
                thumbs[w.cacheKey] = t
            } else if source != .drawn && !OracleDeck.hasLocalImage(w) {
                // 本地没有（老用户的往年日子）：联网取一次，取到后会缓存到本地，再从缓存解小图
                do {
                    _ = try await ImageCacheService.shared.getOrDownloadImage(for: w)
                    if let t = await Self.thumbnail(for: w) { thumbs[w.cacheKey] = t }
                } catch {
                    showLoadErrorOnce()
                }
            }
        }
    }

    private static func thumbnail(for w: Wallpaper) async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            OracleDeck.localThumbnail(w, maxPixel: 160)
        }.value
    }

    private func showLoadErrorOnce() {
        guard !loadErrorShown else { return }
        loadErrorShown = true
        errorMessage = "wallpaper.load.failed.network".localized
    }
}

// MARK: - 看大图

/// 整屏黑底，完整显示这张图，可双指缩放；轻点 ✕ 或单击关闭
struct FullCardView: View {
    let image: UIImage?
    let onClose: () -> Void
    @State private var scale: CGFloat = 1

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .scaleEffect(scale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { scale = $0 }
                            .onEnded { _ in withAnimation { scale = max(1, min(scale, 3)) } }
                    )
                    .onTapGesture(count: 2) { withAnimation { scale = scale > 1 ? 1 : 2 } }
                    .onTapGesture { onClose() }
            }
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.black.opacity(0.5)))
            }
            .buttonStyle(.plain)
            .padding(.top, 12)
            .padding(.trailing, 18)
        }
    }
}
