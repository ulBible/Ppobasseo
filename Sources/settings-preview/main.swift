import AppKit
import SwiftUI
@testable import PpobasseoAppKit

// UI 개발 도구 — 서브커맨드:
//   dump           설정 번역 페인 뷰 트리 프레임 덤프 (레이아웃 진단)
//   shoot          온보딩·설정·결과패널 실창을 화면에 띄우고 창 ID 출력 후 35초 유지
//                  (외부에서 screencapture -o -l<id>로 촬영)
//   hero <panel.png> <out.png>   캡처 장면 연출 이미지 합성 (문서 목업+오버레이+패널)
let mode = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "dump"
// 언어 강제는 NSApplication 초기화 전이어야 한다 — 초기화 시점에 언어 스냅샷이 잡힘(실측)
let storeLangArg = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "ko"
if storeLangArg == "en" {
    UserDefaults.standard.set(["en"], forKey: "AppleLanguages")
    UserDefaults.standard.set("en", forKey: "myLanguage")
}
let app = NSApplication.shared

@MainActor
func makeWindow<V: View>(_ view: V, size: NSSize, at origin: NSPoint, title: String,
                         transparent: Bool = false) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(origin: origin, size: size),
                          styleMask: [.titled, .fullSizeContentView],
                          backing: .buffered, defer: false)
    window.title = title
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    if transparent {
        window.isOpaque = false
        window.backgroundColor = .clear
    }
    let hosting = NSHostingView(rootView: view)
    window.contentView = hosting
    window.orderFrontRegardless()
    return window
}

switch mode {
case "shoot":
    MainActor.assumeIsolated {
        // 사용법: settings-preview shoot <onboarding|settings|panel>
        // 창 하나를 활성 상태로 띄워 촬영 품질 확보 (키 윈도우 아닐 때 버튼이 흐려짐)
        let which = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "onboarding"
        // 3번째 인자 "en"이면 영어 스토어용: 패널의 내 언어를 en으로, 원문은 프랑스어
        // (UI 언어 자체는 -AppleLanguages '(en)' argv로 제어)
        let storeLang = storeLangArg
        app.setActivationPolicy(.accessory)
        // 하니스 프로세스는 앱 번들이 아니라 기본 아이콘이 나온다 — 설치본 아이콘으로 교체
        NSApp.applicationIconImage = NSWorkspace.shared.icon(forFile: "/Applications/Ppobasseo.app")

        let window: NSWindow
        switch which {
        case "settings":
            window = makeWindow(SettingsView(initialPane: .translation),
                                size: NSSize(width: 680, height: 520),
                                at: NSPoint(x: 400, y: 400), title: "shoot-settings")
        case "panel":
            let sampleText = storeLang == "en"
                ? """
                  Ppobasseo extrait le texte de tout ce qui apparaît à l'écran. \
                  Glissez sur un article, une photo ou une image de vidéo — les mots \
                  arrivent dans votre presse-papiers, prêts à être collés.
                  """
                : """
                  Ppobasseo pulls the text out of anything on your screen. \
                  Drag over an article, a photo, or a video frame — the words land \
                  on your clipboard, ready to paste anywhere.
                  """
            let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            window = makeWindow(
                ResultPanelView(initialText: sampleText, image: ctx.makeImage()!,
                                detectedLanguage: storeLang == "en" ? "fr" : "en", onDismiss: {}),
                size: NSSize(width: 400, height: 430),
                at: NSPoint(x: 400, y: 400), title: "shoot-panel", transparent: true)
        default:
            window = makeWindow(OnboardingView(), size: NSSize(width: 560, height: 480),
                                at: NSPoint(x: 400, y: 400), title: "shoot-onboarding")
        }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKey()

        // 콘텐츠 안정화 대기 (패널은 실번역 완료까지)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: which == "panel" ? 8.0 : 4.0))
        try? "\(window.windowNumber)".write(toFile: "/tmp/pp-winid.txt", atomically: true, encoding: .utf8)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 25.0))
    }
    exit(0)

case "hero":
    MainActor.assumeIsolated {
        let args = CommandLine.arguments
        guard args.count >= 4, let panel = NSImage(contentsOfFile: args[2]) else {
            print("usage: settings-preview hero <panel.png> <out.png>"); exit(1)
        }
        let W: CGFloat = 1760, H: CGFloat = 1100
        let img = NSImage(size: NSSize(width: W, height: H))
        img.lockFocus()
        let teal = NSColor(red: 0.180, green: 0.592, blue: 0.659, alpha: 1)

        // 배경: 밝은 문서 목업 (제목 + 본문 줄들)
        NSColor(white: 0.985, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: W, height: H).fill()
        NSColor(white: 0.30, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: 120, y: H-170, width: 520, height: 34), xRadius: 8, yRadius: 8).fill()
        NSColor(white: 0.62, alpha: 1).setFill()
        var y: CGFloat = H - 240
        let widths: [CGFloat] = [880, 840, 900, 790, 860, 900, 820, 640, 880, 850, 900, 700, 860, 810]
        for w in widths {
            NSBezierPath(roundedRect: NSRect(x: 120, y: y, width: w, height: 18), xRadius: 6, yRadius: 6).fill()
            y -= 44
        }
        // 딤 오버레이
        NSColor.black.withAlphaComponent(0.25).setFill()
        NSRect(x: 0, y: 0, width: W, height: H).fill()
        // 선택 영역 (본문 중단 블록) — 딤 뚫기
        let sel = NSRect(x: 100, y: H-460, width: 960, height: 250)
        NSColor(white: 0.985, alpha: 1).setFill()
        NSBezierPath(roundedRect: sel, xRadius: 10, yRadius: 10).fill()
        NSColor(white: 0.62, alpha: 1).setFill()
        var sy = sel.maxY - 46
        for w in [880.0, 840.0, 900.0, 790.0, 640.0] {
            NSBezierPath(roundedRect: NSRect(x: 120, y: sy, width: w, height: 18), xRadius: 6, yRadius: 6).fill()
            sy -= 46
        }
        // teal 점선 테두리
        teal.setStroke()
        let outline = NSBezierPath(roundedRect: sel, xRadius: 10, yRadius: 10)
        outline.lineWidth = 4
        outline.setLineDash([14, 9], count: 2, phase: 0)
        outline.stroke()
        // 상단 모드 배지
        let heroLang = args.count > 4 ? args[4] : "ko"
        let badgeText = (heroLang == "en"
            ? "Ppobasseo — Drag to Extract Text · Esc to Cancel"
            : "뽑아써 — 드래그로 텍스트 추출 · Esc 취소") as NSString
        let battrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 26, weight: .semibold),
            .foregroundColor: NSColor.white]
        let bsz = badgeText.size(withAttributes: battrs)
        let badge = NSRect(x: (W-bsz.width)/2 - 28, y: H - 110, width: bsz.width + 56, height: bsz.height + 26)
        teal.withAlphaComponent(0.95).setFill()
        NSBezierPath(roundedRect: badge, xRadius: badge.height/2, yRadius: badge.height/2).fill()
        badgeText.draw(at: NSPoint(x: badge.minX + 28, y: badge.minY + 13), withAttributes: battrs)
        // 연필 커서 (선택 우하단 모서리)
        do {
            let tip = NSPoint(x: sel.maxX - 24, y: sel.minY + 18)
            let d = NSPoint(x: 0.7071, y: 0.7071), perp = NSPoint(x: -0.7071, y: 0.7071)
            func pt(_ t: CGFloat, _ w: CGFloat) -> NSPoint {
                NSPoint(x: tip.x + d.x*t + perp.x*w, y: tip.y + d.y*t + perp.y*w)
            }
            let woodEnd: CGFloat = 17, ferruleStart: CGFloat = 37, ferruleEnd: CGFloat = 43, eraserEnd: CGFloat = 52
            let halfW: CGFloat = 8.4
            func silhouette(expand: CGFloat) -> NSBezierPath {
                let path = NSBezierPath()
                path.move(to: pt(-expand*1.3, 0))
                path.line(to: pt(woodEnd, halfW+expand))
                path.line(to: pt(eraserEnd-4, halfW+expand))
                path.appendArc(withCenter: pt(eraserEnd-4, 0), radius: halfW+expand,
                               startAngle: 135, endAngle: -45, clockwise: true)
                path.line(to: pt(woodEnd, -(halfW+expand)))
                path.close()
                return path
            }
            NSColor.white.setFill(); silhouette(expand: 3.4).fill()
            teal.setFill(); silhouette(expand: 0).fill()
            NSColor.white.setStroke()
            for (t, ws, lw) in [(6.0, 0.38, 2.6), (17.0, 1.0, 3.2), (37.0, 1.0, 2.6), (43.0, 1.0, 2.6)] {
                let l = NSBezierPath(); l.lineWidth = lw; l.lineCapStyle = .round
                l.move(to: pt(t, halfW*ws)); l.line(to: pt(t, -halfW*ws)); l.stroke()
            }
        }
        // 결과 패널 (우측)
        let rep = panel.representations.first!
        let pw = CGFloat(rep.pixelsWide) / 2, ph = CGFloat(rep.pixelsHigh) / 2  // 레티나 2x → pt
        let px = W - pw - 90, py = (H - ph)/2 - 40
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
        shadow.shadowBlurRadius = 30
        shadow.shadowOffset = NSSize(width: 0, height: -12)
        NSGraphicsContext.current?.saveGraphicsState()
        shadow.set()
        panel.draw(in: NSRect(x: px, y: py, width: pw, height: ph))
        NSGraphicsContext.current?.restoreGraphicsState()

        img.unlockFocus()
        let bm = NSBitmapImageRep(data: img.tiffRepresentation!)!
        try! bm.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[3]))
        print("wrote \(args[3])")
    }
    exit(0)

default:  // dump — 기존 레이아웃 진단
    MainActor.assumeIsolated {
        app.setActivationPolicy(.prohibited)
        let host = NSHostingView(rootView: SettingsView(initialPane: .translation))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 520),
                              styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = host
        window.setFrameOrigin(NSPoint(x: -20000, y: -20000))
        window.orderBack(nil)
        func dump(_ view: NSView, _ depth: Int) {
            let f = view.frame
            let flag = (f.width < 1 || f.height < 1) ? "  ⟵ ZERO" : ""
            print("\(String(repeating: "  ", count: depth))\(String(describing: type(of: view))) \(Int(f.width))x\(Int(f.height))\(flag)")
            if depth < 7 { for sub in view.subviews { dump(sub, depth + 1) } }
        }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 2.5))
        host.layoutSubtreeIfNeeded()
        print("=== 번역 페인 뷰 트리 ===")
        dump(host, 0)
    }
    exit(0)
}
