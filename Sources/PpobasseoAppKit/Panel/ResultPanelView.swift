import SwiftUI
// NOTE(SDK adaptation): Translation.framework's TranslationSession predates Swift 6
// sending-parameter annotations — `translate(_:)` is a plain nonisolated async method
// on a non-Sendable class, so calling it with a session received inside a MainActor-
// isolated `.translationTask` closure trips the strict-concurrency "sending risks data
// race" diagnostic. `@preconcurrency` downgrades that to the pre-Swift-6 behavior
// (implicit conversion, no error) without changing runtime behavior — the session is
// still only ever touched from this one call site.
@preconcurrency import Translation
import PpobasseoCore
import PpobasseoEngine

/// 결과 패널 내용. 원문이 항상 주 결과 — 번역은 하단 "참고 번역" 섹션.
/// 번역 대상은 캡처 시점의 원문(사용자 편집본 아님) — 편집은 클립보드만 갱신한다.
/// 시각 언어는 온보딩 테마(OnboardingTheme)와 통일 — 티얼 액센트 + 머티리얼 카드.
struct ResultPanelView: View {
    let initialText: String
    let image: CGImage
    let detectedLanguage: String?
    let onDismiss: () -> Void

    @State private var text: String
    @State private var badge: String = L("복사됨")
    @State private var debounceTask: Task<Void, Never>?
    @State private var translationCopied = false

    enum TranslationStatus { case hidden, needsDownload, translating, done, failed }
    @State private var translationStatus: TranslationStatus = .hidden
    @State private var translationConfig: TranslationSession.Configuration?
    @State private var translatedText: String = ""

    @AppStorage(AppSettings.translationEnabledKey) private var translationEnabled = true
    @AppStorage(AppSettings.myLanguageKey) private var myLanguage = AppSettings.defaultMyLanguage

    init(initialText: String, image: CGImage, detectedLanguage: String?, onDismiss: @escaping () -> Void) {
        self.initialText = initialText
        self.image = image
        self.detectedLanguage = detectedLanguage
        self.onDismiss = onDismiss
        _text = State(initialValue: initialText)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            if initialText.isEmpty {
                emptyState
            } else if translationStatus == .done {
                // 원문/번역 높이 배분을 드래그로 조절 (사용자 요청) — 네이티브 세로 분할
                VSplitView {
                    textEditorCard.frame(minHeight: 100)
                    translationSection.frame(minHeight: 84)
                }
            } else {
                textEditorCard
                translationSection
            }
        }
        .padding(14)
        .frame(minWidth: 360, maxWidth: .infinity, minHeight: 280, maxHeight: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.primary.opacity(0.08))
        )
        // 숨긴 타이틀바 인셋 위로 카드를 끌어올린다 — 창은 투명이라 카드만 보인다
        .ignoresSafeArea(edges: .top)
        .onDisappear { debounceTask?.cancel() }  // 패널 닫힘 후 스테일 클립보드 쓰기 방지
        .task { await prepareTranslation() }
        .translationTask(translationConfig) { session in
            do {
                let response = try await session.translate(initialText)
                translatedText = response.targetText
                translationStatus = .done
            } catch {
                translationStatus = .failed
            }
        }
    }

    private var header: some View {
        HStack {
            if initialText.isEmpty {
                Text(L("텍스트를 찾지 못했어요"))
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.secondary)
            } else {
                Label {
                    Text(badge).font(.callout.weight(.semibold))
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                }
                .foregroundStyle(OnboardingTheme.green)
                .padding(.horizontal, 10).padding(.vertical, 4)
                // Liquid Glass 배지 — 상태 캡슐은 기능 레이어라 글래스 적용 대상
                .glassEffect(.regular.tint(OnboardingTheme.green.opacity(0.2)), in: Capsule())
            }
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
    }

    private var emptyState: some View {
        // 미검출 폴백(스펙 4장)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "text.magnifyingglass")
                    .foregroundStyle(.secondary)
                Text(L("영역에 인식 가능한 텍스트가 없어요. 대신 이미지를 복사할 수 있어요."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Button(L("이미지로 복사")) {
                ClipboardWriter.write(image: image)
                onDismiss()
            }
            .buttonStyle(.borderedProminent)
            .tint(OnboardingTheme.green)
        }
    }

    private var textEditorCard: some View {
        TextEditor(text: $text)
            .font(.body)
            .scrollContentBackground(.hidden)
            .padding(8)
            .background(Color(nsColor: .textBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.quaternary, lineWidth: 1)
            )
            .frame(minHeight: 120, maxHeight: .infinity)
            .onChange(of: text) {
                // 수정 시 클립보드 갱신 — 0.3s 디바운스(스펙 3장)
                debounceTask?.cancel()
                debounceTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(300))
                    guard !Task.isCancelled else { return }
                    ClipboardWriter.write(text)
                    badge = L("수정본 복사됨")
                }
            }
    }

    @ViewBuilder
    private var translationSection: some View {
        switch translationStatus {
        case .hidden:
            EmptyView()
        case .needsDownload:
            Label(TranslationSupport.installGuidance, systemImage: "arrow.down.circle")
                .font(.caption).foregroundStyle(.secondary)
        case .translating:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L("참고 번역 준비 중…")).font(.caption).foregroundStyle(.secondary)
            }
        case .done:
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L("참고 번역")).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        ClipboardWriter.write(translatedText)
                        translationCopied = true
                        Task {
                            try? await Task.sleep(for: .milliseconds(1200))
                            translationCopied = false
                        }
                    } label: {
                        Image(systemName: translationCopied ? "checkmark" : "doc.on.doc")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                ScrollView {
                    Text(translatedText)
                        .font(.callout)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .quaternarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        case .failed:
            HStack {
                Text(L("번역 실패")).font(.caption).foregroundStyle(.secondary)
                Button(L("재시도")) {
                    translationStatus = .translating
                    translationConfig?.invalidate()  // 같은 설정으로 translationTask 재실행
                }
                .font(.caption)
            }
        }
    }

    private func prepareTranslation() async {
        guard TranslationPolicy.shouldShowTranslation(
            detected: detectedLanguage, myLanguage: myLanguage, enabled: translationEnabled)
        else { return }
        guard let detected = detectedLanguage else { return }
        switch await TranslationSupport.availability(from: detected, to: myLanguage) {
        case .installed:
            translationStatus = .translating
            translationConfig = TranslationSession.Configuration(
                source: Locale.Language(identifier: detected),
                target: Locale.Language(identifier: myLanguage))
        case .needsDownload:
            translationStatus = .needsDownload
        case .unsupported:
            translationStatus = .hidden  // 스펙: 미지원 언어쌍은 섹션 자체를 숨김
        }
    }
}
