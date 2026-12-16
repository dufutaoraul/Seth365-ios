//
//  FlipSound.swift
//  Seth365
//
//  翻牌声（资源 flip.wav，0.2 秒）。
//  只在两处响：每天首次自动翻牌、抽一张的翻牌；设置里「翻牌声」关掉就不响。
//  iOS 用 .ambient 音频会话：侧边静音键拨到静音时不响，也不打断用户正在放的音乐。
//

import Foundation
import AVFoundation

final class FlipSound {
    static let shared = FlipSound()

    private var player: AVAudioPlayer?

    private init() {}

    func play() {
        guard UserDefaultsManager.shared.flipSoundEnabled else { return }
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif
        if player == nil {
            guard let url = Bundle.main.url(forResource: "flip", withExtension: "wav") else {
                appLog(.warning, "找不到翻牌声 flip.wav", source: "FlipSound")
                return
            }
            player = try? AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
        }
        player?.currentTime = 0
        player?.play()
    }
}
