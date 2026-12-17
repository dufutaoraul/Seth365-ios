//
//  ShortcutsGuideView.swift
//  Seth365
//
//  快捷指令配置引导（简洁易懂版）
//

#if os(iOS)
import SwiftUI
import AVKit

/// 快捷指令配置引导页面
struct ShortcutsGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var userDefaults = UserDefaultsManager.shared
    @State private var selectedSection: GuideSection = .setup
    @State private var showVideoPlayer = false

    enum GuideSection: String, CaseIterable {
        case setup = "配置步骤"
        case faq = "常见问题"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("先试换一次，再设定时间", systemImage: "clock.arrow.circlepath")
                            .font(.headline)
                            .foregroundColor(Oracle.gold)
                        Text("只想每天翻牌，跳过这里就好。如果想让 iPhone 自动换壁纸，跟着下面两步做。")
                        Text("① 在「快捷指令」里创建“换壁纸”，手动运行一次。")
                        Text("② 确认墙纸换好了，再到「自动化」里选每天运行的时间。")
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Oracle.panel)
                    .cornerRadius(12)
                    .padding(.horizontal)

                    // 顶部重要提示
                    importantTip

                    // 壁纸偏好设置
                    preferencesSection

                    // 分段选择器
                    Picker("", selection: $selectedSection) {
                        ForEach(GuideSection.allCases, id: \.self) { section in
                            Text(section.rawValue).tag(section)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // 内容区域
                    if selectedSection == .setup {
                        setupStepsSection
                        videoTutorialButton
                    } else {
                        faqSection
                    }
                }
                .padding(.vertical)
            }
            .background(Oracle.night)
            .navigationTitle("自动换壁纸")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        userDefaults.hasSeenShortcutsGuide = true
                        dismiss()
                    }
                }
            }
            .fullScreenCover(isPresented: $showVideoPlayer) {
                VideoPlayerView()
            }
        }
    }

    // MARK: - 视频教程按钮

    private var videoTutorialButton: some View {
        Button(action: { showVideoPlayer = true }) {
            HStack(spacing: 12) {
                Image(systemName: "play.circle.fill")
                    .font(.title)
                    .foregroundColor(.white)

                VStack(alignment: .leading, spacing: 2) {
                    Text("参考视频（旧版界面）")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("如果按钮位置有变化，请以上面的图文步骤为准")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.8))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding()
            .background(
                LinearGradient(
                    colors: [Oracle.auroraViolet, Oracle.panel],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(12)
        }
        .padding(.horizontal)
    }

    // MARK: - 重要提示

    private var importantTip: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 设备信息
            HStack(spacing: 6) {
                Image(systemName: "iphone")
                    .foregroundColor(Oracle.gold)
                Text("你的设备")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text(DeviceInfo.summary)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            // 模拟器警告
            if DeviceInfo.isSimulator {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("模拟器限制")
                        .fontWeight(.bold)
                }

                Text("你正在使用模拟器，「设定墙纸」功能在模拟器上不生效。请在真机上测试完整功能。")
                    .font(.subheadline)
                    .foregroundColor(.orange)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "lightbulb.fill")
                        .foregroundColor(.yellow)
                    Text("核心原理")
                        .fontWeight(.bold)
                }

                Text("使用 iOS「快捷指令」的自动化功能，让手机在指定时间或条件下自动更换壁纸。")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DeviceInfo.isSimulator ? Color.orange.opacity(0.1) : Oracle.gold.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }

    // MARK: - 偏好设置

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("壁纸偏好")
                .font(.headline)
                .padding(.horizontal)

            // 日期范围
            VStack(alignment: .leading, spacing: 8) {
                Text("从哪些日期中随机选择")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(SwitchDateRange.quickSelectCases, id: \.self) { range in
                        rangeButton(range)
                    }
                }
            }
            .padding()
            .background(Oracle.panel)
            .cornerRadius(10)
            .padding(.horizontal)

            // 语言和方向
            HStack(spacing: 12) {
                // 语言
                VStack(alignment: .leading, spacing: 4) {
                    Text("语言")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Picker("", selection: $userDefaults.preferredLanguage) {
                        Text("全部").tag(nil as WallpaperLanguage?)
                        Text("中文").tag(WallpaperLanguage.chinese as WallpaperLanguage?)
                        Text("English").tag(WallpaperLanguage.english as WallpaperLanguage?)
                    }
                    .pickerStyle(.menu)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Oracle.panel)
                .cornerRadius(10)

                // 方向
                VStack(alignment: .leading, spacing: 4) {
                    Text("方向")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Picker("", selection: $userDefaults.preferredOrientation) {
                        Text("全部").tag(nil as WallpaperOrientation?)
                        Text("竖版").tag(WallpaperOrientation.portrait as WallpaperOrientation?)
                        Text("横版").tag(WallpaperOrientation.landscape as WallpaperOrientation?)
                    }
                    .pickerStyle(.menu)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Oracle.panel)
                .cornerRadius(10)
            }
            .padding(.horizontal)
        }
    }

    private func rangeButton(_ range: SwitchDateRange) -> some View {
        Button(action: { userDefaults.switchDateRange = range }) {
            Text(range.displayName)
                .font(.subheadline)
                .fontWeight(userDefaults.switchDateRange == range ? .semibold : .regular)
                .foregroundColor(userDefaults.switchDateRange == range ? .white : .primary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44) // 确保最小触摸目标 44pt
                .background(userDefaults.switchDateRange == range ? Oracle.goldDeep : Color.gray.opacity(0.15))
                .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 配置步骤

    private var setupStepsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            // ========== 第一部分：创建快捷指令 ==========
            partAHeader

            stepView("A1", "新建快捷指令", "打开「快捷指令」App → 点击右上角「+」")

            stepView("A2", "添加获取壁纸动作", "搜索「Seth365」，选择「获取 Seth365 壁纸」。注意别选「保存 Seth365 壁纸到相册」。")

            stepViewSetWallpaper

            stepView("A4", "保存并试运行", "把快捷指令命名为「换壁纸」，点「完成」。轻点刚建好的指令，按提示确认权限，再看看墙纸有没有换好。")

            // ========== 第二部分：创建自动化 ==========
            partBHeader

            automationTriggerOptions

            stepView("B2", "选择快捷指令", "动作选「运行快捷指令」→ 选择刚才创建的「换壁纸」")

            stepView("B3", "完成设置", "选择「立即运行」。如果看到的是「运行前询问」，请把它关闭。最后点「完成」。")

            // 打开快捷指令按钮
            Button(action: openShortcutsApp) {
                HStack {
                    Image(systemName: "arrow.up.forward.app")
                    Text("打开快捷指令 App")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Oracle.goldDeep)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
        }
        .padding(.horizontal)
    }

    // 第一部分标题
    private var partAHeader: some View {
        HStack(spacing: 8) {
            Text("A")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(Oracle.auroraViolet)
                .clipShape(Circle())
            Text("创建快捷指令")
                .font(.headline)
                .fontWeight(.bold)
            Spacer()
            Text("只需创建一次")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.top, 8)
    }

    // 第二部分标题
    private var partBHeader: some View {
        HStack(spacing: 8) {
            Text("B")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(Color.green)
                .clipShape(Circle())
            Text("创建自动化")
                .font(.headline)
                .fontWeight(.bold)
            Spacer()
            Text("设置触发条件")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.top, 16)
    }

    // A3: 设定墙纸（详细说明必须关闭的选项）
    private var stepViewSetWallpaper: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Text("A3")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(width: 28, height: 28)
                    .background(Oracle.goldDeep)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text("添加设定墙纸动作")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text("底部搜索「墙纸」→ 点击「设定墙纸照片」→ 点击这条动作末尾的圆形小箭头「>」展开隐藏选项")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // 墙纸显示灰色的解决方法
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(Oracle.gold)
                    Text("如果「墙纸」显示灰色无法选择：")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("1. 点击右下角「运行」按钮，先运行一次")
                    Text("2. 运行后「墙纸」会变成蓝色")
                    Text("3. 点击选择出现的壁纸选项即可")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Oracle.gold.opacity(0.1))
            .cornerRadius(8)
            .padding(.leading, 40)

            // 必须关闭的选项 - 更醒目的提示
            VStack(alignment: .leading, spacing: 10) {
                // 警告标题
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text("重要！点开「>」后，必须手动关闭以下 3 个开关：")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.red)
                }

                // 位置设置
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("位置")
                        .font(.subheadline)
                    Spacer()
                    Text("锁定屏幕和主屏幕")
                        .font(.caption)
                        .foregroundColor(Oracle.gold)
                }

                Divider()

                // 三个必须关闭的开关
                VStack(alignment: .leading, spacing: 8) {
                    toggleOffRow("显示预览", description: "关闭后自动设置，无需确认")
                    toggleOffRow("裁剪到主体", description: "关闭后保持原图完整")
                    toggleOffRow("易读性模糊", description: "关闭后壁纸不会变模糊")
                }

                // 补充说明
                Text("💡 这些是 iOS 系统选项，需要手动关闭一次，之后就会记住设置")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.15))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.red.opacity(0.5), lineWidth: 2)
            )
            .padding(.leading, 40)
        }
        .padding()
        .background(Oracle.panel)
        .cornerRadius(10)
    }

    /// 必须关闭的开关行
    private func toggleOffRow(_ name: String, description: String) -> some View {
        HStack(spacing: 8) {
            // 模拟关闭状态的开关图标
            ZStack {
                Capsule()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 36, height: 22)
                Circle()
                    .fill(Color.white)
                    .frame(width: 18, height: 18)
                    .offset(x: -7)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text("← 关闭")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.red)
        }
    }

    private func settingRow(_ name: String, _ value: String, isToggle: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: isToggle ? "toggle.power.off" : "checkmark.circle.fill")
                .font(.caption)
                .foregroundColor(isToggle ? .red : .green)
            Text(name)
                .font(.caption)
            Spacer()
            Text(value)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // B1: 自动化触发方式选择
    private var automationTriggerOptions: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Text("B1")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(width: 28, height: 28)
                    .background(Oracle.goldDeep)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text("新建自动化")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text(automationCreatePath)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // 两种触发方式
            VStack(spacing: 10) {
                // 定时触发
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.fill")
                            .foregroundColor(.green)
                        Text("方式一：定时触发")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text("推荐")
                            .font(.caption2)
                            .foregroundColor(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.green)
                            .cornerRadius(3)
                    }
                    Text("选择「特定时间」→ 设置每天几点换壁纸")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("💡 想一天换多次？需要创建多个自动化，每个设置不同时间")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)

                // 打开App触发
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "app.badge.fill")
                            .foregroundColor(.orange)
                        Text("方式二：打开App时触发")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    Text("选择「App」→「打开」→ 选择App")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("💡 可多选！选择微信、抖音、微博等，打开任意一个都会换壁纸")
                        .font(.caption)
                        .foregroundColor(Oracle.gold)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            }
            .padding(.leading, 40)
        }
        .padding()
        .background(Oracle.panel)
        .cornerRadius(10)
    }

    /// 创建自动化的路径（根据iOS版本不同）
    private var automationCreatePath: String {
        if DeviceInfo.isiOS18OrLater {
            return "底部点「自动化」→ 右上角「+」"
        } else if DeviceInfo.isiOS17 {
            return "底部点「自动化」→「新建自动化」"
        } else {
            return "底部点「自动化」→「创建个人自动化」"
        }
    }

    private func stepView(_ number: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(Oracle.goldDeep)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(detail)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Oracle.panel)
        .cornerRadius(10)
    }

    // MARK: - 常见问题

    private var faqSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 模拟器特别提示
            if DeviceInfo.isSimulator {
                faqItem(
                    question: "为什么壁纸没有换？",
                    answer: "你正在使用模拟器。iOS 模拟器不支持「设定墙纸」功能，请在真机上测试。",
                    isHighlighted: true
                )
            }

            faqItem(
                question: "快捷指令报错无法设置壁纸？",
                answer: "请确保 iOS 系统已更新到最新版本。前往「设置 → 通用 → 软件更新」检查并更新。",
                isHighlighted: true
            )

            faqItem(
                question: "设置了定时，但壁纸没换？",
                answer: faqTimingNotWorkAnswer
            )

            faqItem(
                question: "设置了「打开App」触发，关闭App后不生效？",
                answer: "「打开App」触发只在你打开那个App时才生效。如果想不打开任何App就自动换，请使用「定时触发」。"
            )

            // iOS 18 特有问题
            if DeviceInfo.isiOS18OrLater {
                faqItem(
                    question: "运行时弹出错误提示？",
                    answer: "先看看墙纸有没有换好。如果没换，打开「快捷指令」，手动运行一次「换壁纸」。根据提示检查权限，并确认「设定墙纸照片」用的是上一步获取的壁纸。",
                    isHighlighted: true
                )
            }

            faqItem(
                question: "主屏幕壁纸变模糊了？",
                answer: faqBlurryAnswer
            )

            faqItem(
                question: "为什么「设定墙纸」动作有 3 个开关要手动关闭？",
                answer: "这 3 个选项（显示预览、裁剪到主体、易读性模糊）是 iOS 系统的设置，App 无法控制默认值。好消息是：只需要关闭一次，系统会记住你的选择，以后就不用再设置了。"
            )

            faqItem(
                question: "想设置多个触发条件？",
                answer: "先创建一个快捷指令（包含获取壁纸和设定墙纸两个动作），然后创建多个自动化都调用这个快捷指令即可。"
            )

            faqItem(
                question: "可以解锁手机时自动换吗？",
                answer: "抱歉，iOS 不支持「解锁屏幕」作为触发条件。建议使用定时触发，或设置「打开常用App」触发。"
            )

            faqItem(
                question: "需要联网才能换壁纸吗？",
                answer: "不需要。当前版本已内置 \(AppInfo.totalBundledWallpapers) 张壁纸，翻牌、抽牌和自动换壁纸都可以完全离线使用。"
            )
        }
        .padding(.horizontal)
    }

    /// 定时不生效的答案（根据iOS版本）
    private var faqTimingNotWorkAnswer: String {
        if DeviceInfo.isiOS18OrLater {
            return "检查以下设置：\n1. 自动化设为「立即运行」而不是「运行前询问」\n2. iOS 18 用户：确保已关闭「运行时通知」"
        } else {
            return "检查自动化是否设为「立即运行」而不是「运行前询问」。"
        }
    }

    /// 壁纸模糊的答案（根据iOS版本）
    private var faqBlurryAnswer: String {
        if DeviceInfo.isiOS18OrLater {
            return "设置 → 墙纸 → 点击主屏幕预览 → 关闭「模糊」\n\niOS 18 用户也可以长按主屏幕 → 点击右下角「自定」→ 关闭模糊效果"
        } else {
            return "设置 → 墙纸 → 点击主屏幕预览 → 关闭「模糊」"
        }
    }

    private func faqItem(question: String, answer: String, isHighlighted: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                Text("Q")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(width: 20, height: 20)
                    .background(isHighlighted ? Color.red : Color.orange)
                    .cornerRadius(4)

                Text(question)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(isHighlighted ? .red : .primary)
            }

            Text(answer)
                .font(.caption)
                .foregroundColor(isHighlighted ? .red.opacity(0.8) : .secondary)
                .padding(.leading, 28)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isHighlighted ? Color.red.opacity(0.1) : Oracle.panel)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isHighlighted ? Color.red.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }

    // MARK: - 方法

    private func openShortcutsApp() {
        if let url = URL(string: "shortcuts://") {
            UIApplication.shared.open(url)
        }
    }
}

#Preview {
    ShortcutsGuideView()
}

// MARK: - 视频播放器视图

struct VideoPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let player = player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
            } else {
                ProgressView()
                    .tint(.white)
            }

            // 关闭按钮
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white.opacity(0.8))
                            .padding()
                    }
                }
                Spacer()
            }
        }
        .onAppear {
            setupPlayer()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }

    private func setupPlayer() {
        // 配置音频会话，确保有声音
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("音频会话配置失败: \(error)")
        }

        guard let videoURL = Bundle.main.url(forResource: "shortcuts_guide", withExtension: "mp4") else {
            print("视频文件未找到")
            return
        }
        player = AVPlayer(url: videoURL)
        player?.play()
    }
}

#Preview {
    VideoPlayerView()
}
#endif
