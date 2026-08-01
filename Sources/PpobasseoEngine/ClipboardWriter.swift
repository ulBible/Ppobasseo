import AppKit
import CoreGraphics

/// 클립보드 쓰기 — 추출 직후 자동 복사와 패널 수정 시 갱신의 단일 경로.
public enum ClipboardWriter {
    @MainActor
    public static func write(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    /// 텍스트 미검출 폴백 — 캡처 이미지를 PNG로 복사.
    @MainActor
    public static func write(image: CGImage) {
        let rep = NSBitmapImageRep(cgImage: image)
        guard let data = rep.representation(using: .png, properties: [:]) else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setData(data, forType: .png)
    }
}
