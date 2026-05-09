import Foundation
import Observation

@MainActor
@Observable
final class TodayViewModel {
    private(set) var habitsByDate: [Date: [HabitWithTodayStatus]] = [:]
    private(set) var errorMessage: String?
    var editingHabitId: UUID?
    var isShowingHabitForm = false
    var isShowingPaywall = false
    var paywallPromptReason: PaywallPromptReason?
    var selectedDate: Date

    /// ページングの対象日付（過去 90 日 + 今日 = 91 日）。
    /// 古いほうが index 0、現在 (今日) が末尾になるよう昇順で並べる。
    private(set) var availableDates: [Date]

    private let habitService: HabitServiceProtocol
    private let recordService: RecordServiceProtocol
    private let feedbackService: FeedbackServiceProtocol
    private let entitlementService: EntitlementServiceProtocol
    private let paywallPromptManager: PaywallPromptManagerProtocol
    private let calendar: Calendar = .current

    init(
        habitService: HabitServiceProtocol,
        recordService: RecordServiceProtocol,
        feedbackService: FeedbackServiceProtocol,
        entitlementService: EntitlementServiceProtocol,
        paywallPromptManager: PaywallPromptManagerProtocol
    ) {
        self.habitService = habitService
        self.recordService = recordService
        self.feedbackService = feedbackService
        self.entitlementService = entitlementService
        self.paywallPromptManager = paywallPromptManager

        let today = Calendar.current.startOfDay(for: .now)
        self.selectedDate = today
        self.availableDates = TodayViewModel.makeAvailableDates(today: today, calendar: .current)
    }

    private static func makeAvailableDates(today: Date, calendar: Calendar) -> [Date] {
        let pastDays = 90
        var dates: [Date] = []
        for offset in stride(from: -pastDays, through: 0, by: 1) {
            if let date = calendar.date(byAdding: .day, value: offset, to: today) {
                dates.append(calendar.startOfDay(for: date))
            }
        }
        return dates
    }

    /// 現在表示中の日付の habit 一覧
    var habitsForSelectedDate: [HabitWithTodayStatus] {
        habitsByDate[normalize(selectedDate)] ?? []
    }

    var freeLimitRemaining: Int? {
        guard !entitlementService.current.isPremium else { return nil }
        return max(0, HabitLimits.freePlanMaximum - habitsForSelectedDate.count)
    }

    var isViewingToday: Bool {
        calendar.isDateInToday(selectedDate)
    }

    var canMoveToNextDay: Bool {
        let today = calendar.startOfDay(for: .now)
        return selectedDate < today
    }

    var dateLabel: String {
        let today = calendar.startOfDay(for: .now)
        let diff = calendar.dateComponents([.day], from: selectedDate, to: today).day ?? 0
        if diff == 0 { return "今日" }
        if diff == 1 { return "昨日" }
        if diff == -1 { return "明日" }
        if diff > 0 { return "\(diff)日前" }
        return "\(-diff)日後"
    }

    /// 全ての日付のキャッシュを再ロード（習慣の追加/削除/編集後など全体的な変更時）
    func loadAll() {
        do {
            for date in availableDates {
                habitsByDate[normalize(date)] = try habitService.fetchTodayList(today: date)
            }
            errorMessage = nil
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    /// 単一日付のキャッシュを更新（onAppear などで遅延ロード）
    func loadDate(_ date: Date) {
        do {
            habitsByDate[normalize(date)] = try habitService.fetchTodayList(today: date)
            errorMessage = nil
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func moveToPreviousDay() {
        guard let newDate = calendar.date(byAdding: .day, value: -1, to: selectedDate) else { return }
        let normalized = normalize(newDate)
        if availableDates.contains(normalized) {
            selectedDate = normalized
            loadDate(normalized)
        }
    }

    func moveToNextDay() {
        guard canMoveToNextDay else { return }
        guard let newDate = calendar.date(byAdding: .day, value: 1, to: selectedDate) else { return }
        let normalized = normalize(newDate)
        if availableDates.contains(normalized) {
            selectedDate = normalized
            loadDate(normalized)
        }
    }

    func resetToToday() {
        selectedDate = calendar.startOfDay(for: .now)
        loadDate(selectedDate)
    }

    func toggleDone(habitId: UUID) {
        do {
            let result = try recordService.toggleDone(habitId: habitId, date: selectedDate)
            feedbackService.play(level: result.feedbackLevel)
            if result.newStatus == .done {
                paywallPromptManager.notifyDoneRecorded()
                if result.weeklyTargetReachedJustNow {
                    paywallPromptManager.notifyWeeklyAchieved()
                }
                paywallPromptReason = paywallPromptManager.consumePromptTriggerIfNeeded()
            }
            // toggle は同じ週内の他の日付の進捗にも影響しうる（streak など）ため、近接3日を refresh
            refreshNearbyDates(of: selectedDate)
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func markSkip(habitId: UUID) {
        do {
            try recordService.markSkip(habitId: habitId, date: selectedDate)
            refreshNearbyDates(of: selectedDate)
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func markUndone(habitId: UUID) {
        do {
            try recordService.markUndone(habitId: habitId, date: selectedDate)
            refreshNearbyDates(of: selectedDate)
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func requestNewHabit() {
        if !entitlementService.current.isPremium && habitsForSelectedDate.count >= HabitLimits.freePlanMaximum {
            isShowingPaywall = true
            return
        }
        editingHabitId = nil
        isShowingHabitForm = true
    }

    func requestEditHabit(id: UUID) {
        editingHabitId = id
        isShowingHabitForm = true
    }

    func archive(habitId: UUID) {
        do {
            try habitService.archive(id: habitId)
            loadAll()
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func delete(habitId: UUID) {
        do {
            try habitService.delete(id: habitId)
            loadAll()
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func reorder(orderedIds: [UUID]) {
        do {
            try habitService.reorder(orderedIds: orderedIds)
            loadAll()
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }

    func dismissPaywallPrompt() {
        paywallPromptReason = nil
    }

    // MARK: - Private

    private func normalize(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    /// 同日 + 前後 1 日のキャッシュを更新（streak 計算が前後に波及するため）
    private func refreshNearbyDates(of date: Date) {
        let normalized = normalize(date)
        let neighbors: [Date] = [
            calendar.date(byAdding: .day, value: -1, to: normalized),
            normalized,
            calendar.date(byAdding: .day, value: 1, to: normalized)
        ].compactMap { $0 }
        do {
            for d in neighbors {
                let key = normalize(d)
                if availableDates.contains(key) {
                    habitsByDate[key] = try habitService.fetchTodayList(today: key)
                }
            }
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }
}
