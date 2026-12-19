//
//  OracleTheme.swift
//  Seth365
//
//  「每日一牌」主题：夜空蓝 + 烫金（照安卓牌版 ui/theme/Oracle.kt、ui/components/OracleComponents.kt）。
//  全 App 只有这一套配色，不分浅色/深色。
//  约定：所有按钮/标签文字一律单行（lineLimit(1)），放不下就缩字，绝不换行。
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

// MARK: - 配色

enum Oracle {
    // 夜空
    static let night = Color(hex: 0x17163A)
    static let nightDeep = Color(hex: 0x0B0A1F)
    static let panel = Color(hex: 0x211F4E)            // 卡片、列表行底
    static let panelLine = Color(hex: 0xE3C57D).opacity(0.2)

    // 烫金
    static let gold = Color(hex: 0xE3C57D)
    static let goldBright = Color(hex: 0xF1D795)
    static let goldDeep = Color(hex: 0xC99C4A)
    static let onGold = Color(hex: 0x1B1530)

    // 文字
    static let ink = Color(hex: 0xF8EDCB)              // 主文字：暖白
    static let inkSoft = Color(hex: 0xC9C3DE)          // 次要文字
    static let inkFaint = Color(hex: 0x8F89B5)         // 提示、未选中

    // 牌背
    static let cardBackTop = Color(hex: 0x232154)
    static let cardBackBottom = Color(hex: 0x14133A)

    // 夜空里的几团光
    static let auroraViolet = Color(hex: 0x6A4BD6)
    static let auroraBlue = Color(hex: 0x2A6FC2)
    static let auroraRose = Color(hex: 0xA84E8E)

    static let skyGradient = LinearGradient(
        stops: [
            .init(color: Color(hex: 0x15143A), location: 0),
            .init(color: Color(hex: 0x0E0D29), location: 0.5),
            .init(color: Color(hex: 0x07061A), location: 1)
        ],
        startPoint: .top, endPoint: .bottom
    )

    static let goldGradient = LinearGradient(colors: [goldBright, goldDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

// MARK: - 字号（跟随系统大字体，但上限由根视图的 dynamicTypeSize 封顶）

/// 和安卓的 sp 一样：写的是「标准字号」，系统字体调大时按比例放大
private struct OracleFontModifier: ViewModifier {
    @ScaledMetric private var size: CGFloat
    let weight: Font.Weight
    let serif: Bool

    init(size: CGFloat, weight: Font.Weight, serif: Bool) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
        self.weight = weight
        self.serif = serif
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: serif ? .serif : .default))
    }
}

extension View {
    func oracleFont(_ size: CGFloat, _ weight: Font.Weight = .regular, serif: Bool = false) -> some View {
        modifier(OracleFontModifier(size: size, weight: weight, serif: serif))
    }

    /// 系统大字体的上限：约 1.12 倍（安卓那边限制在 0.9–1.15 倍，见决策 21）
    func oracleTypeLimit() -> some View {
        dynamicTypeSize(.small ... .xLarge)
    }
}

// MARK: - 夜空背景（会动）

/// 整屏夜空：近黑深靛蓝底 + 四团缓慢游动的柔光 + 一百多颗呼吸的星 + 偶尔一道流星
struct OracleSky: View {
    private struct Star { let x, y, s, phase, speed: Double }

    private static let stars: [Star] = {
        var rng = SeededRandom(seed: 365)
        return (0..<130).map { _ in
            Star(x: rng.next(), y: rng.next(), s: rng.next(), phase: rng.next() * 6.28, speed: 0.4 + rng.next() * 1.1)
        }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000)
                let w = size.width, h = size.height

                func glow(_ color: Color, _ alpha: Double, _ cx: Double, _ cy: Double, _ radius: Double) {
                    let c = CGPoint(x: cx * w, y: cy * h)
                    let r = radius * h
                    let gradient = Gradient(colors: [color.opacity(alpha), color.opacity(alpha * 0.35), .clear])
                    context.fill(
                        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                        with: .radialGradient(gradient, center: c, startRadius: 0, endRadius: r)
                    )
                }
                glow(Oracle.auroraViolet, 0.34, 0.15 + 0.12 * sin(t / 23), 0.10 + 0.06 * cos(t / 31), 0.52)
                glow(Oracle.auroraBlue, 0.26, 0.92 + 0.10 * cos(t / 27), 0.42 + 0.10 * sin(t / 19), 0.46)
                glow(Oracle.auroraRose, 0.13, 0.10 + 0.14 * sin(t / 29 + 2), 0.72 + 0.08 * cos(t / 37), 0.40)
                glow(Oracle.goldDeep, 0.12, 0.55 + 0.16 * sin(t / 41 + 1), 1.02, 0.38)

                for st in Self.stars {
                    let twinkle = 0.55 + 0.45 * sin(t * st.speed + st.phase)
                    let color = st.s > 0.72 ? Oracle.goldBright : Color.white
                    let c = CGPoint(x: st.x * w, y: st.y * h)
                    let r = 0.35 + st.s * 0.75
                    context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                                 with: .color(color.opacity((0.12 + st.s * 0.55) * twinkle)))
                    if st.s > 0.95 {
                        let a = 0.5 * twinkle
                        let rr = r * 4
                        context.fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                                     with: .color(color.opacity(a * 0.25)))
                        let arm = r * 7
                        var cross = Path()
                        cross.move(to: CGPoint(x: c.x - arm, y: c.y)); cross.addLine(to: CGPoint(x: c.x + arm, y: c.y))
                        cross.move(to: CGPoint(x: c.x, y: c.y - arm)); cross.addLine(to: CGPoint(x: c.x, y: c.y + arm))
                        context.stroke(cross, with: .color(color.opacity(a)), lineWidth: 0.6)
                    }
                }

                // 流星：每 11 秒一道，持续约 1.2 秒
                let cycle = 11.0
                let k = Int(t / cycle)
                let p = (t - Double(k) * cycle) / 1.2
                if p < 1 {
                    var rng = SeededRandom(seed: UInt64(k) &* 7919 &+ 13)
                    let sx = (0.35 + rng.next() * 0.6) * w
                    let sy = rng.next() * 0.30 * h
                    let len = w * 0.55
                    let head = CGPoint(x: sx - len * p, y: sy + len * 0.45 * p)
                    let tail = CGPoint(x: head.x + w * 0.16, y: head.y - w * 0.16 * 0.45)
                    let a = sin(p * .pi) * 0.75
                    var line = Path()
                    line.move(to: tail); line.addLine(to: head)
                    context.stroke(line,
                                   with: .linearGradient(Gradient(colors: [.clear, .white.opacity(a)]), startPoint: tail, endPoint: head),
                                   style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                }
            }
        }
        .background(Oracle.skyGradient)
        .ignoresSafeArea()
    }
}

/// 固定种子的小随机数（星星位置每次一样）
private struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 11) / Double(1 << 53)
    }
}

// MARK: - 牌背

/// 牌背：优先展示「十二月令」心灵家园专属牌背（跟随当月自动换或手动 12 选 1）；
/// 若图片缺失则兜底使用原深蓝渐变 + 烫金八芒星绘制。
/// compact = 牌册里的小牌 / 缩略槽：使用小分辨率缓存，若带 label 则在底部压暗条显示清晰日期。
struct OracleCardBack: View {
    var date: Date = AppClock.today
    var corner: CGFloat = 14
    var label: String? = "365"
    var compact = false
    var overrideMonth: Int? = nil

    @ObservedObject private var userDefaults = UserDefaultsManager.shared

    var body: some View {
        let month = overrideMonth ?? userDefaults.cardBackChoice.resolvedMonth(for: date)
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        Group {
            if let img = CardBackStore.shared.image(forMonth: month, maxPixel: compact ? 200 : 0) {
                GeometryReader { geo in
                    let isLandscape = geo.size.width > geo.size.height
                    ZStack(alignment: .bottom) {
                        if !compact && isLandscape {
                            // 横版主牌容器：模糊放大铺满做底，居中完整展示竖版品牌牌背，不裁切 Logo 与口号
                            Image(uiImage: img)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .blur(radius: 18)
                                .scaleEffect(1.15)
                                .clipped()
                            Color.black.opacity(0.28)
                            Image(uiImage: img)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: geo.size.width, height: geo.size.height)
                        } else {
                            Image(uiImage: img)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                        }

                        if compact, let label, !label.isEmpty {
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0),
                                    .init(color: .black.opacity(0.62), location: 0.45),
                                    .init(color: .black.opacity(0.86), location: 1)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: 28)

                            Text(label)
                                .oracleFont(11, .semibold, serif: true)
                                .foregroundColor(Oracle.goldBright)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .padding(.bottom, 4)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
                .clipShape(shape)
                .overlay(shape.stroke(Oracle.gold.opacity(compact ? 0.55 : 0.85), lineWidth: compact ? 0.8 : 1.5))
            } else {
                fallbackCanvas
                    .clipShape(shape)
            }
        }
    }

    private var fallbackCanvas: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [Oracle.cardBackTop, Oracle.cardBackBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                let gold = Oracle.gold
                let rect = CGRect(origin: .zero, size: size)
                context.stroke(Path(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75), cornerRadius: corner),
                               with: .color(gold), lineWidth: 1.5)
                let inset = min(size.width, size.height) * 0.07
                context.stroke(Path(roundedRect: rect.insetBy(dx: inset, dy: inset), cornerRadius: corner * 0.6),
                               with: .color(gold.opacity(0.6)), lineWidth: 1)

                let labelZone: CGFloat = compact ? 19 : 0
                let room = size.height - labelZone
                let c = CGPoint(x: size.width / 2, y: compact ? inset * 0.5 + room / 2 : size.height / 2)
                let R = compact ? min(size.width * 0.20, max(1, (room - inset) / 2 / 1.6)) : min(size.width, size.height) * 0.24
                func circle(_ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)) }
                context.fill(circle(R * 1.25), with: .color(gold.opacity(0.16)))
                context.stroke(circle(R), with: .color(gold), lineWidth: 1)
                context.stroke(circle(R * 0.42), with: .color(gold.opacity(0.7)), lineWidth: 1)
                for i in 0..<8 {
                    let a = CGFloat.pi / 4 * CGFloat(i)
                    let long = i % 2 == 0
                    let outer = long ? R * 1.45 : R
                    var ray = Path()
                    ray.move(to: CGPoint(x: c.x + cos(a) * R * 0.42, y: c.y + sin(a) * R * 0.42))
                    ray.addLine(to: CGPoint(x: c.x + cos(a) * outer, y: c.y + sin(a) * outer))
                    context.stroke(ray, with: .color(gold.opacity(long ? 1 : 0.7)), lineWidth: 1)
                }
            }
            if let label {
                Text(label)
                    .oracleFont(11, serif: true)
                    .tracking(compact ? 0 : 4)
                    .foregroundColor(Oracle.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.bottom, compact ? 4 : 18)
            }
        }
    }
}

// MARK: - 牌面

/// 牌面：壁纸本身，套一圈烫金边
struct OracleCardFace: View {
    let image: UIImage?
    var corner: CGFloat = 14
    var borderWidth: CGFloat = 1.5

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        Oracle.panel
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    ProgressView().tint(Oracle.gold)
                }
            }
            .clipShape(shape)
        .overlay(shape.stroke(Oracle.goldBright, lineWidth: borderWidth))
    }
}

// MARK: - 翻牌

/// 翻牌：angle 0 = 牌背，180 = 牌面。绕竖轴转，过 90° 时换成牌面（牌面预先镜像，翻过来是正的）
struct OracleFlipCard<Back: View, Front: View>: View, Animatable {
    var angle: Double
    let back: Back
    let front: Front

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        ZStack {
            if angle <= 90 {
                back
            } else {
                front.rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            }
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.35)
    }
}

// MARK: - 按钮

/// 主按钮：烫金渐变底、深色字
struct OracleGoldButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .oracleFont(15, .semibold)
                .foregroundColor(Oracle.onGold)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Oracle.goldGradient)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 次按钮：金色细边、透明底
struct OracleOutlineButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .oracleFont(15, .semibold)
                .foregroundColor(Oracle.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Oracle.gold.opacity(0.6), lineWidth: 1.5))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 顶栏胶囊：图标 + 文字，宽度随内容，绝不裁字
struct OracleHeaderPill: View {
    let title: String
    let systemImage: String
    var gold = false
    let action: () -> Void

    var body: some View {
        let tint = gold ? Oracle.goldBright : Oracle.inkSoft
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .oracleFont(12, .semibold)
                Text(title)
                    .oracleFont(12)
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundColor(tint)
            .padding(.leading, 10)
            .padding(.trailing, 13)
            .frame(minHeight: 32)
            .background(Capsule().fill(Color.white.opacity(0.08)))
            .overlay(Capsule().stroke(gold ? Oracle.gold.opacity(0.7) : Color.white.opacity(0.14), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 页面底部的一句短提示（几秒后自动消失）
struct OracleToast: View {
    let text: String

    var body: some View {
        Text(text)
            .oracleFont(13)
            .foregroundColor(Oracle.ink)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Capsule().fill(Oracle.panel.opacity(0.95)))
            .overlay(Capsule().stroke(Oracle.gold.opacity(0.5), lineWidth: 1))
            .padding(.horizontal, 24)
    }
}
