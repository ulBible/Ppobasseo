import SwiftUI
import KeyboardShortcuts

enum OnboardingTheme {
    /// 뽑아써 브랜드 액센트 #2E97A8 — 파스텔 B(민트-스카이) 팔레트 (2026-07-31 확정).
    static let green = Color(red: 0x2E/255, green: 0x97/255, blue: 0xA8/255)
    /// 밝은 민트-스카이 (아이콘 그라디언트 상단 계열)
    static let mint = Color(red: 0.56, green: 0.83, blue: 0.87)
    /// 깊은 청록 (아이콘 글리프 계열)
    static let deep = Color(red: 0.090, green: 0.478, blue: 0.549)
}

/// 오로라 메시 배경 — 라이트/다크에 적응하는 베이스 컬러 위로 흐릿한 원 3개가 천천히 떠다닌다.
/// 블롭은 브랜드 teal 계열 (2026-07-31 리디자인 — 받아써 그린 잔재 제거).
struct AuroraBackground: View {
    @Environment(\.colorScheme) private var scheme
    @State private var drift = false

    private var baseColor: Color {
        scheme == .dark ? Color(red: 14/255, green: 19/255, blue: 21/255)
                         : Color(red: 245/255, green: 250/255, blue: 251/255)   // #F5FAFB
    }

    private var blobColors: [Color] {
        scheme == .dark
            ? [Color(red: 0.04, green: 0.18, blue: 0.21),
               Color(red: 0.03, green: 0.12, blue: 0.15),
               Color(red: 0.05, green: 0.24, blue: 0.28)]
            : [Color(red: 0.85, green: 0.95, blue: 0.93),
               Color(red: 0.84, green: 0.91, blue: 0.97),
               Color(red: 0.91, green: 0.97, blue: 0.96)]
    }

    private var blobOpacity: [Double] {
        scheme == .dark ? [0.5, 0.7, 0.9] : [0.55, 0.55, 0.55]
    }

    var body: some View {
        ZStack {
            baseColor
            blob(blobColors[0], opacity: blobOpacity[0], size: 320, x: -140, y: -160, driftX: 40, driftY: 30, delay: 0)
            blob(blobColors[1], opacity: blobOpacity[1], size: 280, x: 160, y: -60, driftX: -35, driftY: 45, delay: 1.5)
            blob(blobColors[2], opacity: blobOpacity[2], size: 300, x: 20, y: 200, driftX: 30, driftY: -35, delay: 3)
        }
        .ignoresSafeArea()
        .onAppear { drift = true }
    }

    private func blob(_ color: Color, opacity: Double, size: CGFloat, x: CGFloat, y: CGFloat,
                       driftX: CGFloat, driftY: CGFloat, delay: Double) -> some View {
        Circle()
            .fill(color)
            .opacity(opacity)
            .frame(width: size, height: size)
            .blur(radius: 38)
            .offset(x: x + (drift ? driftX : -driftX), y: y + (drift ? driftY : -driftY))
            .animation(
                .easeInOut(duration: 9).repeatForever(autoreverses: true).delay(delay),
                value: drift)
    }
}

/// 떠 있는 유리 패널 — ultraThinMaterial + 미묘한 보더/섀도.
private struct GlassPanel: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .padding(26)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(Color.white.opacity(scheme == .dark ? 0.12 : 0.6))
            )
            .shadow(color: .black.opacity(scheme == .dark ? 0.4 : 0.12), radius: 24, y: 12)
    }
}

extension View {
    func glassPanel() -> some View { modifier(GlassPanel()) }
}

/// 그린 그라디언트 아이콘 배지 — 각 스텝 헤더에 사용.
struct IconBadge: View {
    let symbol: String
    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(LinearGradient(
                colors: [OnboardingTheme.mint, OnboardingTheme.green],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: 58, height: 58)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .shadow(color: OnboardingTheme.green.opacity(0.35), radius: 10, y: 5)
    }
}

/// 키보드 키캡 — 단축키를 실제 키 모양으로 표시.
struct KeyCap: View {
    let label: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Text(label)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .frame(minWidth: 14)
            .padding(.horizontal, 5).padding(.vertical, 4)
            .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.15)))
            .shadow(color: .black.opacity(scheme == .dark ? 0.5 : 0.15), radius: 1, y: 1)
    }
}

/// 캡처 단축키 키캡 나열 — 설정에서 바꾼 현재 단축키를 실시간 반영.
struct ShortcutKeys: View {
    var body: some View {
        HStack(spacing: 3) {
            ForEach(Self.currentKeys(), id: \.self) { KeyCap(label: $0) }
        }
    }

    /// 현재 등록된 단축키를 [모디파이어 기호…, 키] 배열로. 미설정이면 기본 ⇧⌘2.
    static func currentKeys() -> [String] {
        guard let shortcut = KeyboardShortcuts.getShortcut(for: .captureText) else {
            return ["⇧", "⌘", "2"]
        }
        var keys: [String] = []
        let modifiers = shortcut.modifiers
        if modifiers.contains(.control) { keys.append("⌃") }
        if modifiers.contains(.option) { keys.append("⌥") }
        if modifiers.contains(.shift) { keys.append("⇧") }
        if modifiers.contains(.command) { keys.append("⌘") }
        // description에서 모디파이어 기호를 걷어낸 나머지가 키 본체("2", "F5", "→" 등)
        var key = shortcut.description
        for symbol in ["⌃", "⌥", "⇧", "⌘"] { key = key.replacingOccurrences(of: symbol, with: "") }
        key = key.trimmingCharacters(in: .whitespaces)
        if !key.isEmpty { keys.append(key) }
        return keys
    }
}

/// 환영 화면의 기능 요약 칩.
struct FeatureChip: View {
    let symbol: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(OnboardingTheme.green)
            Text(label).font(.caption.weight(.medium)).foregroundStyle(.primary.opacity(0.78))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.06)))
    }
}

struct OnboardingPrimaryButton: View {
    let title: String
    let action: () -> Void

    // macOS 26 Liquid Glass 표준 버튼 — 시스템 glassProminent 스타일에 브랜드 틴트.
    // (틴트는 장식이 아니라 '주 액션' 의미 전달 — Liquid Glass 가이드라인)
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 14, weight: .bold))
                .padding(.horizontal, 26).padding(.vertical, 3)
        }
        .buttonStyle(.glassProminent)
        .tint(OnboardingTheme.green)
    }
}

/// 캡슐 스텝 바 — 3단계(환영/권한/튜토리얼) 라벨, 현재 단계만 그린 필로 강조.
/// onSelect가 있으면 각 단계를 눌러 바로 이동할 수 있다 (각 스텝이
/// 자기 전제 조건 — 모델 준비·권한 — 을 스스로 지키므로 자유 이동 안전).
struct StepBar: View {
    let current: Int
    var onSelect: ((Int) -> Void)?
    @Environment(\.colorScheme) private var scheme
    private let labels = [L("환영"), L("권한"), L("튜토리얼")]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(labels.indices, id: \.self) { i in
                Text(labels[i])
                    .font(.system(size: 11, weight: i == current ? .bold : .regular))
                    .foregroundStyle(i == current
                        ? (scheme == .dark ? Color(red: 0.36, green: 0.76, blue: 0.83) : .white)
                        : Color.secondary)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(
                        Group {
                            if i == current {
                                Capsule().fill(
                                    scheme == .dark
                                        ? Color(red: 0.36, green: 0.76, blue: 0.83).opacity(0.18)
                                        : OnboardingTheme.green
                                )
                            }
                        }
                    )
                    .contentShape(Capsule())
                    .onTapGesture { onSelect?(i) }
                    .onHover { inside in
                        guard onSelect != nil else { return }
                        if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                    }
            }
        }
        .padding(4)
        .background(.ultraThinMaterial, in: Capsule())
        .animation(.spring(duration: 0.35), value: current)
    }
}
