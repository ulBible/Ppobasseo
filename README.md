<p align="right">
  <a href="README.en.md">Read in English</a>
</p>

<p align="center">
  <img src="docs/images/icon-256.png" width="128" alt="뽑아써 앱 아이콘">
</p>

<h1 align="center">뽑아써 (Ppobasseo)</h1>

<p align="center">
  화면 속 텍스트를 뽑아서 바로 쓰세요 — 단축키 → 영역 드래그 → 붙여넣기 가능한 평문이 즉시 클립보드에.
</p>

<p align="center">
  → <a href="https://chakchak.works/ko/apps/ppobasseo">https://chakchak.works/ko/apps/ppobasseo</a>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/macOS-26%2B-blue" alt="macOS 26+">
  <img src="https://img.shields.io/badge/Apple%20Silicon-arm64-orange" alt="Apple Silicon">
  <a href="https://github.com/sponsors/ulBible"><img src="https://img.shields.io/badge/Sponsor-%E2%9D%A4-ff69b4" alt="Sponsor"></a>
</p>

*A **Chakchak Works** app — small tools that snap right in.*

뽑아써는 macOS 메뉴바에 상주하는 **OCR 앱**입니다. 단축키를 누르고 화면의 텍스트 영역을 드래그하면 Apple Vision이 인식한 텍스트가 클립보드에 저장돼 어디든 붙여넣을 수 있습니다. 서버도, 계정도, 구독도 없습니다.

## 뭐가 다른가

- **완전 온디바이스** — 화면 캡처·텍스트 인식·번역이 모두 이 맥 안에서만 일어납니다.
  Apple Vision(OCR) + Apple Translation 사용. 서버 전송, 계정, 구독 없음.
  자세한 내용은 [PRIVACY.md](PRIVACY.md).
- **실측 검증된 정확도** — 한국어 CER 2.1% · 영어 0.9% 정확도(한국어·영어 기준 실측).
  실제 화면 캡처 44장(한국어 25·영어 19)으로 측정했습니다.
- **다국어 자동 인식** — Apple Vision의 자동 언어 감지로 한국어·영어 외에도
  중국어·일본어·독일어·프랑스어 등 25개 언어(지역·표기 변형 포함 30종)를 인식합니다
  (한국어·영어를 우선 힌트로 사용). 단, 국한문 혼용처럼 한 줄에 여러 문자 체계가
  섞이면 정확도가 떨어질 수 있습니다. 키보드 기호(⌘·⇧)·화살표(→)·이모지(✅) 같은
  특수 글리프는 OCR 인식 어휘 밖이라 비슷한 문자로 오인식됩니다 — 모든 OCR 엔진의
  공통 한계로, 결과 패널에서 바로 고칠 수 있습니다.
- **타언어 텍스트는 참고 번역 병기** — 영어 텍스트를 한국어 설정으로 캡처하면
  원문 위에 참고 번역을 함께 보여줍니다. 다열 레이아웃의 순서와 참고 번역은
  이해 보조용이며, 정확도 보장은 원문 인식에만 적용됩니다.

## 사용법

1. ⇧⌘2를 누릅니다. (또는 설정에서 고른 다른 단축키)
2. 텍스트를 포함한 화면 영역을 드래그합니다.
3. 인식된 텍스트가 클립보드에 저장되고 다른 앱에서 ⌘V로 붙여넣을 수 있습니다.

인식된 텍스트는 팝업 패널에 먼저 표시되므로 수정 후 복사할 수도 있습니다.

## 설치

- **Mac App Store** (출시 예정): 앱 스토어에서 뽑아써 검색
- **Homebrew**: 출시 예정

또는 [Releases](https://github.com/ulBible/Ppobasseo/releases)에서 최신 `Ppobasseo-x.y.z.dmg`를
내려받아 열고 `Ppobasseo.app`을 `Applications`로 드래그하세요. macOS 26 이상 필요.

GitHub 릴리스(DMG)로 설치한 경우, 뽑아써는 스스로 최신 상태를 유지합니다 — 백그라운드에서
새 릴리스를 확인하고(Sparkle) 있으면 알려줍니다. 메뉴바 아이콘 → **업데이트 확인…**으로
수동 확인도 가능합니다. Mac App Store로 설치한 경우 앱 내 업데이터는 없으며, App Store가
업데이트를 담당합니다.

### 소스에서 빌드

```bash
git clone https://github.com/ulBible/Ppobasseo.git
cd Ppobasseo
./scripts/bundle.sh release
open build/Ppobasseo.app
```

**요구사항**: Apple Silicon 맥, macOS 26 이상.

## 정확도

뽑아써는 Apple Vision 내장 OCR을 사용합니다. 정확도는 내부 벤치마크에서 실제 화면 캡처
44장(한국어 25·영어 19)으로 측정했습니다. 벤치마크 원본 데이터는 공개하지 않고 내부에
보존합니다.

- **한국어**: Character Error Rate 2.1%
- **영어**: Character Error Rate 0.9%

## 권한

| 권한 | 필요한가? | 용도 |
|---|---|---|
| 화면 기록 | 예 — 캡처 시 1회 허용 | 지정한 영역의 스크린샷 촬영 (결과는 메모리에만 처리, 저장 안 함) |
| 손쉬운 사용 / 마이크 등 그 외 모든 권한 | 아니오 | ⇧⌘2 전역 단축키 감지, 텍스트 인식, 클립보드 저장 모두 권한 없이 동작 |

## 형제 앱

뽑아써는 **Chakchak Works** 앱 라인업의 일부입니다:

- **[받아써](https://github.com/ulBible/badasseo)** — 음성 입력 (음성 → 텍스트, 온디바이스)
- **[vClips](https://github.com/ulBible/vClips)** — 클립보드 히스토리 (최근 복사 항목 빠른 접근)

## 후원

뽑아써는 무료·오픈소스(MIT)입니다. 도움이 되었다면 후원으로 응원해주세요.

[Sponsor 뽑아써 ❤️](https://github.com/sponsors/ulBible)

## 라이선스

[MIT](LICENSE)

---

<p align="center">
  <a href="https://github.com/ulBible">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/brand-logo-dark.png">
      <img src="docs/brand-logo.png" width="330" alt="Chakchak Works — the last block being set into place">
    </picture>
  </a>
</p>
<p align="center">
  Made by <strong>Chakchak Works</strong> · by <a href="https://github.com/ulBible">ulBible</a>
</p>
