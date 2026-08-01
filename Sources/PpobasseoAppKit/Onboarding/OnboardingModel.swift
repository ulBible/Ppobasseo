import AppKit
import PpobasseoCore
import PpobasseoEngine

/// 3단계 온보딩 상태(받아써 5단계 패턴 축소): 환영 → 화면 기록 권한 → 튜토리얼.
@MainActor
final class OnboardingModel: ObservableObject {
    enum Step: Int, CaseIterable { case welcome, permission, tutorial }
    @Published var step: Step = .welcome
    /// 슬라이드 방향(테마 트랜지션용): +1 앞으로, -1 뒤로
    @Published var direction: Int = 1

    static var isDone: Bool { UserDefaults.standard.bool(forKey: AppSettings.onboardingDoneKey) }

    init() {
        // 온보딩을 이미 마친 사용자가 권한이 없는 상태로 재진입하면(권한 거부 복귀 경로)
        // 환영 단계를 건너뛰고 권한 단계로 직행 — 스펙 4장 계약
        if Self.isDone, !ScreenCapturer.hasPermission {
            step = .permission
        }
    }

    func advance() {
        guard let next = Step(rawValue: step.rawValue + 1) else { return }
        direction = 1
        step = next
    }
    func go(to target: Step) {
        direction = target.rawValue >= step.rawValue ? 1 : -1
        step = target
    }
    func finish() {
        UserDefaults.standard.set(true, forKey: AppSettings.onboardingDoneKey)
    }

    /// TCC 다이얼로그 뒤 LSUIElement 창이 뒤로 밀리는 문제 — 3회 활성화(받아써 패턴).
    func bringToFront() {
        // RootApp의 Window(L("뽑아써 시작하기"), id: "onboarding")과 반드시 같은 키를 거쳐야
        // 타이틀 매칭이 로케일에 관계없이 성립한다.
        let title = L("뽑아써 시작하기")
        for delay in [0.0, 0.3, 0.9] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first { $0.title == title }?.orderFrontRegardless()
            }
        }
    }
}
