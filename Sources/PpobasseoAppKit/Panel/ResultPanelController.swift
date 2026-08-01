import AppKit
import SwiftUI
import PpobasseoEngine

/// 캡처 영역 근처에 뜨는 논액티베이팅 결과 패널.
/// 규칙: 새 캡처 시 기존 패널 교체 / Esc·바깥 클릭·닫기 버튼으로 닫힘 / 포커스 탈취 없음.
@MainActor
public final class ResultPanelController {
    private var panel: ResultPanel?
    private var clickMonitors: [Any] = []
    static let defaultSize = NSSize(width: 400, height: 400)
    static let minSize = NSSize(width: 360, height: 300)
    private static let widthKey = "resultPanelWidth", heightKey = "resultPanelHeight"

    /// 사용자가 마지막으로 조절한 패널 크기 — 없으면 기본 400×400.
    private static var rememberedSize: NSSize {
        let d = UserDefaults.standard
        let w = d.double(forKey: widthKey), h = d.double(forKey: heightKey)
        guard w >= minSize.width, h >= minSize.height else { return defaultSize }
        return NSSize(width: w, height: h)
    }

    public init() {}

    public func show(text: String, image: CGImage, detectedLanguage: String?, near globalRect: CGRect) {
        close()
        let panel = ResultPanel(
            contentRect: NSRect(origin: .zero, size: Self.rememberedSize),
            styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView, .resizable],
            backing: .buffered, defer: false)
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.minSize = Self.minSize
        // .resizable이 신호등 버튼을 되살려 상단 배지와 겹친다 — 리사이즈는
        // 가장자리 드래그로 충분하므로 버튼은 숨긴다 (닫기는 커스텀 ✕·Esc·바깥 클릭)
        for buttonType in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            panel.standardWindowButton(buttonType)?.isHidden = true
        }
        panel.onClose = { [weak self] in self?.close() }
        // 주의: NSHostingView의 safeAreaRegions/sizingOptions를 건드리면 제약 갱신
        // 재진입 예외로 크래시한다(실측: _postWindowNeedsUpdateConstraints NSException).
        // 상단 여백은 창 투명화 + 뷰의 .ignoresSafeArea로 해결한다.
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.contentView = NSHostingView(rootView: ResultPanelView(
            initialText: text, image: image, detectedLanguage: detectedLanguage,
            onDismiss: { [weak self] in self?.close() }))
        panel.setFrame(Self.placement(around: globalRect, size: Self.rememberedSize), display: true)
        panel.orderFrontRegardless()
        self.panel = panel
        installClickMonitors()
    }

    public func close() {
        // 사용자가 조절한 크기를 기억 — 다음 캡처도 같은 크기로 뜬다
        if let size = panel?.frame.size, size != Self.rememberedSize {
            UserDefaults.standard.set(size.width, forKey: Self.widthKey)
            UserDefaults.standard.set(size.height, forKey: Self.heightKey)
        }
        clickMonitors.forEach { NSEvent.removeMonitor($0) }
        clickMonitors.removeAll()
        panel?.orderOut(nil)
        panel = nil
    }

    /// 바깥 클릭 감지 — 다른 앱 클릭(global)과 자기 앱 다른 창 클릭(local) 모두.
    private func installClickMonitors() {
        let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self, let panel = self.panel else { return }
            if !panel.frame.contains(NSEvent.mouseLocation) { self.close() }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self, let panel = self.panel else { return event }
            if event.window !== panel, !panel.frame.contains(NSEvent.mouseLocation) { self.close() }
            return event
        }
        clickMonitors = [global, local].compactMap { $0 }
    }

    /// 배치 규칙(스펙): 캡처 rect 우측 → 좌측 → 하단 → 상단. 화면 visibleFrame으로 클램프.
    static func placement(around rect: CGRect, size: NSSize = defaultSize) -> NSRect {
        let gap: CGFloat = 12
        let screen = NSScreen.screens.first { $0.frame.intersects(rect) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? rect
        let centeredY = rect.midY - size.height / 2

        let candidates = [
            NSRect(x: rect.maxX + gap, y: centeredY, width: size.width, height: size.height),   // 우측
            NSRect(x: rect.minX - gap - size.width, y: centeredY, width: size.width, height: size.height), // 좌측
            NSRect(x: rect.midX - size.width / 2, y: rect.minY - gap - size.height, width: size.width, height: size.height), // 하단
            NSRect(x: rect.midX - size.width / 2, y: rect.maxY + gap, width: size.width, height: size.height), // 상단
        ]
        if let fit = candidates.first(where: { visible.contains($0) }) { return fit }
        // 어디에도 온전히 안 들어가면 첫 후보를 화면 안으로 클램프
        var frame = candidates[0]
        frame.origin.x = min(max(frame.minX, visible.minX), visible.maxX - size.width)
        frame.origin.y = min(max(frame.minY, visible.minY), visible.maxY - size.height)
        return frame
    }
}

/// 논액티베이팅이지만 키 입력(텍스트 편집·Esc)은 받는 패널.
final class ResultPanel: NSPanel {
    var onClose: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { onClose?() }
}
