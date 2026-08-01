import Foundation
import NaturalLanguage

/// 스크립트 버킷 + 라틴만 NLLanguageRecognizer 제약 분류; 혼합·짧은 텍스트는 nil 유지.
public enum LanguageDetector {
    public static func dominantLanguage(of text: String) -> String? {
        var hangul = 0, han = 0, kana = 0, latin = 0
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0xAC00...0xD7A3, 0x1100...0x11FF, 0x3130...0x318F: hangul += 1
            case 0x4E00...0x9FFF, 0x3400...0x4DBF: han += 1
            case 0x3040...0x309F, 0x30A0...0x30FF: kana += 1
            case 0x41...0x5A, 0x61...0x7A, 0xC0...0x17F: latin += 1  // 기본 라틴 + 악상·움라우트
            default: break
            }
        }
        let total = hangul + han + kana + latin
        // 최소 신호량: 라틴은 10자(마크다운·기호 노이즈 방지), CJK는 1자부터 —
        // 한자는 한두 글자 단어("愛", "自由")를 사전처럼 찾는 용도가 자연스럽다.
        let cjk = hangul + han + kana
        guard total >= 10 || cjk >= 1 else { return nil }
        if hangul * 10 >= total * 6 { return "ko" }
        if (han + kana) * 10 >= total * 6 {
            // 가나가 CJK의 20% 이상이면 일본어, 아니면 중국어
            return kana * 10 >= (han + kana) * 2 ? "ja" : "zh"
        }
        if latin * 10 >= total * 6 { return latinLanguage(of: text) }
        return nil
    }

    /// 라틴 스크립트 하위 분류 — 제약된 NLLanguageRecognizer(순수 라틴 텍스트에서는 신뢰 가능).
    private static func latinLanguage(of text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.english, .german, .french, .spanish, .italian, .portuguese]
        recognizer.processString(text)
        guard let language = recognizer.dominantLanguage,
              (recognizer.languageHypotheses(withMaximum: 1)[language] ?? 0) >= 0.5 else { return "en" }
        return language.rawValue
    }
}
