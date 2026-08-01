import SwiftUI
import AppKit
import PpobasseoCore
import PpobasseoEngine

/// 온보딩 3단계 — 오로라 배경 위 글래스 카드 구조 (2026-07-31 리디자인).
public struct OnboardingView: View {
    @StateObject private var model = OnboardingModel()
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        ZStack {
            AuroraBackground()
            VStack(spacing: 16) {
                Group {
                    switch model.step {
                    case .welcome: WelcomeStep(model: model)
                    case .permission: PermissionStep(model: model)
                    case .tutorial: TutorialStep(model: model, onDone: { dismiss() })
                    }
                }
                .id(model.step)
                .transition(.asymmetric(
                    insertion: .move(edge: model.direction >= 0 ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: model.direction >= 0 ? .leading : .trailing).combined(with: .opacity)))
                .animation(.spring(duration: 0.4), value: model.step)
                .frame(maxWidth: .infinity)
                .frame(height: 330)
                .glassPanel()
                // 스텝 인디케이터는 하단 배치 (2026-07-31 사용자 결정)
                StepBar(current: model.step.rawValue) {
                    model.go(to: OnboardingModel.Step(rawValue: $0) ?? .welcome)
                }
            }
            .padding(24)
        }
        .frame(width: 560, height: 480)
    }
}

private struct WelcomeStep: View {
    @ObservedObject var model: OnboardingModel

    var body: some View {
        VStack(spacing: 10) {
            // 실제 앱 아이콘을 히어로로 — 브랜드 일관성
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 84, height: 84)
                .shadow(color: OnboardingTheme.green.opacity(0.4), radius: 14, y: 6)
            Text(L("뽑아써"))
                .font(.system(size: 28, weight: .bold, design: .rounded))
            Text(L("화면 속 텍스트를 뽑아서, 바로 쓰세요."))
                .font(.system(size: 14))
                .foregroundStyle(.primary.opacity(0.8))
            HStack(spacing: 8) {
                FeatureChip(symbol: "bolt.fill", label: L("즉시 클립보드"))
                FeatureChip(symbol: "lock.shield.fill", label: L("완전 온디바이스"))
                FeatureChip(symbol: "globe", label: L("25개 언어 인식"))
            }
            .padding(.top, 4)
            Spacer().frame(height: 4)
            OnboardingPrimaryButton(title: L("시작하기")) { model.advance() }
            HStack(spacing: 5) {
                Text(L("언제든")).font(.caption).foregroundStyle(.secondary)
                ShortcutKeys()
                Text(L("로 부를 수 있어요")).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

/// 화면 기록 권한 — 유일한 권한. 라이브 배지 + 1초 폴링 자동 진행(받아써 MicStep 패턴).
private struct PermissionStep: View {
    @ObservedObject var model: OnboardingModel
    @State private var granted = ScreenCapturer.hasPermission
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 13) {
            IconBadge(symbol: "rectangle.dashed.badge.record")
            Text(L("화면 기록 권한")).font(.title2.bold())
            Text(L("영역을 캡처하려면 화면 기록 권한이 필요해요.\n목록에서 뽑아써 스위치를 켜면 자동으로 다음 단계로 넘어가요."))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
            // 라이브 상태 캡슐 — 허용되면 teal로 전환
            HStack(spacing: 8) {
                Circle()
                    .fill(granted ? OnboardingTheme.green : Color.secondary.opacity(0.5))
                    .frame(width: 8, height: 8)
                Text(granted ? L("권한 허용됨") : L("권한 대기 중"))
                    .font(.callout.weight(.medium))
                    .foregroundStyle(granted ? OnboardingTheme.green : .secondary)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(
                granted ? OnboardingTheme.green.opacity(0.5) : Color.primary.opacity(0.08)))
            if !granted {
                OnboardingPrimaryButton(title: L("권한 요청")) {
                    ScreenCapturer.requestPermission()
                }
                Button(L("시스템 설정 열기")) {
                    NSWorkspace.shared.open(URL(string:
                        "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
                }
                .buttonStyle(.link)
                .font(.caption)
                Text(L("권한을 켠 뒤에도 캡처가 안 되면 앱을 다시 실행해주세요."))
                    .font(.caption2).foregroundStyle(.secondary)
            } else {
                OnboardingPrimaryButton(title: L("다음")) { model.advance() }
            }
        }
        .onReceive(timer) { _ in
            let now = ScreenCapturer.hasPermission
            if now, !granted {
                granted = true
                model.bringToFront()   // TCC 창 뒤에 밀린 온보딩 복귀
                // ✅ 배지를 잠깐 보여준 뒤 자동 진행 — 문구("자동으로 다음 단계로")와 일치
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    if model.step == .permission { model.advance() }
                }
            }
        }
    }
}

private struct TutorialStep: View {
    @ObservedObject var model: OnboardingModel
    let onDone: () -> Void
    // 스텝 전환 시 뷰가 재생성되므로(.id) 고정 초기값이면 토글이 OFF로 리셋돼 보인다 —
    // 실제 등록 상태에서 읽어 화면과 시스템 상태를 항상 일치시킨다.
    @State private var launchAtLogin = LaunchAtLogin.isEnabled

    var body: some View {
        VStack(spacing: 11) {
            IconBadge(symbol: "cursorarrow.motionlines")
            Text(L("바로 써보기")).font(.title2.bold())
            HStack(spacing: 5) {
                ShortcutKeys()
                Text(L("를 누르고, 아래 상자를 드래그해보세요."))
            }
            // 캡처 연습용 샘플 — 캡처 오버레이의 teal 점선 선택 모티프로 스타일링.
            // 상자 안 문구는 OCR 친화(키보드 기호 금지 — Vision이 숫자로 오인식, 예: "4882").
            Text(L("뽑은 텍스트는 이미 클립보드에 있어요.\n돌아와서 아무 곳에나 붙여넣어 보세요."))
                .multilineTextAlignment(.center)
                .padding(.vertical, 14).padding(.horizontal, 20)
                .background(OnboardingTheme.green.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(OnboardingTheme.green,
                                      style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                )
            Text(L("다열 레이아웃은 읽기 순서가 섞일 수 있어요 — 결과 패널에서 바로 고칠 수 있어요."))
                .font(.caption).foregroundStyle(.primary.opacity(0.75))
            Toggle(isOn: $launchAtLogin) {
                Text(L("로그인 시 자동 실행")).font(.callout)
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            .tint(OnboardingTheme.green)
            .fixedSize()
            .onChange(of: launchAtLogin) { try? LaunchAtLogin.set(enabled: launchAtLogin) }
            OnboardingPrimaryButton(title: L("완료")) {
                model.finish()
                onDone()
            }
        }
    }
}
