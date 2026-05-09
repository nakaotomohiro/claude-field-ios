import Foundation
import AVFoundation
import AudioToolbox
import UIKit

@MainActor
final class FeedbackService: FeedbackServiceProtocol {
    private let settingsRepository: UserSettingsRepositoryProtocol
    private var players: [FeedbackLevel: AVAudioPlayer] = [:]

    init(settingsRepository: UserSettingsRepositoryProtocol) {
        self.settingsRepository = settingsRepository
        configureAudioSession()
        preloadSounds()
    }

    func play(level: FeedbackLevel) {
        guard level != .none else { return }
        let settings = settingsRepository.load()

        if settings.isHapticEnabled {
            playHaptic(for: level)
        }
        if settings.isSoundEnabled {
            playSound(for: level)
        }
    }

    // MARK: - Haptics

    private func playHaptic(for level: FeedbackLevel) {
        switch level {
        case .none: return
        case .base:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .streak2:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .streak5OrMore:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .weeklyAchieved:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    // MARK: - Sound

    private func playSound(for level: FeedbackLevel) {
        if let player = players[level] {
            player.currentTime = 0
            player.play()
            return
        }
        // 音源未配置時はシステムサウンドにフォールバック
        AudioServicesPlaySystemSound(systemSoundID(for: level))
    }

    /// 音源 (.caf/.wav/.m4a) が `Resources/Sounds/` 等に同梱されていない場合の代替音
    private func systemSoundID(for level: FeedbackLevel) -> SystemSoundID {
        switch level {
        case .none:           return 0
        case .base:           return 1057   // Tink (短く優しい)
        case .streak2:        return 1117   // SMSReceived_4 (軽快なベル)
        case .streak5OrMore:  return 1322   // vc-ringing (盛り上がり)
        case .weeklyAchieved: return 1336   // Hello (祝祭的)
        }
    }

    private func configureAudioSession() {
        // ambient + mixWithOthers: マナーモード時は再生されない（要件通り）
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true, options: [])
    }

    private func preloadSounds() {
        let map: [(FeedbackLevel, String)] = [
            (.base, "done_base"),
            (.streak2, "done_streak2"),
            (.streak5OrMore, "done_streak5"),
            (.weeklyAchieved, "done_weekly")
        ]
        for (level, name) in map {
            if let url = Bundle.main.url(forResource: name, withExtension: "caf")
                ?? Bundle.main.url(forResource: name, withExtension: "wav")
                ?? Bundle.main.url(forResource: name, withExtension: "m4a") {
                if let player = try? AVAudioPlayer(contentsOf: url) {
                    player.prepareToPlay()
                    players[level] = player
                }
            }
        }
        // 音源未配置時はサイレント。クラッシュしない。
    }
}
