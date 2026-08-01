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

    /// 캡처 시작 시점의 활성 앱 — 선택이 끝나면 복원해 곧바로 ⌘V가 되게 한다.
    /// (오버레이가 Esc 수신을 위해 뽑아써를 활성화하므로, 복원이 없으면 캡처 후
    /// 포커스가 붕 떠서 붙여넣기가 비프음만 낸다 — 실사용 E2E에서 확인된 결함)
    private var previousApp: NSRunningApplication?

    public init() {}

    public func start() {
        guard ScreenCapturer.hasPermission else {
            onNeedsPermission?()
            return
        }
        previousApp = NSWorkspace.shared.frontmostApplication
        panel.close()  // 새 캡처 시 기존 패널 교체(스펙 3장)
        overlay.begin { [weak self] selection in
            guard let self else { return }
            // 취소든 성공이든 즉시 이전 앱으로 포커스 복귀 — OCR과 병렬로 진행되고,
            // 결과 패널은 논액티베이팅이라 복원된 포커스를 다시 뺏지 않는다.
            self.restorePreviousApp()
            guard let selection else { return }
            Task { await self.process(selection) }
        }
    }

    private func restorePreviousApp() {
        guard let app = previousApp,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            previousApp = nil
            return
        }
        // macOS 14+ 협조적 활성화: 다른 앱을 activate()로 당겨올 수 없고,
        // 현재 활성 앱(오버레이 때문에 활성화된 뽑아써)이 명시적으로 양보해야 한다.
        NSApp.yieldActivation(to: app)
        app.activate()
        previousApp = nil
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
