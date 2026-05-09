import XCTest
@testable import Daily_Actions

final class FeedbackLevelDeterminerTests: XCTestCase {
    func test_determine_isNotNewlyDone_returnsNone() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: false,
            yesterdayStatus: .done,
            weekDoneCountBeforeToggle: 2,
            weekDoneCountAfterThisToggle: 3,
            weeklyTargetCount: 5,
            streakIncludingToday: 3
        ))
        XCTAssertEqual(level, .none, "巻き戻し時は演出なし")
    }

    func test_determine_weeklyTargetReachedJustNow_returnsWeeklyAchieved() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: true,
            yesterdayStatus: .done,
            weekDoneCountBeforeToggle: 4,
            weekDoneCountAfterThisToggle: 5,
            weeklyTargetCount: 5,
            streakIncludingToday: 6
        ))
        XCTAssertEqual(level, .weeklyAchieved, "週目標達成は最優先")
    }

    func test_determine_alreadyAchievedThenToggleAgain_doesNotReFire() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: true,
            yesterdayStatus: .done,
            weekDoneCountBeforeToggle: 5,   // すでに達成済
            weekDoneCountAfterThisToggle: 6,
            weeklyTargetCount: 5,
            streakIncludingToday: 7
        ))
        XCTAssertEqual(level, .streak5OrMore, "週目標達成済みで再達成しても weeklyAchieved は再発火しない")
    }

    func test_determine_streak5OrMore_returnsStreak5() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: true,
            yesterdayStatus: .done,
            weekDoneCountBeforeToggle: 2,
            weekDoneCountAfterThisToggle: 3,
            weeklyTargetCount: 5,
            streakIncludingToday: 5
        ))
        XCTAssertEqual(level, .streak5OrMore)
    }

    func test_determine_streak2_returnsStreak2() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: true,
            yesterdayStatus: .done,
            weekDoneCountBeforeToggle: 1,
            weekDoneCountAfterThisToggle: 2,
            weeklyTargetCount: 5,
            streakIncludingToday: 2
        ))
        XCTAssertEqual(level, .streak2)
    }

    func test_determine_yesterdayWasNotDone_returnsBase() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: true,
            yesterdayStatus: nil,
            weekDoneCountBeforeToggle: 0,
            weekDoneCountAfterThisToggle: 1,
            weeklyTargetCount: 5,
            streakIncludingToday: 1
        ))
        XCTAssertEqual(level, .base)
    }

    func test_determine_yesterdayWasSkip_streakOne_returnsBase() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: true,
            yesterdayStatus: .skip,
            weekDoneCountBeforeToggle: 0,
            weekDoneCountAfterThisToggle: 1,
            weeklyTargetCount: 5,
            streakIncludingToday: 1
        ))
        XCTAssertEqual(level, .base, "前日 Skip は streak2 の条件を満たさない")
    }

    func test_determine_priorityWeeklyOverStreak5() {
        let sut = FeedbackLevelDeterminer()
        let level = sut.determine(.init(
            isNewlyDone: true,
            yesterdayStatus: .done,
            weekDoneCountBeforeToggle: 4,
            weekDoneCountAfterThisToggle: 5,
            weeklyTargetCount: 5,
            streakIncludingToday: 7
        ))
        XCTAssertEqual(level, .weeklyAchieved, "weeklyAchieved は streak5 より優先")
    }
}
