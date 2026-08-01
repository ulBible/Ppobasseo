import Foundation

/// 참고 번역 표시 판정 — 순수 함수. 언어 감지(NLLanguageRecognizer)는 Engine 소관.
public enum TranslationPolicy {
    /// detected: 감지된 BCP-47 코드(예: "en", "zh-Hans"), nil/빈 문자열 = 감지 실패.
    /// myLanguage: 사용자의 "내 언어"(설정값). 기본 언어 부분만 비교한다.
    public static func shouldShowTranslation(detected: String?, myLanguage: String, enabled: Bool) -> Bool {
        guard enabled, let detected, !detected.isEmpty else { return false }
        return baseCode(detected) != baseCode(myLanguage)
    }

    static func baseCode(_ code: String) -> String {
        (code.split(separator: "-").first.map(String.init) ?? code).lowercased()
    }
}
