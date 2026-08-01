import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// 기본 ⇧⌘2 — 시스템 스크린샷 ⇧⌘3·4·5와 나란한 빈 슬롯(스펙 3장). 접근성 권한 불필요.
    public static let captureText = Self("captureText", default: .init(.two, modifiers: [.command, .shift]))
}
