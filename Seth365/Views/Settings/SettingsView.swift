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

    var body: some View {
        NavigationStack {
            List {
                // MARK: - 翻牌声
                Section {
                    Toggle(isOn: $userDefaults.flipSoundEnabled) {
                        Text("settings.flip_sound".localized)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .tint(Oracle.gold)
                } header: {
                    sectionHeader("settings.card".localized)
                } footer: {
                    Text("settings.flip_sound.hint".localized)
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
                    Picker("显示模式", selection: $userDefaults.displayMode) {
                        ForEach(WallpaperDisplayMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    #endif
                } header: {
                    sectionHeader("settings.preferences".localized)
                } footer: {
                    Text("settings.preferences.hint".localized)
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
                            Text("应用此显示模式")
                            Spacer()
                        }
                    }
                    .foregroundColor(Oracle.onGold)
                    .listRowBackground(Oracle.goldGradient)
                } header: {
                    sectionHeader("显示模式预览")
                } footer: {
                    Text("选择显示模式后点击「应用」按钮生效")
                }
                .alert("已应用", isPresented: $showDisplayModeApplied) {
                    Button("好的") { }
                } message: {
                    Text("显示模式已更改为「\(userDefaults.displayMode.displayName)」")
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
                    Text("settings.shortcuts.hint".localized)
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
                        Text("settings.version.update_available".localized)
                    } else if updateService.latestVersion != nil {
                        Text("settings.version.up_to_date".localized)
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
                    Text("settings.debug.hint".localized)
                }
                .listRowBackground(Oracle.panel)
            }
            .scrollContentBackground(.hidden)
            .background(OracleSky())
            .navigationTitle("settings.title".localized)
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
