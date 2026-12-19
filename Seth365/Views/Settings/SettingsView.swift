//
//  SettingsView.swift
//  Seth365
//
//  设置页面（简化版）
//

import SwiftUI

/// 设置页面
struct SettingsView: View {
    @ObservedObject private var userDefaults = UserDefaultsManager.shared
    @StateObject private var updateService = AppUpdateService.shared
    @State private var showShortcutsGuide = false
    /// 翻牌声选择列表是否打开。调试包可用启动参数 -uiFlipSoundPicker YES：
    /// 先正常显示设置页，1 秒后再像用户点了那一行一样推进列表页（云端截图自查用）
    @State private var showFlipSoundPicker = false
    /// 牌背样式选择页是否打开（调试包可用 -uiCardBackPicker YES 自动推入截图）
    @State private var showCardBackPicker = false

    var body: some View {
        NavigationStack {
            List {
                // MARK: - 牌背样式 & 翻牌声
                Section {
                    // 一行「牌背样式 · 当前选项」，点开是「十二月令」12 款牌背选择页
                    Button(action: { showCardBackPicker = true }) {
                        HStack(spacing: 10) {
                            OracleCardBack(date: AppClock.today, corner: 3, label: nil, compact: true)
                                .frame(width: 18, height: 32)
                            Text("settings.card_back".localized)
                                .foregroundColor(Oracle.ink)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(userDefaults.cardBackChoice.localizedName)
                                .foregroundColor(Oracle.inkSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(Oracle.inkFaint)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    // 一行「翻牌声 · 当前选项」，点开是选择列表（说明文字紧贴此行）
                    Button(action: { showFlipSoundPicker = true }) {
                        HStack {
                            Text("settings.flip_sound".localized)
                                .foregroundColor(Oracle.ink)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(userDefaults.flipSoundChoice.localizedName)
                                .foregroundColor(Oracle.inkSoft)
                                .lineLimit(1)
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(Oracle.inkFaint)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                } header: {
                    sectionHeader("settings.card".localized)
                } footer: {
                    sectionFooter(FlipSoundPickerView.hintText)
                }
                .listRowBackground(Oracle.panel)

                // MARK: - 壁纸偏好
                Section {
                    // 语言选择（三选项）
                    languagePicker

                    // 方向选择（三选项）
                    orientationPicker

                    #if os(iOS)
                    // 显示模式选择器（只影响快捷指令自动换壁纸，快捷指令只有 iOS 有）
                    Picker("settings.display_mode".localized, selection: $userDefaults.displayMode) {
                        ForEach(WallpaperDisplayMode.allCases) { mode in
                            Text(mode.localizedDisplayName).tag(mode)
                        }
                    }
                    #endif
                } header: {
                    sectionHeader("settings.preferences".localized)
                } footer: {
                    sectionFooter("settings.preferences.hint".localized)
                }
                .listRowBackground(Oracle.panel)

                #if os(iOS)
                // MARK: - 显示模式预览
                Section {
                    // 预览
                    DisplayModePreviewView(displayMode: userDefaults.displayMode)
                        .frame(height: 200)
                        .listRowInsets(EdgeInsets())
                        .id("preview_\(userDefaults.displayMode.rawValue)")

                    // 应用按钮
                    Button(action: {
                        NotificationCenter.default.post(name: .displayModeChanged, object: nil)
                        showDisplayModeApplied = true
                    }) {
                        HStack {
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                            Text("settings.display_mode.apply".localized)
                            Spacer()
                        }
                    }
                    .foregroundColor(Oracle.onGold)
                    .listRowBackground(Oracle.goldGradient)
                } header: {
                    sectionHeader("settings.display_mode.preview".localized)
                } footer: {
                    sectionFooter("settings.display_mode.apply_hint".localized)
                }
                .alert("settings.display_mode.applied".localized, isPresented: $showDisplayModeApplied) {
                    Button("common.ok".localized) { }
                } message: {
                    Text(String(format: "settings.display_mode.applied_message".localized, userDefaults.displayMode.localizedDisplayName))
                }

                // MARK: - 自动换壁纸
                Section {
                    Button(action: { showShortcutsGuide = true }) {
                        HStack {
                            Image(systemName: "wand.and.stars")
                                .foregroundColor(Oracle.gold)
                            Text("settings.auto.shortcuts".localized)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(Oracle.inkSoft)
                                .font(.caption)
                        }
                    }
                    .foregroundColor(Oracle.ink)
                } header: {
                    sectionHeader("settings.shortcuts".localized)
                } footer: {
                    sectionFooter("settings.shortcuts.hint".localized)
                }
                .listRowBackground(Oracle.panel)
                #endif

                // MARK: - 版本更新
                Section {
                    // 当前版本
                    HStack {
                        Text("settings.version.current".localized)
                        Spacer()
                        Text(AppInfo.version)
                            .foregroundColor(Oracle.inkSoft)
                    }

                    // 最新版本（如果有）
                    if let latestVersion = updateService.latestVersion {
                        HStack {
                            Text("settings.version.latest".localized)
                            Spacer()
                            HStack(spacing: 4) {
                                Text(latestVersion)
                                if updateService.hasUpdate {
                                    Image(systemName: "arrow.up.circle.fill")
                                        .foregroundColor(Oracle.goldBright)
                                }
                            }
                            .foregroundColor(updateService.hasUpdate ? Oracle.goldBright : .secondary)
                        }
                    }

                    // 检查更新按钮
                    Button(action: {
                        Task {
                            await updateService.checkForUpdate()
                        }
                    }) {
                        HStack {
                            if updateService.isChecking {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("settings.version.checking".localized)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text("settings.version.check".localized)
                            }
                            Spacer()
                            if let lastCheck = updateService.lastCheckTime {
                                Text(formatLastCheckTime(lastCheck))
                                    .font(.caption)
                                    .foregroundColor(Oracle.inkSoft)
                            }
                        }
                    }
                    .disabled(updateService.isChecking)

                    // 如果有新版本，显示更新按钮
                    if updateService.hasUpdate {
                        Button(action: {
                            updateService.openAppStore()
                        }) {
                            HStack {
                                Image(systemName: "arrow.down.app.fill")
                                    .foregroundColor(Oracle.onGold)
                                Text("settings.version.go_update".localized)
                                    .fontWeight(.medium)
                            }
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 44) // 确保最小触摸目标 44pt
                            .background(Oracle.goldGradient)
                            .foregroundColor(Oracle.onGold)
                            .cornerRadius(8)
                        }
                        .listRowBackground(Color.clear)
                    }

                    // 错误信息
                    if let error = updateService.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                } header: {
                    sectionHeader("settings.version".localized)
                } footer: {
                    if updateService.hasUpdate {
                        sectionFooter("settings.version.update_available".localized)
                    } else if updateService.latestVersion != nil {
                        sectionFooter("settings.version.up_to_date".localized)
                    }
                }
                .listRowBackground(Oracle.panel)

                // MARK: - 关于
                Section {
                    HStack {
                        Text("settings.about.period".localized)
                        Spacer()
                        // 按新老用户显示起止日期（老用户从 2025.12.21 起，新用户从 2026.12.01 起）
                        Text(DateUtils.availablePeriodText)
                            .foregroundColor(Oracle.inkSoft)
                    }

                    HStack {
                        Text("settings.about.daily_count".localized)
                        Spacer()
                        Text("settings.about.daily_count_value".localized)
                            .foregroundColor(Oracle.inkSoft)
                    }

                    HStack {
                        Text("settings.about.bundled".localized)
                        Spacer()
                        Text(String(format: "settings.about.bundled_value".localized, AppInfo.totalBundledWallpapers))
                            .foregroundColor(Oracle.inkSoft)
                    }
                } header: {
                    sectionHeader("settings.about".localized)
                }
                .listRowBackground(Oracle.panel)

                // MARK: - 调试
                Section {
                    NavigationLink(destination: DebugLogView()) {
                        HStack {
                            Image(systemName: "doc.text.magnifyingglass")
                                .foregroundColor(Oracle.gold)
                            Text("settings.debug.logs".localized)
                            Spacer()
                            if DebugLogService.shared.recentErrors().count > 0 {
                                Text(String(format: "settings.debug.errors".localized, DebugLogService.shared.recentErrors().count))
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                    }
                } header: {
                    sectionHeader("settings.debug".localized)
                } footer: {
                    sectionFooter("settings.debug.hint".localized)
                }
                .listRowBackground(Oracle.panel)
            }
            .scrollContentBackground(.hidden)
            .background(OracleSky())
            .navigationTitle("settings.title".localized)
            .navigationDestination(isPresented: $showFlipSoundPicker) {
                FlipSoundPickerView()
            }
            .navigationDestination(isPresented: $showCardBackPicker) {
                CardBackPickerView()
            }
            #if DEBUG
            .task {
                if UserDefaults.standard.bool(forKey: "uiCardBackPicker") {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    showCardBackPicker = true
                } else if UserDefaults.standard.bool(forKey: "uiFlipSoundPicker") {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    showFlipSoundPicker = true
                }
            }
            #endif
            #if os(iOS)
            .sheet(isPresented: $showShortcutsGuide) {
                ShortcutsGuideView()
            }
            #endif
        }
    }

    // MARK: - 分组标题（烫金）

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .foregroundColor(Oracle.gold)
            .lineLimit(1)
    }

    // MARK: - 分组说明文字（可换行，macOS 上也不截成「…」）

    private func sectionFooter(_ text: String) -> some View {
        Text(text)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - 语言选择器

    private var languagePicker: some View {
        Picker("settings.language".localized, selection: $userDefaults.preferredLanguage) {
            Text("common.all".localized).tag(nil as WallpaperLanguage?)
            Text("language.chinese".localized).tag(WallpaperLanguage.chinese as WallpaperLanguage?)
            Text("language.english".localized).tag(WallpaperLanguage.english as WallpaperLanguage?)
        }
    }

    // MARK: - 方向选择器

    private var orientationPicker: some View {
        Picker("settings.orientation".localized, selection: $userDefaults.preferredOrientation) {
            Text("common.all".localized).tag(nil as WallpaperOrientation?)
            Text("orientation.portrait".localized).tag(WallpaperOrientation.portrait as WallpaperOrientation?)
            Text("orientation.landscape".localized).tag(WallpaperOrientation.landscape as WallpaperOrientation?)
        }
    }

    // MARK: - 显示模式状态

    @State private var showDisplayModeApplied = false

    // MARK: - 时间格式化

    private func formatLastCheckTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.locale = Locale.current
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - 显示模式预览视图

struct DisplayModePreviewView: View {
    let displayMode: WallpaperDisplayMode
    @State private var previewImage: UIImage?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景色
                backgroundColor
                    .cornerRadius(12)

                if let image = previewImage {
                    previewContent(image: image, geometry: geometry)
                } else {
                    ProgressView()
                }
            }
        }
        .onAppear {
            loadPreviewImage()
        }
    }

    private var backgroundColor: Color {
        switch displayMode {
        case .fitBlack:
            return .black
        case .fitWhite:
            return .white
        default:
            return .black
        }
    }

    @ViewBuilder
    private func previewContent(image: UIImage, geometry: GeometryProxy) -> some View {
        switch displayMode {
        case .fitBlack, .fitWhite:
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .stretch:
            Image(uiImage: image)
                .resizable()
                .frame(width: geometry.size.width, height: geometry.size.height)

        case .cropCenter:
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()

        case .cropTop:
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
                .clipped()

        case .blurBackground:
            ZStack {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                    .blur(radius: 20)
                    .scaleEffect(1.1)

                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func loadPreviewImage() {
        // 加载今日第一张壁纸作为预览
        let todayWallpapers = Wallpaper.allWallpapers(for: Date())
        guard let firstWallpaper = todayWallpapers.first else { return }

        Task {
            do {
                let image = try await ImageCacheService.shared.getOrDownloadImage(for: firstWallpaper)
                await MainActor.run {
                    self.previewImage = image
                }
            } catch {
                // 忽略错误
            }
        }
    }
}

#Preview {
    SettingsView()
}

// MARK: - 翻牌声选择列表

/// 纸牌 / 钟声 / 颂钵 / 竖琴 / 关闭：点哪个立即生效并试听一次
struct FlipSoundPickerView: View {
    @ObservedObject private var userDefaults = UserDefaultsManager.shared
    @Environment(\.dismiss) private var dismiss

    /// 说明文字：苹果电脑没有「手机静音」，只说可以试听
    static var hintText: String {
        #if os(macOS)
        return "settings.flip_sound.hint_mac".localized
        #else
        return "settings.flip_sound.hint".localized
        #endif
    }

    var body: some View {
        #if os(macOS)
        // 苹果电脑的窗口标题栏里不一定有返回按钮：列表上方放一行明确的「‹ 设置」，保证能退回设置页
        VStack(alignment: .leading, spacing: 0) {
            Button(action: { dismiss() }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .semibold))
                    Text("settings.title".localized)
                        .oracleFont(14)
                        .lineLimit(1)
                }
                .foregroundColor(Oracle.goldBright)
                .padding(.horizontal, 12)
                .frame(minHeight: 30)
                .background(Capsule().fill(Color.white.opacity(0.08)))
                .overlay(Capsule().stroke(Oracle.gold.opacity(0.5), lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.leading, 16)
            .padding(.top, 12)
            .padding(.bottom, 4)
            choiceList
        }
        .background(OracleSky())
        .navigationTitle("settings.flip_sound".localized)
        #else
        choiceList
            .navigationTitle("settings.flip_sound".localized)
            .inlineNavigationTitle()
        #endif
    }

    private var choiceList: some View {
        List {
            Section {
                ForEach(FlipSoundChoice.allCases) { choice in
                    Button(action: {
                        userDefaults.flipSoundChoice = choice
                        FlipSound.shared.play(choice)
                    }) {
                        HStack {
                            Text(choice.localizedName)
                                .foregroundColor(Oracle.ink)
                                .lineLimit(1)
                            Spacer()
                            if userDefaults.flipSoundChoice == choice {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundColor(Oracle.goldBright)
                            }
                        }
                        .frame(minHeight: 36)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } footer: {
                Text(Self.hintText)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .listRowBackground(Oracle.panel)
        }
        .scrollContentBackground(.hidden)
        .background(OracleSky())
    }
}

// MARK: - 牌背样式选择页（「十二月令」12 款心灵家园专属牌背）

struct CardBackPickerView: View {
    @ObservedObject private var userDefaults = UserDefaultsManager.shared
    @Environment(\.dismiss) private var dismiss

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 0) {
            Button(action: { dismiss() }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .semibold))
                    Text("settings.title".localized)
                        .oracleFont(14)
                        .lineLimit(1)
                }
                .foregroundColor(Oracle.goldBright)
                .padding(.horizontal, 12)
                .frame(minHeight: 30)
                .background(Capsule().fill(Color.white.opacity(0.08)))
                .overlay(Capsule().stroke(Oracle.gold.opacity(0.5), lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.leading, 16)
            .padding(.top, 12)
            .padding(.bottom, 4)
            content
        }
        .background(OracleSky())
        .navigationTitle("settings.card_back".localized)
        #else
        content
            .navigationTitle("settings.card_back".localized)
            .inlineNavigationTitle()
        #endif
    }

    private var content: some View {
        let autoMonth = CardBackChoice.auto.resolvedMonth(for: AppClock.today)
        let isAuto = userDefaults.cardBackChoice == .auto

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 顶部：跟随当月自动换
                Button(action: { userDefaults.cardBackChoice = .auto }) {
                    HStack(spacing: 14) {
                        previewThumbnail(month: autoMonth, maxPixel: 360, corner: 8)
                            .frame(width: 48, height: 85)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(isAuto ? Oracle.goldBright : Oracle.gold.opacity(0.5), lineWidth: isAuto ? 1.8 : 0.8)
                            )

                        VStack(alignment: .leading, spacing: 5) {
                            Text("card_back.auto".localized)
                                .oracleFont(16, .semibold)
                                .foregroundColor(isAuto ? Oracle.goldBright : Oracle.ink)
                                .lineLimit(1)
                            Text("card_back.auto.desc".localized)
                                .oracleFont(12)
                                .foregroundColor(Oracle.inkSoft)
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                                .multilineTextAlignment(.leading)
                        }

                        Spacer(minLength: 4)

                        if isAuto {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(Oracle.goldBright)
                        } else {
                            Image(systemName: "circle")
                                .font(.system(size: 22))
                                .foregroundColor(Oracle.inkFaint.opacity(0.6))
                        }
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Oracle.panel)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isAuto ? Oracle.goldBright : Oracle.panelLine, lineWidth: isAuto ? 1.5 : 1)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                // 分区标题
                Text("settings.card_back.fixed_section".localized)
                    .oracleFont(13, .semibold)
                    .foregroundColor(Oracle.gold)
                    .padding(.top, 4)
                    .padding(.leading, 2)

                // 12 款 3 列网格
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(CardBackChoice.monthlyCases) { choice in
                        let selected = userDefaults.cardBackChoice == choice
                        let m = choice.fixedMonth ?? 1
                        Button(action: { userDefaults.cardBackChoice = choice }) {
                            VStack(spacing: 6) {
                                Color.clear
                                    .aspectRatio(9.0 / 16.0, contentMode: .fit)
                                    .overlay {
                                        previewThumbnail(month: m, maxPixel: 360, corner: 10)
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(selected ? Oracle.goldBright : Oracle.gold.opacity(0.32), lineWidth: selected ? 2.2 : 0.8)
                                    )
                                    .overlay(alignment: .topTrailing) {
                                        if selected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 18, weight: .bold))
                                                .foregroundColor(Oracle.goldBright)
                                                .background(Circle().fill(Oracle.nightDeep).padding(2))
                                                .padding(5)
                                        }
                                    }
                                    .shadow(color: .black.opacity(selected ? 0.5 : 0.3), radius: selected ? 8 : 4, y: 3)

                                VStack(spacing: 2) {
                                    Text(choice.localizedName)
                                        .oracleFont(12, selected ? .semibold : .medium)
                                        .foregroundColor(selected ? Oracle.goldBright : Oracle.ink)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                    if let theme = choice.localizedTheme {
                                        Text(theme)
                                            .oracleFont(10)
                                            .foregroundColor(Oracle.inkFaint)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                    }
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background(OracleSky())
    }

    @ViewBuilder
    private func previewThumbnail(month: Int, maxPixel: Int, corner: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        if let img = CardBackStore.shared.image(forMonth: month, maxPixel: maxPixel) {
            Image(uiImage: img)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .clipped()
                .clipShape(shape)
        } else {
            Oracle.cardBackTop
                .clipShape(shape)
        }
    }
}
