import Foundation

/// 利用規約・プライバシーポリシーの公開 URL
///
/// 本URLは GitHub Pages で公開された Markdown を Jekyll が HTML 変換したもの。
/// `docs/legal/` 配下の同名ファイルが原本。
enum LegalLinks {
    static let privacyPolicy = URL(string: "https://nakaotomohiro.github.io/daily-actions-legal/privacy-policy")!
    static let termsOfService = URL(string: "https://nakaotomohiro.github.io/daily-actions-legal/terms-of-service")!
}
