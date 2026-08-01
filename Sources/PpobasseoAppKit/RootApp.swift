import SwiftUI
import AppKit
import KeyboardShortcuts
import PpobasseoCore
import PpobasseoEngine

/// GitHub / Mac App Store 빌드 변형 구분(받아써 패턴).
public enum BuildVariant {
    case github, appStore
    public static var current: BuildVariant {
        Bundle.main.bundleIdentifier == "app.ppobasseo.mas" ? .appStore : .github
    }
}

/// GitHub 빌드 main.swift가 Sparkle 훅을 주입. MAS 빌드는 nil → 메뉴 항목 숨김(받아써 패턴).
@MainActor public var ppobasseoCheckForUpdates: (() -> Void)?

/// 두 실행 타깃의 공용 진입점 — 각 main.swift가 PpobasseoRootApp.main() 호출.
public struct PpobasseoRootApp: App {
    @StateObject private var flowHolder = FlowHolder()
    @Environment(\.openWindow) private var openWindow

    public init() {}

    /// 패키지 리소스의 1x/2x PNG를 합성해 템플릿 NSImage로 만든다(받아써 패턴).
    /// macOS가 라이트/다크·강조색에 맞춰 자동 틴트한다.
    static func templateImage(_ base: String) -> NSImage? {
        let image = NSImage(size: NSSize(width: 22, height: 18))
        var loaded = false
        for name in [base, base + "@2x"] {
            guard let url = Bundle.module.url(forResource: name, withExtension: "png"),
                  let rep = NSBitmapImageRep(data: (try? Data(contentsOf: url)) ?? Data())
            else { continue }
            rep.size = NSSize(width: 22, height: 18)
            image.addRepresentation(rep)
            loaded = true
        }
        guard loaded else { return nil }
        image.isTemplate = true
        return image
    }
    static let menuBarMark: NSImage? = templateImage("menubar-icon")

    public var body: some Scene {
        MenuBarExtra {
            // 단축키 표기는 설정에서 바꾼 현재 값을 동적으로 반영 (고정 .keyboardShortcut 표기는
            // 변경 시 실제와 어긋난다 — 실제 전역 라우팅은 KeyboardShortcuts가 담당)
            Button("\(L("화면에서 텍스트 뽑기"))  \(KeyboardShortcuts.getShortcut(for: .captureText)?.description ?? "⇧⌘2")") {
                flowHolder.flow.start()
            }
            Divider()
            Button(L("설정…")) {
                NSApp.activate(ignoringOtherApps: true)   // LSUIElement — 활성화 없이는 창이 뒤에 열림
                openWindow(id: "settings")
            }
            .keyboardShortcut(",", modifiers: .command)
            Button(L("온보딩 다시 보기")) {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "onboarding")
            }
            if let checkForUpdates = ppobasseoCheckForUpdates {
                Button(L("업데이트 확인…")) {
                    NSApp.activate(ignoringOtherApps: true)
                    checkForUpdates()
                }
            }
            Button(L("뽑아써 정보")) { AboutPanel.show(showsSupportLink: BuildVariant.current == .github) }
            Divider()
            Button(L("종료")) { NSApp.terminate(nil) }
        } label: {
            Group {
                if let mark = Self.menuBarMark {
                    Image(nsImage: mark)
                } else {
                    Image(systemName: "text.viewfinder")
                }
            }
                .onAppear {
                    flowHolder.wire(openWindow: { id in
                        NSApp.activate(ignoringOtherApps: true)
                        openWindow(id: id)
                    })
                    if !UserDefaults.standard.bool(forKey: AppSettings.onboardingDoneKey) {
                        NSApp.activate(ignoringOtherApps: true)
                        openWindow(id: "onboarding")
                    }
                }
        }
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button(L("설정…")) {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "settings")
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
        // Window(_ title: String, id:)는 title을 창 자체 로컬라이즈 조회에 쓰지 않으므로
        // 여기서 L()로 직접 지역화한다 — OnboardingModel.bringToFront()가 같은 문자열로
        // 창을 찾으므로(윈도우 타이틀 매칭) 두 지점 모두 반드시 같은 키를 거쳐야 한다.
        Window(L("뽑아써 시작하기"), id: "onboarding") { OnboardingView() }
            .windowResizability(.contentSize)
            .windowStyle(.hiddenTitleBar)
        Window(L("설정"), id: "settings") { SettingsView() }
            .windowStyle(.hiddenTitleBar)
            .windowResizability(.contentSize)
            .defaultPosition(.center)
    }
}

/// CaptureFlow 보유 + 전역 단축키 연결. StateObject로 Scene 수명에 묶는다.
@MainActor
private final class FlowHolder: ObservableObject {
    let flow = CaptureFlow()
    private var wired = false

    func wire(openWindow: @escaping (String) -> Void) {
        guard !wired else { return }
        wired = true
        flow.onNeedsPermission = { openWindow("onboarding") }
        KeyboardShortcuts.onKeyUp(for: .captureText) { [weak self] in
            self?.flow.start()
        }
    }
}
