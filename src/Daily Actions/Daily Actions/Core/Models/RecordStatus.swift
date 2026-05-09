import Foundation

enum RecordStatus: String, Codable, CaseIterable, Hashable {
    case done
    case skip
    case undone
}
