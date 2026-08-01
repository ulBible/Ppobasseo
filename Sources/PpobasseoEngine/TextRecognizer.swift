import Vision
import CoreGraphics
import Foundation

/// screenshot-intelligence VisionRunner.swift 승계.
/// 실측 CER(한국어 2.1%·영어 0.9%)은 ko/en **고정 모드** 기준 측정값이다.
/// 2026-07-31 다국어 지원 결정으로 automaticallyDetectLanguage = true(자동 감지)로 확장했다.
/// 픽스처 검증: 한국어·영어 출력은 고정 모드와 바이트 동일, zh/ja/de/fr 픽스처(움라우트·악상 포함)
/// 정상 인식 — 이 주석이 과거의 "변경 금지" 문구를 대체한다.
public struct TextRecognizer: Sendable {
    public init() {}

    /// Vision 자동 감지 모드가 인식할 수 있는 전체 언어 목록 — 설정 화면 표기용.
    /// 하드코딩하지 않고 런타임에 조회하므로 OS가 언어를 늘리면 자동 반영된다.
    public static var supportedRecognitionLanguages: [Locale.Language] {
        RecognizeDocumentsRequest().supportedRecognitionLanguages
    }

    /// 읽기 순서 전문을 돌려준다. 표 구조는 사용하지 않는다(025 비스코프).
    public func recognize(_ image: CGImage) async throws -> String {
        var request = RecognizeDocumentsRequest()
        // NOTE(벤치 Task 3 SDK adaptation 승계): 언어 지정은 textRecognitionOptions 하위.
        // ko/en은 힌트 목록의 최우선 순위로 유지 — 자동 감지 모드에서도 인식 품질에 영향.
        request.textRecognitionOptions.recognitionLanguages = [
            Locale.Language(identifier: "ko"),
            Locale.Language(identifier: "en"),
        ]
        request.textRecognitionOptions.automaticallyDetectLanguage = true

        let observations = try await request.perform(on: image)
        var text = ""
        for observation in observations {
            // transcript는 시각적 줄을 문단으로 병합한다(실측: 3줄 → 1줄).
            // 화면의 줄바꿈을 그대로 보존하기 위해 줄 단위(lines)로 조립한다 —
            // 인식 토큰은 동일하므로 실측 CER의 근거(위 인식 옵션)와 무관한 출력 형식 차이.
            text += observation.document.text.lines
                .map { $0.transcript }
                .joined(separator: "\n") + "\n"
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
