import XCTest
@testable import PpobasseoCore

final class TranslationPolicyTests: XCTestCase {
    func test타언어면표시() {
        XCTAssertTrue(TranslationPolicy.shouldShowTranslation(detected: "en", myLanguage: "ko", enabled: true))
    }
    func test같은언어면숨김() {
        XCTAssertFalse(TranslationPolicy.shouldShowTranslation(detected: "ko", myLanguage: "ko", enabled: true))
    }
    func test지역변형은기본언어로비교() {
        // en-US vs en → 같은 언어
        XCTAssertFalse(TranslationPolicy.shouldShowTranslation(detected: "en-US", myLanguage: "en", enabled: true))
        XCTAssertTrue(TranslationPolicy.shouldShowTranslation(detected: "zh-Hans", myLanguage: "ko", enabled: true))
    }
    func test감지실패면숨김() {
        XCTAssertFalse(TranslationPolicy.shouldShowTranslation(detected: nil, myLanguage: "ko", enabled: true))
        XCTAssertFalse(TranslationPolicy.shouldShowTranslation(detected: "", myLanguage: "ko", enabled: true))
    }
    func test설정꺼져있으면숨김() {
        XCTAssertFalse(TranslationPolicy.shouldShowTranslation(detected: "en", myLanguage: "ko", enabled: false))
    }
    func test기본내언어는비어있지않음() {
        XCTAssertFalse(AppSettings.defaultMyLanguage.isEmpty)
    }
}
