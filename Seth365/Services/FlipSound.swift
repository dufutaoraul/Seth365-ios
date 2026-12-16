//
//  FlipSound.swift
//  Seth365
//
//  翻牌声（和安卓 utils/FlipSound.kt 同一套）：
//  - 只在两处响：每天首次自动翻牌、抽一张的翻牌；设置页点选项时试听一次。
//  - 可选：纸牌（默认）/ 钟声 / 颂钵 / 竖琴 / 关闭，存在 UserDefaults 的 flipSoundChoice（字符串）。
//  - 音效文件：Resources/flip_card.wav、flip_bell.wav、flip_bowl.wav、flip_harp.wav（与安卓 res/raw 同一批文件）。
//    纸牌声来自 Kenney「Casino Audio」（CC0，可商用、不用署名）；其余三个是 ffmpeg 合成的。
//  - iOS 用 .ambient 音频会话：侧边静音键拨到静音时不响，也不打断用户正在放的音乐。
//

import Foundation
import AVFoundation

/// 翻牌声选项（顺序固定，设置页按这个顺序列出）
enum FlipSoundChoice: String, CaseIterable, Identifiable {
    case card, bell, bowl, harp, off

    var id: String { rawValue }

    /// 资源文件名（不含扩展名）；关闭为 nil
    var resourceName: String? {
        self == .off ? nil : "flip_\(rawValue)"
    }

    var localizedName: String {
        "flip_sound.\(rawValue)".localized
    }
}

final class FlipSound {
    static let shared = FlipSound()

    private var players: [FlipSoundChoice: AVAudioPlayer] = [:]

    private init() {}

    /// 响用户选的那个（选了关闭就不响）
    func play() {
        play(UserDefaultsManager.shared.flipSoundChoice)
    }

    /// 响指定的那个（设置页试听用）
    func play(_ choice: FlipSoundChoice) {
        guard let name = choice.resourceName else { return }
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif
        if players[choice] == nil {
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else {
                appLog(.warning, "找不到翻牌声 \(name).wav", source: "FlipSound")
                return
            }
            players[choice] = try? AVAudioPlayer(contentsOf: url)
            players[choice]?.prepareToPlay()
        }
        // 试听时先停掉别的，免得两个声音叠在一起
        for (other, p) in players where other != choice { p.stop() }
        guard let player = players[choice] else { return }
        player.currentTime = 0
        player.play()
    }
}
