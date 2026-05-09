import Foundation

@MainActor
protocol FeedbackServiceProtocol: AnyObject {
    func play(level: FeedbackLevel)
}
