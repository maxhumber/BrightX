# BrightX

Adjust your external monitor’s brightness from macOS Control Center.

[Download BrightX](https://github.com/maxhumber/BrightX/releases/latest) · [Watch the demo](media/demo.mp4) (18s, 4.4 MB)

Requires an Apple silicon Mac running macOS 27+ and a monitor with DDC/CI enabled.

| BrightX button | Brightness slider |
| :---: | :---: |
| <img src="media/control-center.png" alt="BrightX monitor-and-sun icon in Control Center" width="320"> | <img src="media/brightness-slider.png" alt="Brightness slider for an LG external monitor" width="320"> |

## Setup

1. Open `BrightX.dmg` and drag **BrightX** to Applications.
2. Launch BrightX once.
3. Open **Control Center** → **Edit Controls** and add **BrightX**.

BrightX controls the first connected external display using private macOS APIs (`CoreDisplay`, `IOAVService`, `NSGlassEffectView`).

[MIT](LICENSE) · Reference only. No pull requests or bug reports.
