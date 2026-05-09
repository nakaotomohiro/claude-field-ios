import Foundation

enum AppError: LocalizedError, Equatable {
    case validation(field: String, message: String)
    case freeLimitExceeded(limit: Int)
    case habitNotFound(id: UUID)
    case storage(message: String)
    case purchase(message: String)
    case purchaseCancelled
    case adLoadFailed
    case unknown(message: String)

    var errorDescription: String? {
        switch self {
        case .validation(_, let message): message
        case .freeLimitExceeded(let limit): "無料版では \(limit) 個までしか登録できません"
        case .habitNotFound: "対象の習慣が見つかりません"
        case .storage(let message): "データの保存に失敗しました: \(message)"
        case .purchase(let message): "購入処理に失敗しました: \(message)"
        case .purchaseCancelled: "購入がキャンセルされました"
        case .adLoadFailed: "広告の読み込みに失敗しました"
        case .unknown(let message): "予期しないエラーが発生しました: \(message)"
        }
    }
}

extension AppError {
    static func wrap(_ error: Error) -> AppError {
        if let appError = error as? AppError { return appError }
        return .unknown(message: error.localizedDescription)
    }
}
