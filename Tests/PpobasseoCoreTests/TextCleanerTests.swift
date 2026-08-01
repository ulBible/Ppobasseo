import XCTest
@testable import PpobasseoCore

final class TextCleanerTests: XCTestCase {
    func test줄끝공백제거() {
        XCTAssertEqual(TextCleaner.clean("hello  \nworld\t"), "hello\nworld")
    }
    func test연속빈줄은하나로() {
        XCTAssertEqual(TextCleaner.clean("a\n\n\n\nb"), "a\n\nb")
    }
    func test앞뒤빈줄제거() {
        XCTAssertEqual(TextCleaner.clean("\n\n한국어 텍스트\n\n"), "한국어 텍스트")
    }
    func test빈입력() {
        XCTAssertEqual(TextCleaner.clean("   \n \n"), "")
    }
    func test정상텍스트는보존() {
        let s = "첫 줄\n둘째 줄\n\n새 문단"
        XCTAssertEqual(TextCleaner.clean(s), s)
    }
    func testCRLF입력은빈줄을만들지않음() {
        XCTAssertEqual(TextCleaner.clean("line1\r\nline2"), "line1\nline2")
    }
}
