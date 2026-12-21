import AppKit
import SwiftUI

struct BrightnessView: View {
    @Environment(Monitor.self) private var monitor: Monitor
    @State private var trackWidth: Double = 0
    // Measured from Control Center's tiles.
    static let width: Double = 292
    static let padding = EdgeInsets(top: 14, leading: 18, bottom: 14, trailing: 18)
    static let trackHeight: Double = 5

    var body: some View {
        content
            .task { await monitor.loadBrightness() }
            .task { await quitWhenInactive() }
            .onExitCommand { Task { await quit() } }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            title
            brightnessContent
                .frame(height: 24)
        }
        .padding(Self.padding)
        .frame(width: Self.width, alignment: .leading)
    }

    private var title: some View {
        Text(monitor.name ?? "BrightX")
            .font(.headline)
            .foregroundStyle(.primary)
            .lineLimit(1)
    }

    @ContentBuilder
    private var brightnessContent: some View {
        if let percent = monitor.brightnessPercent {
            slider(percent)
        } else if let message = monitor.errorMessage {
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
        } else {
            ProgressView()
                .controlSize(.small)
        }
    }

    private func slider(_ percent: Int) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "sun.min.fill")
                .font(.callout)
            track(percent)
            Image(systemName: "sun.max.fill")
                .font(.title3)
        }
        .foregroundStyle(.secondary)
        .accessibilityRepresentation { accessibleSlider(percent) }
    }

    private func track(_ percent: Int) -> some View {
        Capsule()
            .fill(.quaternary)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(.primary)
                    .frame(width: trackWidth * Double(percent) / 100)
            }
            .frame(height: Self.trackHeight)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { trackWidth = $0 }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged(drag))
    }

    @ContentBuilder
    private func accessibleSlider(_ percent: Int) -> some View {
        let value = Binding(
            get: { Double(percent) },
            set: { monitor.setBrightness(Int($0.rounded())) }
        )
        Slider(value: value, in: 0...100) {
            Text("Brightness")
        }
    }

    private func drag(_ value: DragGesture.Value) {
        guard trackWidth > 0 else { return }
        let fraction = min(max(value.location.x / trackWidth, 0), 1)
        monitor.setBrightness(Int((fraction * 100).rounded()))
    }

    private func quitWhenInactive() async {
        let name = NSApplication.didResignActiveNotification
        let notifications = NotificationCenter.default.notifications(named: name)
        for await _ in notifications {
            await quit()
        }
    }

    // Quitting lets the next click in Control Center reopen the brightness slider.
    private func quit() async {
        await monitor.finishWritingBrightness()
        NSApplication.shared.terminate(nil)
    }
}

#Preview {
    BrightnessView()
        .environment(Monitor.preview)
}
