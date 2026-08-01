import ServiceManagement

/// 로그인 시 자동 실행 — 온보딩 체크박스(명시적 옵트인, 2.4.5(iii) 방어)와 설정에서 사용.
enum LaunchAtLogin {
    static func set(enabled: Bool) throws {
        if enabled { try SMAppService.mainApp.register() }
        else { try SMAppService.mainApp.unregister() }
    }
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }
}
