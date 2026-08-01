import AppKit
import SwiftUI
@testable import PpobasseoAppKit

// 실물 NSWindow + NavigationSplitView 환경에서 번역 페인의 레이아웃 프레임을 덤프.
let app = NSApplication.shared
MainActor.assumeIsolated {
    app.setActivationPolicy(.accessory)

    let host = NSHostingView(rootView: SettingsView(initialPane: .translation))
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 520),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
    window.contentView = host
    window.setFrameOrigin(NSPoint(x: -20000, y: -20000))
    window.orderBack(nil)

    func dump(_ view: NSView, _ depth: Int) {
        let indent = String(repeating: "  ", count: depth)
        let cls = String(describing: type(of: view))
        let f = view.frame
        let flag = (f.width < 1 || f.height < 1) ? "  ⟵ ZERO" : ""
        print("\(indent)\(cls) \(Int(f.width))x\(Int(f.height)) hidden=\(view.isHidden) alpha=\(view.alphaValue)\(flag)")
        if depth < 7 {
            for sub in view.subviews { dump(sub, depth + 1) }
        }
    }

    RunLoop.main.run(until: Date(timeIntervalSinceNow: 2.5))
    host.layoutSubtreeIfNeeded()
    print("=== 번역 페인 뷰 트리 ===")
    dump(host, 0)
}
exit(0)
