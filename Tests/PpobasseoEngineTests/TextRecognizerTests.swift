import XCTest
import AppKit
@testable import PpobasseoEngine

final class TextRecognizerTests: XCTestCase {
    /// 흰 배경에 검정 텍스트를 그린 CGImage 픽스처.
    private func renderFixture(_ string: String, size: CGSize = .init(width: 800, height: 220)) -> CGImage {
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.white.setFill()
        NSRect(origin: .zero, size: size).fill()
        (string as NSString).draw(
            at: NSPoint(x: 32, y: size.height - 80),
            withAttributes: [.font: NSFont.systemFont(ofSize: 28),
                             .foregroundColor: NSColor.black])
        image.unlockFocus()
        var rect = CGRect(origin: .zero, size: size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)!
    }

    func test영어인식() async throws {
        let text = try await TextRecognizer().recognize(renderFixture("Hello capture world"))
        XCTAssertTrue(text.contains("Hello"), "got: \(text)")
        XCTAssertTrue(text.contains("world"), "got: \(text)")
    }

    func test한국어인식() async throws {
        let text = try await TextRecognizer().recognize(renderFixture("뽑아써 화면 텍스트 추출"))
        XCTAssertTrue(text.contains("화면"), "got: \(text)")
        XCTAssertTrue(text.contains("추출"), "got: \(text)")
    }

    /// 여러 줄 픽스처 — 각 줄을 별도 y 좌표에 그린다.
    private func renderMultilineFixture(_ lines: [String]) -> CGImage {
        let size = CGSize(width: 700, height: CGFloat(60 + lines.count * 40))
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.white.setFill()
        NSRect(origin: .zero, size: size).fill()
        for (index, line) in lines.enumerated() {
            (line as NSString).draw(
                at: NSPoint(x: 30, y: size.height - CGFloat(50 + index * 40)),
                withAttributes: [.font: NSFont.systemFont(ofSize: 22),
                                 .foregroundColor: NSColor.black])
        }
        image.unlockFocus()
        var rect = CGRect(origin: .zero, size: size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)!
    }

    func test줄바꿈보존() async throws {
        // 회귀 방지: transcript 조립은 시각적 줄을 문단으로 병합했다(실측 3줄→1줄).
        let text = try await TextRecognizer().recognize(renderMultilineFixture([
            "뽑아써는 화면 속 텍스트를 추출하는 도구로",
            "완전히 온디바이스에서 동작하며 네트워크",
            "통신 없이 클립보드로 결과를 전달합니다.",
        ]))
        let lineCount = text.components(separatedBy: "\n").count
        XCTAssertGreaterThanOrEqual(lineCount, 3, "줄바꿈이 병합됨 — got: \(text.replacingOccurrences(of: "\n", with: "\\n"))")
        XCTAssertTrue(text.contains("도구로\n"), "1행 끝 줄바꿈 소실 — got: \(text.replacingOccurrences(of: "\n", with: "\\n"))")
    }

    func test중국어인식() async throws {
        let text = try await TextRecognizer().recognize(renderFixture("今天天气很好我们去公园散步"))
        XCTAssertTrue(text.contains("天气"), "got: \(text)")
    }
    func test일본어인식() async throws {
        let text = try await TextRecognizer().recognize(renderFixture("今日はいい天気ですね公園へ行きましょう"))
        XCTAssertTrue(text.contains("天気"), "got: \(text)")
        XCTAssertTrue(text.contains("しましょう") || text.contains("ですね"), "got: \(text)")
    }
    func test독일어움라우트보존() async throws {
        let text = try await TextRecognizer().recognize(renderFixture("Die Straße ist größer als fünf Bäume"))
        XCTAssertTrue(text.contains("Straße"), "움라우트 소실 — got: \(text)")
    }
    func test프랑스어악상보존() async throws {
        let text = try await TextRecognizer().recognize(renderFixture("Être déjà arrivé au café français"))
        XCTAssertTrue(text.contains("café"), "악상 소실 — got: \(text)")
    }
}
