import AppKit
import PpobasseoAppKit
import Sparkle

// LSUIElement 앱은 Sparkle 모달이 다른 창 뒤에 떠 "먹통"처럼 보인다(받아써 실측) —
// 알림 직전 앱을 활성화.
final class UpdaterUIDelegate: NSObject, SPUStandardUserDriverDelegate {
    func standardUserDriverWillShowModalAlert() {
        // Sparkle은 UI 델리게이트를 메인 스레드에서 호출한다 — 격리 명시로 Swift 6 경고 제거
        MainActor.assumeIsolated {
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
let updaterUIDelegate = UpdaterUIDelegate()
let updaterController = SPUStandardUpdaterController(
    startingUpdater: true, updaterDelegate: nil, userDriverDelegate: updaterUIDelegate)
ppobasseoCheckForUpdates = { updaterController.updater.checkForUpdates() }

PpobasseoRootApp.main()
