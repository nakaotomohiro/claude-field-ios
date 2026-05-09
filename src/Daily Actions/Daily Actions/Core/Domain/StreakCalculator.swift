import Foundation

/// 連続日数（streak）の算出
///
/// ルール:
/// - `Done` の日: streak を加算し、過去側へカーソルを進める
/// - `Skip` の日: streak は加算しないが、連続は中断しない（カーソルは進める）
/// - レコードなし（Undone）が出た時点で連続終了
struct StreakCalculator {
    /// `today` を含めた連続日数を返す
    /// - Parameters:
    ///   - records: 対象習慣の `DailyRecord` 一覧（順序不問）
    ///   - today: 起点となる日（呼び出し側で正規化済みでなくてよい）
    ///   - calendar: 日付計算用カレンダー
    func currentStreak(records: [DailyRecord], today: Date, calendar: Calendar = .current) -> Int {
        let map = Dictionary(
            grouping: records.map { (calendar.startOfDay(for: $0.date), $0.status) },
            by: { $0.0 }
        ).compactMapValues { $0.first?.1 }

        var streak = 0
        var cursor = calendar.startOfDay(for: today)

        while let status = map[cursor] {
            switch status {
            case .done:
                streak += 1
            case .skip:
                break
            case .undone:
                return streak
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else {
                return streak
            }
            cursor = previous
        }
        return streak
    }
}
