import Foundation

/// Done 時に再生する演出レベル
enum FeedbackLevel: String, CaseIterable {
    case none
    case base
    case streak2
    case streak5OrMore
    case weeklyAchieved
}

/// `FeedbackLevel` を決定する純粋関数
struct FeedbackLevelDeterminer {
    struct Input {
        /// この操作で「未達成 → Done」へ変化したか（巻き戻しは false）
        let isNewlyDone: Bool
        /// 前日のステータス（レコードなしは nil）
        let yesterdayStatus: RecordStatus?
        /// この操作実行前の当週 Done 件数（toggle 前のスナップショット）
        let weekDoneCountBeforeToggle: Int
        /// この操作後の当週 Done 件数
        let weekDoneCountAfterThisToggle: Int
        /// 当該習慣の週目標回数
        let weeklyTargetCount: Int
        /// 当日含む連続日数（この操作の結果）
        let streakIncludingToday: Int
    }

    func determine(_ input: Input) -> FeedbackLevel {
        guard input.isNewlyDone else { return .none }

        // 「今回の操作で初めて週目標に到達した」ときのみ weeklyAchieved を発火
        if input.weekDoneCountBeforeToggle < input.weeklyTargetCount
            && input.weekDoneCountAfterThisToggle >= input.weeklyTargetCount {
            return .weeklyAchieved
        }
        if input.streakIncludingToday >= 5 {
            return .streak5OrMore
        }
        if input.yesterdayStatus == .done && input.streakIncludingToday >= 2 {
            return .streak2
        }
        return .base
    }
}
