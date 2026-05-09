import Foundation

/// 週間レポートの達成率計算
struct WeeklyProgressCalculator {
    struct HabitProgress: Identifiable, Equatable {
        let habitId: UUID
        let habitName: String
        let genreReference: HabitGenreReference
        let doneCount: Int
        let targetCount: Int

        var id: UUID { habitId }
        var ratio: Double {
            guard targetCount > 0 else { return 0 }
            return min(Double(doneCount) / Double(targetCount), 1.0)
        }
        var remaining: Int { max(targetCount - doneCount, 0) }
        /// 達成判定: 目標が 1 以上で、かつ doneCount が目標以上
        var isAchieved: Bool { targetCount > 0 && doneCount >= targetCount }
        /// 表示用の3状態
        var state: ProgressState {
            if doneCount == 0 { return .notStarted }
            if isAchieved { return .achieved }
            return .inProgress
        }
    }

    enum ProgressState: Equatable {
        case notStarted
        case inProgress
        case achieved
    }

    /// 単一習慣の週進捗を計算する。
    ///
    /// - Parameters:
    ///   - habit: 集計対象の習慣
    ///   - records: レコード集合（複数習慣のレコードが混在していても、内部で `habit.id` でフィルタする）
    ///   - weekRange: 集計期間 `[start, end)`。end は通常 `min(週末翌日, 本日翌日)` で呼び出し側が絞る
    func compute(
        habit: Habit,
        genreReference: HabitGenreReference,
        records: [DailyRecord],
        weekRange: Range<Date>,
        calendar: Calendar
    ) -> HabitProgress {
        let count = records.reduce(into: 0) { acc, record in
            // 当該習慣のレコードのみカウント（呼び出し側が複数習慣のレコードを混ぜていても安全）
            guard record.habit?.id == habit.id else { return }
            let day = calendar.startOfDay(for: record.date)
            if weekRange.contains(day) && record.status == .done {
                acc += 1
            }
        }
        return HabitProgress(
            habitId: habit.id,
            habitName: habit.name,
            genreReference: genreReference,
            doneCount: count,
            targetCount: habit.weeklyTargetCount
        )
    }

    /// 週全体の平均達成率（0..1）
    func overallRatio(_ progresses: [HabitProgress]) -> Double {
        guard !progresses.isEmpty else { return 0 }
        let sum = progresses.reduce(0.0) { $0 + $1.ratio }
        return sum / Double(progresses.count)
    }
}
