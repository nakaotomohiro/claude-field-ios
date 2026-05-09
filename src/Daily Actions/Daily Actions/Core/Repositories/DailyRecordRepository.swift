import Foundation
import SwiftData

@MainActor
final class DailyRecordRepository: DailyRecordRepositoryProtocol {
    private let modelContext: ModelContext
    private let calendar: Calendar

    init(modelContext: ModelContext, calendar: Calendar = .current) {
        self.modelContext = modelContext
        self.calendar = calendar
    }

    func find(habitId: UUID, date: Date) throws -> DailyRecord? {
        let normalized = calendar.startOfDay(for: date)
        let descriptor = FetchDescriptor<DailyRecord>(
            predicate: #Predicate { record in
                record.date == normalized && record.habit?.id == habitId
            }
        )
        do {
            return try modelContext.fetch(descriptor).first
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }

    func findInRange(habitId: UUID?, start: Date, end: Date) throws -> [DailyRecord] {
        let startNormalized = calendar.startOfDay(for: start)
        let endNormalized = calendar.startOfDay(for: end)

        let descriptor: FetchDescriptor<DailyRecord>
        if let habitId {
            descriptor = FetchDescriptor<DailyRecord>(
                predicate: #Predicate { record in
                    record.habit?.id == habitId
                        && record.date >= startNormalized
                        && record.date < endNormalized
                },
                sortBy: [SortDescriptor(\.date)]
            )
        } else {
            descriptor = FetchDescriptor<DailyRecord>(
                predicate: #Predicate { record in
                    record.date >= startNormalized && record.date < endNormalized
                },
                sortBy: [SortDescriptor(\.date)]
            )
        }
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }

    func upsert(habit: Habit, date: Date, status: RecordStatus) throws -> DailyRecord {
        let normalized = calendar.startOfDay(for: date)
        if let existing = try find(habitId: habit.id, date: normalized) {
            existing.status = status
            existing.recordedAt = .now
            try save()
            return existing
        } else {
            let record = DailyRecord(date: normalized, status: status, habit: habit)
            modelContext.insert(record)
            try save()
            return record
        }
    }

    func deleteRecord(habitId: UUID, date: Date) throws {
        guard let record = try find(habitId: habitId, date: date) else { return }
        modelContext.delete(record)
        try save()
    }

    private func save() throws {
        do {
            try modelContext.save()
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }
}
