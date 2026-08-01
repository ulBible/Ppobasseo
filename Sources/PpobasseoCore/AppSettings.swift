import Foundation

/// UserDefaults 키의 단일 정의처 — AppKit의 @AppStorage와 온보딩·설정이 공유.
public enum AppSettings {
    /// 참고 번역 표시 여부 (기본 true — @AppStorage 선언부에서 기본값 지정)
    public static let translationEnabledKey = "translationEnabled"
    /// 번역 도착 언어 (BCP-47 기본 언어 코드, 예: "ko")
    public static let myLanguageKey = "myLanguage"
    public static let onboardingDoneKey = "onboardingDone"

    /// 기본 내 언어 = macOS 선호 언어 첫 번째의 기본 언어 코드. 실패 시 "ko".
    public static var defaultMyLanguage: String {
        guard let first = Locale.preferredLanguages.first else { return "ko" }
        return Locale(identifier: first).language.languageCode?.identifier ?? "ko"
    }
}
