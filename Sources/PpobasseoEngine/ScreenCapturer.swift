import ScreenCaptureKit
import CoreGraphics
import Foundation

public enum CaptureError: Error, CustomStringConvertible {
    case displayNotFound
    public var description: String {
        String(localized: "캡처할 화면을 찾지 못했어요", bundle: .module)
    }
}

/// SCScreenshotManager 원샷 캡처. 화면 기록 TCC가 앱의 유일한 권한.
public enum ScreenCapturer {
    /// 화면 기록 권한 보유 여부 (TCC 프롬프트를 띄우지 않음).
    public static var hasPermission: Bool { CGPreflightScreenCaptureAccess() }

    /// 권한 요청 — 최초 1회는 시스템 프롬프트, 이후엔 무동작(시스템 설정 딥링크는 온보딩 소관).
    public static func requestPermission() { CGRequestScreenCaptureAccess() }

    /// localRect: 디스플레이 로컬 좌표(포인트, 좌상단 원점) — SCStreamConfiguration.sourceRect 규약.
    /// scale: 해당 화면의 backingScaleFactor (Retina 픽셀 해상도 확보).
    public static func capture(localRect: CGRect,
                               displayID: CGDirectDisplayID,
                               scale: CGFloat) async throws -> CGImage {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first(where: { $0.displayID == displayID }) else {
            throw CaptureError.displayNotFound
        }
        let filter = SCContentFilter(display: display, excludingWindows: [])
        let config = SCStreamConfiguration()
        config.sourceRect = localRect
        config.width = Int(localRect.width * scale)
        config.height = Int(localRect.height * scale)
        config.showsCursor = false
        config.captureResolution = .best
        return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
    }
}
