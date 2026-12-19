//
//  ContentView.swift
//  Seth365
//
//  Created by 刘文骏 on 2025/12/11.
//
//  根视图：「每日一牌」三个页签（今日一牌 / 牌册 / 设置），照安卓牌版 MainActivity.kt
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

struct ContentView: View {
    // 调试包可用启动参数 -uiTab N 直接打开第 N 个页面（0 今日一牌、1 牌册、2 设置；云端截图自查用），正式包恒为 0
    @State private var selectedTab: Int = {
        #if DEBUG
        return UserDefaults.standard.integer(forKey: "uiTab")
        #else
        return 0
        #endif
    }()
    @State private var route: TodayRoute = .today
    /// 每抽一次换一个，让同一天再抽到时也重新翻一次牌
    @State private var drawToken = UUID()
    /// 已经翻开过的那次抽牌（切页签回来时直接显示翻开的，不再翻、不再响）
    @State private var revealedDrawToken: UUID?
    /// 「今日」是哪天；回到前台时发现过了零点就换成新的一天
    @State private var todayDate = AppClock.today
    @Environment(\.scenePhase) private var scenePhase
    @State private var toast: String?
    @State private var isReady = false
    @State private var showSplash = true
    @State private var dismissedUpdateVersion: String?
    @StateObject private var updateService = AppUpdateService.shared

    var body: some View {
        ZStack {
            OracleSky()

            VStack(spacing: 0) {
                Group {
                    switch selectedTab {
                    case 1:
                        AlbumView(onDayTap: openDay)
                            .id("album-\(DateUtils.formatDayString(todayDate))")
                    case 2:
                        SettingsView()
                    default:
                        VStack(spacing: 0) {
                            if updateService.hasUpdate,
                               let latest = updateService.latestVersion,
                               dismissedUpdateVersion != latest {
                                updateBanner(latest: latest)
                            }
                            todayPage
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                OracleTabBar(selected: $selectedTab, settingsBadge: updateService.hasUpdate) { tab in
                    // 再点一次「今日一牌」回到今天
                    if tab == 0 && selectedTab == 0 { route = .today }
                    selectedTab = tab
                }
            }
            .opacity(showSplash ? 0 : 1)

            if let toast {
                VStack {
                    Spacer()
                    OracleToast(text: toast)
                        .padding(.bottom, 140)
                }
                .transition(.opacity)
                .allowsHitTesting(false)
            }

            // 启动欢迎页
            if showSplash {
                SplashView(isReady: $isReady)
                    .transition(.opacity)
            }
        }
        .foregroundColor(Oracle.ink)
        .tint(Oracle.gold)
        .preferredColorScheme(.dark)
        .oracleTypeLimit()
        .onChange(of: scenePhase) { phase in
            // 隔夜：App 挂在后台过了零点，回到前台时按新日期重建今日页（新的一天走首次翻牌）
            guard phase == .active else { return }
            let now = AppClock.today
            if now != todayDate {
                todayDate = now
                if case .day(let d, _, _) = route, d == now { route = .today }
            }
            if updateService.lastCheckTime == nil || Date().timeIntervalSince(updateService.lastCheckTime!) > 12 * 3600 {
                Task { await updateService.checkForUpdate() }
            }
        }
        .onChange(of: isReady) { newValue in
            if newValue {
                withAnimation(.easeInOut(duration: 0.5)) {
                    showSplash = false
                }
                #if DEBUG
                // 调试包启动参数 -uiAutoDraw YES：进来就抽一张（云端截「抽一张」结果用）
                if UserDefaults.standard.bool(forKey: "uiAutoDraw") { drawRandom() }
                #endif
                // 检查 App Store 是否有新版本
                Task {
                    await updateService.checkForUpdate()
                }
            }
        }
    }

    // MARK: - 今日一牌

    @ViewBuilder
    private var todayPage: some View {
        switch route {
        case .today:
            // id 带日期：过了零点换新的一天时整页重建，标题、牌面、小图一起换
            TodayCardView(date: todayDate, source: .today, canReveal: canReveal, onDraw: drawRandom, onBackToToday: {})
                .id("today-\(DateUtils.formatDayString(todayDate))")
        case let .day(date, source, kind):
            let token = drawToken
            TodayCardView(date: date, source: source, initialKind: kind,
                          canReveal: canReveal,
                          alreadyRevealed: source == .drawn && revealedDrawToken == token,
                          onDraw: drawRandom,
                          onBackToToday: { route = .today },
                          onRevealed: { if source == .drawn { revealedDrawToken = token } })
                .id("\(DateUtils.formatDayString(date))-\(kind ?? "")-\(token)")
        }
    }

    /// 今日页真正可见（启动页已消失）且 App 在前台，才允许开始翻牌、出声
    private var canReveal: Bool {
        !showSplash && scenePhase == .active
    }

    private func openDay(_ date: Date) {
        let day = DateUtils.calendar.startOfDay(for: date)
        route = day == todayDate ? .today : .day(date: day, source: .past, kind: nil)
        selectedTab = 0
    }

    /// 抽一张：只从本地有图、已解锁的日子里抽，绝不联网（见 OracleDeck）
    private func drawRandom() {
        let current: Date? = {
            switch route {
            case .today: return todayDate
            case let .day(date, _, _): return date
            }
        }()
        guard let result = OracleDeck.draw(avoiding: current) else {
            showToast("oracle.draw.empty".localized)
            return
        }
        if result.poolSize == 1 {
            showToast("oracle.draw.only_one".localized)
        }
        drawToken = UUID()
        route = .day(date: result.date, source: .drawn, kind: result.kind)
        selectedTab = 0
    }

    private func updateBanner(latest: String) -> some View {
        HStack(spacing: 8) {
            Button(action: { updateService.openAppStore() }) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.circle.fill")
                        .oracleFont(13, .semibold)
                        .foregroundColor(Oracle.goldBright)
                    Text("发现新版本 \(latest) · 点此更新")
                        .oracleFont(13, .medium)
                        .foregroundColor(Oracle.goldBright)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: { dismissedUpdateVersion = latest }) {
                Image(systemName: "xmark")
                    .oracleFont(11, .semibold)
                    .foregroundColor(Oracle.inkSoft)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Oracle.panel)
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Oracle.gold.opacity(0.6), lineWidth: 1))
        )
        .padding(.horizontal, 22)
        .padding(.top, 6)
    }

    private func showToast(_ text: String) {
        withAnimation { toast = text }
        Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            await MainActor.run {
                if toast == text { withAnimation { toast = nil } }
            }
        }
    }
}

// MARK: - 底部页签

/// 底部三个页签：图标和文字排成一行，选中的那个垫一枚淡金胶囊
struct OracleTabBar: View {
    @Binding var selected: Int
    let settingsBadge: Bool
    let onSelect: (Int) -> Void

    private let items: [(icon: String, key: String)] = [
        ("sparkles", "oracle.tab.today"),
        ("rectangle.stack", "oracle.tab.album"),
        ("slider.horizontal.3", "oracle.tab.settings")
    ]

    var body: some View {
        VStack(spacing: 0) {
            Oracle.panelLine.frame(height: 1)
            HStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { i in
                    let on = selected == i
                    let tint = on ? Oracle.goldBright : Oracle.inkFaint
                    Button(action: { onSelect(i) }) {
                        HStack(spacing: 5) {
                            Image(systemName: items[i].icon)
                                .oracleFont(14, .semibold)
                            Text(items[i].key.localized)
                                .oracleFont(13, on ? .semibold : .regular)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .foregroundColor(tint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(on ? Oracle.gold.opacity(0.13) : .clear))
                        .overlay(alignment: .topTrailing) {
                            if i == 2 && settingsBadge {
                                Circle().fill(Color.red).frame(width: 8, height: 8).offset(x: 2, y: -1)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .background(Oracle.nightDeep.opacity(0.55).ignoresSafeArea(edges: .bottom))
    }
}

// MARK: - 启动欢迎页

struct SplashView: View {
    @Binding var isReady: Bool
    @State private var isAnimating = false
    @State private var statusText = "splash.loading".localized

    var body: some View {
        ZStack {
            OracleSky()

            VStack(spacing: 26) {
                Spacer()

                OracleCardBack(date: AppClock.today, corner: 12)
                    .frame(width: 96, height: 170)
                    .shadow(color: Oracle.gold.opacity(isAnimating ? 0.45 : 0.15), radius: 24)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: isAnimating)

                Text("Seth365")
                    .font(.system(size: 40, weight: .bold, design: .serif))
                    .foregroundColor(Oracle.goldBright)
                    .lineLimit(1)

                Text("splash.subtitle".localized)
                    .oracleFont(17)
                    .foregroundColor(Oracle.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Spacer()

                VStack(spacing: 12) {
                    ProgressView()
                        .tint(Oracle.gold)
                    Text(statusText)
                        .oracleFont(14)
                        .foregroundColor(Oracle.inkFaint)
                        .lineLimit(1)
                }
                .padding(.bottom, 60)
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            isAnimating = true
            prepareApp()
        }
    }

    private func prepareApp() {
        // 内置壁纸已经在安装包里，无需加载；短暂停留让用户看到欢迎页
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await MainActor.run { statusText = "splash.ready".localized }
            try? await Task.sleep(nanoseconds: 500_000_000)
            await MainActor.run { isReady = true }
        }
    }
}

#Preview {
    ContentView()
}
