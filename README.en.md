<p align="right">
  <a href="README.md">한국어로 보기</a>
</p>

<p align="center">
  <img src="docs/images/icon-256.png" width="128" alt="Ppobasseo app icon">
</p>

<h1 align="center">뽑아써 (Ppobasseo)</h1>

<p align="center">
  Extract text from your screen and use it instantly — shortcut → drag → clipboard with plain text ready to paste.
</p>

<p align="center">
  → <a href="https://chakchak.works/apps/ppobasseo">https://chakchak.works/apps/ppobasseo</a>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/macOS-26%2B-blue" alt="macOS 26+">
  <img src="https://img.shields.io/badge/Apple%20Silicon-arm64-orange" alt="Apple Silicon">
  <a href="https://github.com/sponsors/ulBible"><img src="https://img.shields.io/badge/Sponsor-%E2%9D%A4-ff69b4" alt="Sponsor"></a>
</p>

*A **Chakchak Works** app — small tools that snap right in.*

Ppobasseo is an **OCR app** that lives in the macOS menu bar. Press a shortcut key,
drag across text on your screen, and Apple Vision extracts the text — it lands on your
clipboard, ready to paste anywhere. No server, no account, no subscription.

## What's different

- **Completely on-device** — screen capture, text recognition, and translation all
  happen on your Mac only. Uses Apple Vision (OCR) + Apple Translation. No network
  calls, no accounts, no subscriptions. See [PRIVACY.md](PRIVACY.md) for details.
- **Accuracy verified by real measurements** — Korean Character Error Rate 2.1%,
  English 0.9% (measured for Korean and English only). Measured on 44 real screen
  captures (25 Korean, 19 English).
- **Automatic multi-language recognition** — thanks to Apple Vision's automatic
  language detection, Ppobasseo recognizes 25 languages (30 variants including regional scripts) —
  Chinese, Japanese, German, French, and more — beyond Korean and English (which are
  kept as priority hints). A single line mixing Hanja (Chinese characters) into
  Korean text may see reduced accuracy. Special glyphs such as keyboard symbols
  (⌘·⇧), arrows (→), and emoji (✅) are outside any OCR engine's vocabulary and get
  misread as similar-looking characters — a limitation shared by all OCR tools;
  the result panel lets you fix them on the spot.
- **Reference translation for non-Korean text** — when capturing English text with
  Korean system language, both the original and a reference translation are shown.
  Multi-column layout ordering and reference translations are comprehension aids;
  accuracy guarantees apply to the original text recognition only.

## Usage

1. Press ⇧⌘2 (or another shortcut of your choice in Settings).
2. Drag across the text area on your screen.
3. Recognized text lands on your clipboard — paste it anywhere with ⌘V.

The recognized text appears in a popup panel first, so you can edit it before copying
if needed.

## Install

- **Mac App Store** (coming soon): Search for Ppobasseo on the App Store
- **Homebrew**: Coming soon

Or download the latest `Ppobasseo-x.y.z.dmg` from
[Releases](https://github.com/ulBible/Ppobasseo/releases), open it, and drag
`Ppobasseo.app` into `Applications`. Requires macOS 26+.

If you installed via GitHub Releases (DMG), Ppobasseo keeps itself up to date:
it checks for the latest release in the background (Sparkle) and offers new
versions as they ship. You can also check manually via the menu-bar icon →
**Check for Updates…**. If you installed via the Mac App Store, there is no
in-app updater — the App Store manages updates instead.

### Building from source

```bash
git clone https://github.com/ulBible/Ppobasseo.git
cd Ppobasseo
./scripts/bundle.sh release
open build/Ppobasseo.app
```

**Requirements**: Apple Silicon Mac, macOS 26+.

## Accuracy

Ppobasseo uses the built-in Apple Vision OCR engine. Accuracy was measured in an
internal benchmark using 44 real screen captures (25 Korean, 19 English). The raw
benchmark data is kept internal and is not published.

- **Korean**: Character Error Rate 2.1%
- **English**: Character Error Rate 0.9%

## Permissions

| Permission | Required? | Used for |
|---|---|---|
| Screen Recording | Yes — granted once, at capture time | Takes a screenshot of the area you select (processed in memory only, not saved) |
| Accessibility / Microphone / all other permissions | No | ⇧⌘2 global shortcut detection, text recognition, and clipboard storage all work without any permission |

## Sister apps

Ppobasseo is part of the **Chakchak Works** app lineup:

- **[받아써 (Badasseo)](https://github.com/ulBible/badasseo)** — Voice input (voice → text, on-device)
- **[vClips](https://github.com/ulBible/vClips)** — Clipboard history (quick access to recent copies)

## Support

Ppobasseo is free and open source (MIT). If it's useful to you, consider supporting it.

[Sponsor Ppobasseo ❤️](https://github.com/sponsors/ulBible)

## License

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
