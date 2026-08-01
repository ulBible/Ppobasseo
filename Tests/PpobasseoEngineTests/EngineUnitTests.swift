import XCTest
import AppKit
@testable import PpobasseoEngine

final class EngineUnitTests: XCTestCase {
    @MainActor
    func test클립보드텍스트왕복() {
        ClipboardWriter.write("뽑아써 테스트 \(Int.random(in: 0..<9999))")
        let read = NSPasteboard.general.string(forType: .string)
        XCTAssertNotNil(read)
        XCTAssertTrue(read!.hasPrefix("뽑아써 테스트"))
    }
    func test언어감지한국어() {
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "안녕하세요. 화면의 텍스트를 추출합니다."), "ko")
    }
    func test언어감지영어() {
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "This is a plain English paragraph about screenshots."), "en")
    }
    func test언어감지실패는nil() {
        XCTAssertNil(LanguageDetector.dominantLanguage(of: ""))
    }
    func test언어감지_혼합텍스트는판정보류() {
        // 실측 오판 사례: 한글 위주 + 영어 고유명사·마크다운 — NLLanguageRecognizer가 pt로 오판했던 입력
        let mixed = """
        ## 빌드 변형
        -[ ] GitHub 빌드: 업데이트 확인 메뉴 있음, About Support 링크 있음
        -[ 1 appstore.sh--sandbox-smoke: MAS 변형 캡처 번역 정상, 업데이트 메뉴 없음
        """
        XCTAssertNil(LanguageDetector.dominantLanguage(of: mixed))
    }
    func test언어감지_기호만은판정보류() {
        XCTAssertNil(LanguageDetector.dominantLanguage(of: "123 --- !!! ##"))
    }
    func test언어감지_짧은한자도판정() {
        // CJK는 1자부터 판정 — "今天天气很好"(6자)가 10자 가드에 걸렸던 실사용 회귀
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "今天天气很好"), "zh")
    }
    func test언어감지_한자한두글자도판정() {
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "愛"), "zh")
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "自由"), "zh")
    }
    func test언어감지_짧은라틴은여전히보류() {
        XCTAssertNil(LanguageDetector.dominantLanguage(of: "ok bye"))
    }
    func test언어감지_중국어() {
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "今天天气很好我们一起去公园散步吧"), "zh")
    }
    func test언어감지_일본어() {
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "今日はいい天気ですね一緒に公園へ行きましょう"), "ja")
    }
    func test언어감지_독일어() {
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "Die Straße ist größer und schöner als fünf Bäume im Garten"), "de")
    }
    func test언어감지_프랑스어() {
        XCTAssertEqual(LanguageDetector.dominantLanguage(of: "Être déjà arrivé au café français près de la gare"), "fr")
    }
}
