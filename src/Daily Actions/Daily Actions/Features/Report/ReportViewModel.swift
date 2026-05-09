import Foundation
import Observation

@MainActor
@Observable
final class ReportViewModel {
    enum Tab: String, CaseIterable, Identifiable {
        case weekly = "週間"
        case monthly = "月間"
        case overall = "全体"
        var id: String { rawValue }
    }

    var selectedTab: Tab = .weekly
    private(set) var weeklyReport: WeeklyReport?
    private(set) var overallReport: OverallReport?
    private(set) var monthlyData: MonthlyAchievementCalculator.MonthlyData?
    var monthAnchor: Date = Calendar.current.startOfDay(for: .now)
    private(set) var errorMessage: String?
    var isShowingPaywallForPastMonth = false

    private let reportService: ReportServiceProtocol
    private let entitlementService: EntitlementServiceProtocol
    private let shareService: ShareServiceProtocol
    private let calendar: Calendar = .current

    init(
        reportService: ReportServiceProtocol,
        entitlementService: EntitlementServiceProtocol,
        shareService: ShareServiceProtocol
    ) {
        self.reportService = reportService
        self.entitlementService = entitlementService
        self.shareService = shareService
        self.monthAnchor = calendar.dateInterval(of: .month, for: .now)?.start ?? .now
    }

    var isPremium: Bool { entitlementService.current.isPremium }

    var canMoveToPreviousMonth: Bool {
        // Premium は無制限。Free は当月のみ表示可能（前月は制限）
        isPremium
    }

    var canMoveToNextMonth: Bool {
        // 未来月には進めない
        let currentMonthStart = calendar.dateInterval(of: .month, for: .now)?.start ?? .now
        return monthAnchor < currentMonthStart
    }

    func load() {
        do {
            weeklyReport = try reportService.weeklyReport(today: .now)
            overallReport = try reportService.overallReport(
                today: .now,
                restrictedToRecentWeek: !isPremium
            )
            // 月間: 必ず当月から始める
            let currentMonthStart = calendar.dateInterval(of: .month, for: .now)?.start ?? .now
            if !isPremium {
                monthAnchor = currentMonthStart
            }
            monthlyData = try reportService.monthlyReport(monthAnchor: monthAnchor, today: .now)
            errorMessage = nil
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func reloadMonthly() {
        do {
            monthlyData = try reportService.monthlyReport(monthAnchor: monthAnchor, today: .now)
            errorMessage = nil
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func moveToPreviousMonth() {
        guard isPremium else {
            isShowingPaywallForPastMonth = true
            return
        }
        if let newAnchor = calendar.date(byAdding: .month, value: -1, to: monthAnchor) {
            monthAnchor = newAnchor
            reloadMonthly()
        }
    }

    func moveToNextMonth() {
        guard canMoveToNextMonth else { return }
        if let newAnchor = calendar.date(byAdding: .month, value: 1, to: monthAnchor) {
            monthAnchor = newAnchor
            reloadMonthly()
        }
    }

    /// View 側で生成した画像を Share Sheet に流す
    func presentShare(_ image: PlatformImage) {
        shareService.presentShareSheet(image: image)
    }

    func dismissError() {
        errorMessage = nil
    }
}

#if canImport(UIKit)
import UIKit
typealias PlatformImage = UIImage
#else
import AppKit
typealias PlatformImage = NSImage
#endif
