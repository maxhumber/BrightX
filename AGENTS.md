# BrightX

macOS Control Center brightness control for external monitors. Published as open reference; pull requests and bug reports are not accepted.

## Layout

| Path | Purpose |
| --- | --- |
| `App/` | Brightness slider, Liquid Glass window, and DDC/CI monitor control |
| `Control/` | Control Center extension (`WidgetKit` `ControlWidget`) |
| `Shared/OpenBrightX.swift` | `AppIntent` shared by the app and extension to open BrightX |

## Requirements & constraints

- Apple silicon, macOS 27+, Xcode 27+ (`BrightX.xcodeproj/project.xcproj`).
- Verify brightness changes on a physical external monitor with DDC/CI enabled.
- DDC/CI control (`CoreDisplay`, `IOAVService` in `App/DisplayInterfaces.h` and `App/DDC.swift`) and the Liquid Glass window (`App/GlassWindow.swift`) use private macOS interfaces.
- One app, one configuration (Release). Xcode, `make build` and the DMG all install to `/Applications/BrightX.app`. Never leave a second copy elsewhere: Control Center can mix them up and lose the icon.
- macOS blocks builds from overwriting a DMG install. Move that copy to the Trash first.

## Code style

- Swift 6, approachable concurrency, `MainActor` by default. Apple frameworks only.
- Format and lint with `swift-format` using `.swift-format` (4-space indent, 100 columns, strict lint).
- Keep code simple, small, and free of unnecessary abstractions. No force unwrap, force cast, or force try.
- Comments only for a one-line non-obvious *why* or `// MARK: - Section`.

## Commands

- `make format` — format Swift sources in `App/`, `Control/`, and `Shared/`.
- `make check` — run strict `swift-format` lint.
- `make build` — build Release (`arm64`) into `/Applications`. Override `DEVELOPMENT_TEAM` and bundle IDs in Xcode if building without Bracket Ltd.’s signing team.
- `make run` — build and launch `/Applications/BrightX.app`.
- `make package` — archive, export, verify, sign, notarize, and staple `build/BrightX.dmg` (requires a Developer ID Application certificate and the `BrightX` notary keychain profile).
- `make release TAG=1.0` — verify `TAG` matches HEAD and `origin`, run `make package`, and create a draft GitHub release.
