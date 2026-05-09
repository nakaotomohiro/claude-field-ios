import Foundation
import UIKit

@MainActor
protocol ShareServiceProtocol: AnyObject {
    func presentShareSheet(image: UIImage)
}
