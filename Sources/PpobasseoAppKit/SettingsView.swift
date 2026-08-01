import SwiftUI
import KeyboardShortcuts
import PpobasseoCore
import PpobasseoEngine

public struct SettingsView: View {
    enum Pane: String, CaseIterable, Identifiable, Hashable {
        case general, translation
        var id: String { rawValue }
        var title: String { ["general": L("일반"), "translation": L("번역")][rawValue]! }
        var symbol: String { ["general": "gearshape", "translation": "globe"][rawValue]! }
    }
    @State private var pane: Pane

    public init() { _pane = State(initialValue: .general) }

    /// 진단·프리뷰용 — 특정 페인에서 시작.
    init(initialPane: Pane) { _pane = State(initialValue: initialPane) }

    public var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $pane) { p in
                Label(p.title, systemImage: p.symbol).tag(p)
            }
            .safeAreaInset(edge: .top) { Color.clear.frame(height: 28) }
            .navigationSplitViewColumnWidth(150)
            .listStyle(.sidebar)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            // 탭 콘텐츠가 창보다 길어져도 스플릿 뷰 높이가 폭주하지 않게 스크롤로 감싼다
            // (실측: 번역 페인에서 내부 높이가 1788pt로 부풀어 창이 빈 것처럼 보였다)
            ScrollView {
                Group {
                    switch pane {
                    case .general: GeneralTab()
                    case .translation: TranslationTab()
                    }
                }
                .padding(.vertical, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 680, height: 520)
        .toolbarBackground(.hidden, for: .windowToolbar)
    }
}

/// 설정 섹션 카드 — 헤더 + 유리질 배경(온보딩 톤과 통일, 라이트/다크 대응).
struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.caption).fontWeight(.semibold)
                .foregroundStyle(.secondary).textCase(.uppercase)
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 11))
    }
}

/// 캡처 단축키·로그인 시 자동 실행·(GitHub 빌드) 업데이트 확인.
struct GeneralTab: View {
    @State private var launchAtLogin = false

    var body: some View {
        VStack(spacing: 14) {
            SettingsCard(title: L("캡처 단축키")) {
                VStack(alignment: .leading, spacing: 10) {
                    KeyboardShortcuts.Recorder(L("캡처 단축키:"), name: .captureText)
                    Text(L("화면에서 텍스트를 뽑을 때 사용하는 단축키예요."))
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            SettingsCard(title: L("시작")) {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle(L("로그인 시 자동 실행"), isOn: $launchAtLogin)
                        .onAppear { launchAtLogin = LaunchAtLogin.isEnabled }
                        .onChange(of: launchAtLogin) { _, enabled in
                            try? LaunchAtLogin.set(enabled: enabled)
                        }
                    Text(L("맥을 켜면 뽑아써가 메뉴바에 자동으로 상주해요."))
                        .font(.callout).foregroundStyle(.secondary)
                    if let checkForUpdates = ppobasseoCheckForUpdates {
                        Button(L("업데이트 확인…")) { checkForUpdates() }
                    }
                }
            }
        }
        .padding(.horizontal, 20)
    }
}

/// 참고 번역 온/오프 · 내 언어.
struct TranslationTab: View {
    @AppStorage(AppSettings.translationEnabledKey) private var translationEnabled = true
    @AppStorage(AppSettings.myLanguageKey) private var myLanguage = AppSettings.defaultMyLanguage
    @State private var supportedLanguages: [String] = []

    var body: some View {
        VStack(spacing: 14) {
            SettingsCard(title: L("번역")) {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle(L("참고 번역 표시"), isOn: $translationEnabled)
                    Picker(L("내 언어"), selection: $myLanguage) {
                        Text("한국어").tag("ko")
                        Text("English").tag("en")
                        Text("日本語").tag("ja")
                        Text("中文(简体)").tag("zh")
                        // 시스템 언어가 프리셋 밖이면(예: fr) 현재 값을 항목으로 추가해 Picker 선택이 비지 않게 한다
                        if !["ko", "en", "ja", "zh"].contains(myLanguage) {
                            Text(Locale.current.localizedString(forLanguageCode: myLanguage) ?? myLanguage).tag(myLanguage)
                        }
                    }
                    .disabled(!translationEnabled)
                    Text(L("뽑은 텍스트가 내 언어가 아니면 참고 번역을 함께 보여줘요."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            SettingsCard(title: supportedLanguages.isEmpty
                         ? L("인식 지원 언어")
                         : L("인식 지원 언어 (\(supportedLanguages.count)개)")) {
                VStack(alignment: .leading, spacing: 8) {
                    if supportedLanguages.isEmpty {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small)
                            Text(L("언어 목록을 불러오는 중…"))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    } else {
                        // 3열 그리드 리스트 — 쉼표 나열보다 스캔이 쉽다
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 3),
                                  alignment: .leading, spacing: 6) {
                            ForEach(supportedLanguages, id: \.self) { name in
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(OnboardingTheme.green.opacity(0.6))
                                        .frame(width: 5, height: 5)
                                    Text(name).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Text(L("Apple Vision이 자동 감지로 인식하는 언어예요. 정확도 실측(한국어 CER 2.1% · 영어 0.9%)은 한국어·영어 기준이에요."))
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 20)
        // Vision 조회는 첫 호출이 느릴 수 있다(모델 레지스트리 로드) — 뷰 본문에서
        // 동기 실행하면 창 갱신이 그 프레임에 멈춰 빈 화면이 된다(실사용 보고).
        // 백그라운드에서 로드하고 완성되면 반영한다.
        .task {
            guard supportedLanguages.isEmpty else { return }
            supportedLanguages = await Task.detached(priority: .utility) {
                Self.loadSupportedLanguageNames()
            }.value
        }
    }

    /// Vision 지원 언어의 한국어 표시명 — 기본 언어 코드로 정규화해 지역·표기 변형을 접는다.
    /// (실측: 원시 목록에는 "vi-VT" 같은 비표준 코드와 zh/zh-TW·no/nn/nb·ar/ars 변형이 섞여 있어
    /// 그대로 지역화하면 코드 노출·중복 나열이 생긴다.)
    nonisolated private static func loadSupportedLanguageNames() -> [String] {
        // 앱 UI 언어를 따른다 (ko 하드코딩 시 영어 모드에서도 한글 언어명이 노출됨)
        let locale = Locale(identifier: Locale.preferredLanguages.first ?? "ko")
        // 방언·표기 변형을 대표 코드로 접기
        let aliases = ["ars": "ar", "nn": "no", "nb": "no"]
        var names = Set<String>()
        for language in TextRecognizer.supportedRecognitionLanguages {
            var base = String(language.minimalIdentifier.split(separator: "-").first ?? "")
            base = aliases[base] ?? base
            guard !base.isEmpty else { continue }
            names.insert(locale.localizedString(forLanguageCode: base) ?? base)
        }
        return names.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
