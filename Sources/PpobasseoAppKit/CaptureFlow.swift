import AppKit
import PpobasseoCore
import PpobasseoEngine

/// 단축키 → 오버레이 → 캡처 → OCR → 클립보드 → 패널의 오케스트레이션.
@MainActor
public final class CaptureFlow {
    private let overlay = SelectionOverlayController()
    private let recognizer = TextRecognizer()
    private let panel = ResultPanelController()

    /// 권한 없을 때 호출 — RootApp이 온보딩 창 열기로 연결.
    public var onNeedsPermission: (() -> Void)?

    public init() {}

    public func start() {
        guard ScreenCapturer.hasPermission else {
            onNeedsPermission?()
            return
        }
        panel.close()  // 새 캡처 시 기존 패널 교체(스펙 3장)
        overlay.begin { [weak self] selection in
            guard let self, let selection else { return }
            Task { await self.process(selection) }
        }
    }

    private func process(_ selection: SelectionOverlayController.Selection) async {
        do {
            let image = try await ScreenCapturer.capture(
                localRect: selection.localRect,
                displayID: selection.displayID,
                scale: selection.scale)
            let text = TextCleaner.clean(try await recognizer.recognize(image))
            if !text.isEmpty {
                ClipboardWriter.write(text)  // 패널 표시 전에 복사 — 패널 무시하고 바로 ⌘V 가능
            }
            let detected = text.isEmpty ? nil : LanguageDetector.dominantLanguage(of: text)
            panel.show(text: text, image: image, detectedLanguage: detected, near: selection.globalRect)
        } catch {
            // 캡처·OCR 실패 — 미검출과 같은 폴백 패널 경로는 image가 없어 불가하므로 알림으로.
            // CaptureError는 사용자 친화적 설명을 이미 갖고 있으므로 그대로 쓰고,
            // 그 외 에러는 로컬라이즈된 안내문 + 원인을 보조 텍스트로 덧붙인다.
            let alert = NSAlert()
            alert.messageText = L("캡처하지 못했어요")
            if let captureError = error as? CaptureError {
                alert.informativeText = captureError.description
            } else {
                alert.informativeText = L("화면을 캡처하지 못했어요. 권한을 확인하고 다시 시도해주세요.")
                    + " (\(error.localizedDescription))"
            }
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }
}
