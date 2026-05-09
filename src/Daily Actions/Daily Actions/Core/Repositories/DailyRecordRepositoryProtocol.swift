import Foundation

protocol DailyRecordRepositoryProtocol: Sendable {
    @MainActor func find(habitId: UUID, date: Date) throws -> DailyRecord?
    @MainActor func findInRange(habitId: UUID?, start: Date, end: Date) throws -> [DailyRecord]
    @MainActor func upsert(habit: Habit, date: Date, status: RecordStatus) throws -> DailyRecord
    @MainActor func deleteRecord(habitId: UUID, date: Date) throws
}
