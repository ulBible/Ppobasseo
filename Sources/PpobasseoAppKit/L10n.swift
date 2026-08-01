import Foundation

/// 모듈 번들 로컬라이즈 헬퍼 — 라이브러리 타깃에서는 Bundle.module을 명시해야 한다.
/// (Text("...")/Button("...")는 메인 번들을 찾아 로컬라이즈되지 않는다.)
@inline(__always)
func L(_ key: String.LocalizationValue) -> String {
    String(localized: key, bundle: .module)
}
