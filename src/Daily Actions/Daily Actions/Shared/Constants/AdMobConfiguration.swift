import Foundation

/// AdMob のアプリ ID / 広告ユニット ID を一元管理する。
///
/// - Debug ビルドでは Google 公式の **テスト ID** を使用（self-click による Google アカウント停止リスク回避）
/// - Release ビルドで本番 ID を使用
///
/// `Info.plist` の `GADApplicationIdentifier` も同じ ID にする必要があるが、
/// plist は単一の値しか持てないため、現状は **Info.plist にはテスト ID を入れて、TestFlight 提出前に本番 ID へ手動切替** する運用とする。
enum AdMobConfiguration {
    /// AdMob アプリ ID（Info.plist の GADApplicationIdentifier と一致させる）
    static let applicationID: String = {
        #if DEBUG
        return "ca-app-pub-3940256099942544~1458002511"   // Google 公式テスト用 iOS アプリ ID
        #else
        return "ca-app-pub-5502930984801184~6665204631"   // 本番
        #endif
    }()

    /// バナー広告ユニット ID
    static let bannerUnitID: String = {
        #if DEBUG
        return "ca-app-pub-3940256099942544/2934735716"   // Google 公式テスト用バナー
        #else
        return "ca-app-pub-5502930984801184/5677152486"   // 本番
        #endif
    }()
}
