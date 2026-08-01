import AppKit

/// 영역 드래그 오버레이 — 모니터마다 풀스크린 무테두리 창을 깔고,
/// 드래그로 선택 rect를 얻는다. Esc = 취소. 시스템 스크린샷(⇧⌘4)과 같은 멘탈 모델.
@MainActor
public final class SelectionOverlayController {
    public struct Selection: Sendable {
        public let globalRect: CGRect
        public let localRect: CGRect
        public let displayID: CGDirectDisplayID
        public let scale: CGFloat
    }

    private var windows: [OverlayWindow] = []
    private var completion: ((Selection?) -> Void)?

    public init() {}

    public func begin(completion: @escaping (Selection?) -> Void) {
        guard windows.isEmpty else {
            completion(nil)  // 이미 선택 진행 중 — 새 요청은 즉시 취소로 응답
            return
        }
        self.completion = completion
        for screen in NSScreen.screens {
            let window = OverlayWindow(screen: screen) { [weak self] selection in
                self?.finish(selection)
            }
            window.orderFrontRegardless()
            windows.append(window)
        }
        // LSUIElement 앱도 오버레이가 키 이벤트(Esc)를 받도록 활성화
        NSApp.activate(ignoringOtherApps: true)
        windows.first?.makeKey()
    }

    private func finish(_ selection: Selection?) {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        let done = completion
        completion = nil
        done?(selection)
    }
}

/// 모니터 1개를 덮는 오버레이 창.
private final class OverlayWindow: NSWindow {
    init(screen: NSScreen, onFinish: @escaping (SelectionOverlayController.Selection?) -> Void) {
        super.init(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        level = .screenSaver
        ignoresMouseEvents = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        contentView = SelectionView(screen: screen, onFinish: onFinish)
    }
    override var canBecomeKey: Bool { true }
    // Esc — cancelOperation은 키 뷰 체인에서 자동 호출된다.
    override func cancelOperation(_ sender: Any?) {
        (contentView as? SelectionView)?.cancel()
    }
}

private final class SelectionView: NSView {
    private let screen: NSScreen
    private let onFinish: (SelectionOverlayController.Selection?) -> Void
    private var dragStart: NSPoint?   // window 좌표
    private var dragCurrent: NSPoint?
    private var finished = false

    /// 브랜드 액센트 #2E97A8 (파스텔 B 팔레트) — 앱 아이콘·온보딩과 동일 계열
    private static let brandTeal = NSColor(red: 0.180, green: 0.592, blue: 0.659, alpha: 1)

    /// 커스텀 캡처 커서 — 지우개 달린 클래식 연필의 단색 실루엣 (2026-08-01 확정).
    /// 브랜드 틸 단색, 형태(깎인 나무·페룰·지우개)는 흰 구분선으로만 표현.
    /// 촉 끝이 핫스팟(정확한 클릭 지점). angleDeg: 드래그 중 '쓰는 중' 흔들림용 기울임.
    private static func makePenCursor(angleDeg: CGFloat) -> NSCursor {
        let size: CGFloat = 48
        let tipPoint = NSPoint(x: 7, y: 7)
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            let base = (45 + angleDeg) * .pi / 180
            let d = NSPoint(x: cos(base), y: sin(base))
            let perp = NSPoint(x: -d.y, y: d.x)
            func pt(_ t: CGFloat, _ w: CGFloat) -> NSPoint {
                NSPoint(x: tipPoint.x + d.x * t + perp.x * w, y: tipPoint.y + d.y * t + perp.y * w)
            }
            let woodEnd: CGFloat = 8.5, ferruleStart: CGFloat = 18.5
            let ferruleEnd: CGFloat = 21.5, eraserEnd: CGFloat = 26
            let halfW: CGFloat = 4.2

            // 연필 실루엣: 촉 → 몸통 → 둥근 지우개 캡
            func silhouette(expand: CGFloat) -> NSBezierPath {
                let path = NSBezierPath()
                path.move(to: pt(-expand * 1.3, 0))
                path.line(to: pt(woodEnd, halfW + expand))
                path.line(to: pt(eraserEnd - 2, halfW + expand))
                path.appendArc(withCenter: pt(eraserEnd - 2, 0),
                               radius: halfW + expand,
                               startAngle: (45 + angleDeg) + 90,
                               endAngle: (45 + angleDeg) - 90,
                               clockwise: true)
                path.line(to: pt(woodEnd, -(halfW + expand)))
                path.close()
                return path
            }
            NSColor.white.withAlphaComponent(0.95).setFill()
            silhouette(expand: 1.7).fill()
            brandTeal.setFill()
            silhouette(expand: 0).fill()

            // 형태 구분선(흰색): 심 경계·나무/몸통 경계·페룰 2줄
            NSColor.white.withAlphaComponent(0.92).setStroke()
            func divider(_ t: CGFloat, _ wScale: CGFloat, width: CGFloat) {
                let line = NSBezierPath()
                line.lineWidth = width
                line.lineCapStyle = .round
                line.move(to: pt(t, halfW * wScale))
                line.line(to: pt(t, -halfW * wScale))
                line.stroke()
            }
            divider(3.0, 0.38, width: 1.3)
            divider(woodEnd, 1.0, width: 1.6)
            divider(ferruleStart, 1.0, width: 1.3)
            divider(ferruleEnd, 1.0, width: 1.3)

            // 촉 끝 정밀 조준점
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: tipPoint.x - 2.4, y: tipPoint.y - 2.4, width: 4.8, height: 4.8)).fill()
            brandTeal.setFill()
            NSBezierPath(ovalIn: NSRect(x: tipPoint.x - 1.3, y: tipPoint.y - 1.3, width: 2.6, height: 2.6)).fill()
            return true
        }
        // NSCursor 핫스팟은 좌상단 원점(y-down) — 드로잉 좌표(y-up)의 촉 끝을 변환
        return NSCursor(image: image, hotSpot: NSPoint(x: tipPoint.x, y: size - tipPoint.y))
    }

    private static let captureCursor: NSCursor = makePenCursor(angleDeg: 0)
    /// 드래그 중 '쓰는 중' 흔들림 프레임 — 루프 재생 (모듈로 인덱스).
    private static let dragCursorFrames: [NSCursor] =
        [3, 6, 3, 0, -3, -6, -3, 0].map { makePenCursor(angleDeg: CGFloat($0)) }
    private var dragCursorFrame = 0

    init(screen: NSScreen, onFinish: @escaping (SelectionOverlayController.Selection?) -> Void) {
        self.screen = screen
        self.onFinish = onFinish
        super.init(frame: screen.frame)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: Self.captureCursor)
    }

    // 비키(non-key) 창에서도 첫 클릭이 mouseDown으로 전달되게 — 멀티모니터 드래그 시작 보장
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        // 화면 어둡게 — 선택 중 영역만 원래 밝기로 뚫는다
        NSColor.black.withAlphaComponent(0.25).setFill()
        bounds.fill()
        if let rect = currentRect {
            NSColor.clear.setFill()
            rect.fill(using: .copy)
            // 브랜드 teal 점선 테두리 — 앱 아이콘의 점선 선택 사각형 모티프와 통일
            let outline = NSBezierPath(rect: rect)
            outline.lineWidth = 2
            outline.setLineDash([6, 4], count: 2, phase: 0)
            Self.brandTeal.setStroke()
            outline.stroke()
        }
        // 드래그 시작 전에만 모드 배지 표시 — 시스템 스크린샷과의 구분 신호
        if dragStart == nil {
            drawModeBadge()
        }
    }

    private func drawModeBadge() {
        let text = L("뽑아써 — 드래그로 텍스트 추출 · Esc 취소") as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: NSColor.white,
        ]
        let textSize = text.size(withAttributes: attributes)
        let padH: CGFloat = 14
        let padV: CGFloat = 7
        let badge = NSRect(x: bounds.midX - textSize.width / 2 - padH,
                           y: bounds.maxY - 60 - textSize.height - padV * 2,
                           width: textSize.width + padH * 2,
                           height: textSize.height + padV * 2)
        let capsule = NSBezierPath(roundedRect: badge, xRadius: badge.height / 2, yRadius: badge.height / 2)
        Self.brandTeal.withAlphaComponent(0.95).setFill()
        capsule.fill()
        text.draw(at: NSPoint(x: badge.minX + padH, y: badge.minY + padV), withAttributes: attributes)
    }

    private var currentRect: NSRect? {
        guard let a = dragStart, let b = dragCurrent else { return nil }
        return NSRect(x: min(a.x, b.x), y: min(a.y, b.y),
                      width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    override func mouseDown(with event: NSEvent) {
        dragStart = convert(event.locationInWindow, from: nil)
        dragCurrent = dragStart
        dragCursorFrame = 0
        needsDisplay = true
    }
    override func mouseDragged(with event: NSEvent) {
        dragCurrent = convert(event.locationInWindow, from: nil)
        // 드래그 중 마이크로 인터랙션: 펜이 글씨 쓰듯 까딱인다 — 드래그 이벤트마다
        // 프레임을 순환(루프)시켜 타이머 없이 손 움직임과 동기화된 모션을 만든다.
        Self.dragCursorFrames[dragCursorFrame % Self.dragCursorFrames.count].set()
        dragCursorFrame += 1
        needsDisplay = true
    }
    override func mouseUp(with event: NSEvent) {
        dragCurrent = convert(event.locationInWindow, from: nil)
        guard let rect = currentRect, rect.width >= 4, rect.height >= 4 else {
            cancel()  // 클릭만 하고 만 경우 = 취소
            return
        }
        finish(with: rect)
    }

    func cancel() {
        guard !finished else { return }
        finished = true
        onFinish(nil)
    }

    private func finish(with viewRect: NSRect) {
        guard !finished else { return }
        finished = true
        // view 좌표(창=화면 프레임) → AppKit 전역 좌표
        let globalRect = NSRect(x: viewRect.minX + screen.frame.minX,
                                y: viewRect.minY + screen.frame.minY,
                                width: viewRect.width, height: viewRect.height)
        // 전역(좌하단 원점) → 디스플레이 로컬(좌상단 원점) — SCStreamConfiguration.sourceRect 규약
        let localRect = CGRect(x: globalRect.minX - screen.frame.minX,
                               y: screen.frame.maxY - globalRect.maxY,
                               width: globalRect.width, height: globalRect.height)
        let displayID = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
            .map { CGDirectDisplayID($0.uint32Value) } ?? CGMainDisplayID()
        onFinish(SelectionOverlayController.Selection(
            globalRect: globalRect,
            localRect: localRect,
            displayID: displayID,
            scale: screen.backingScaleFactor))
    }
}
