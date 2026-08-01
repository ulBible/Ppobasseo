import Translation
import Foundation

/// Apple Translation 가용성 — screenshot-intelligence EngineAT.swift의
/// LanguageAvailability 사전 체크와 안내 문구 승계.
public enum TranslationSupport {
    public enum Availability: Sendable {
        case installed      // 즉시 번역 가능
        case needsDownload  // 지원되지만 언어팩 미설치
        case unsupported    // 언어쌍 미지원 — 번역 섹션 숨김
    }

    public static func availability(from source: String, to target: String) async -> Availability {
        let from = Locale.Language(identifier: source)
        let to = Locale.Language(identifier: target)
        switch await LanguageAvailability().status(from: from, to: to) {
        case .installed: return .installed
        case .supported: return .needsDownload
        default: return .unsupported
        }
    }

    public static var installGuidance: String {
        String(localized: "언어팩이 설치되지 않았어요 — 시스템 설정 > 일반 > 언어 및 지역 > 번역 언어에서 다운로드하세요", bundle: .module)
    }
}
