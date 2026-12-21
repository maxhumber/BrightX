import AppKit
import Observation

@Observable
final class Monitor {
    private(set) var name: String?
    private(set) var brightnessPercent: Int?
    private(set) var errorMessage: String?
    @ObservationIgnored private let ddc = DDC()
    @ObservationIgnored private let displayID: CGDirectDisplayID?
    @ObservationIgnored private var level: BrightnessLevel?
    @ObservationIgnored private var pendingBrightnessValue: UInt16?
    @ObservationIgnored private var brightnessWriteTask: Task<Void, Never>?

    init() {
        let screen = NSScreen.screens.first(where: \.isExternal)
        name = screen?.localizedName
        displayID = screen?.displayID
    }

    func loadBrightness() async {
        if let displayID {
            do {
                let level = try await ddc.readBrightness(for: displayID)
                self.level = level
                brightnessPercent = level.percent
            } catch {
                errorMessage = error.localizedDescription
            }
        } else {
            errorMessage = "Connect an external monitor."
        }
    }

    func setBrightness(_ percent: Int) {
        guard let level, (percent != brightnessPercent) else { return }
        brightnessPercent = percent
        pendingBrightnessValue = level.rawValue(for: percent)
        if brightnessWriteTask == nil {
            brightnessWriteTask = Task { await writePendingBrightness() }
        }
    }

    func finishWritingBrightness() async {
        await brightnessWriteTask?.value
    }

    // DDC writes are slow, so a drag only sends the latest value.
    private func writePendingBrightness() async {
        defer { brightnessWriteTask = nil }
        while let value = pendingBrightnessValue, let displayID {
            pendingBrightnessValue = nil
            do {
                try await ddc.writeBrightness(value, to: displayID)
            } catch {
                brightnessPercent = nil
                errorMessage = error.localizedDescription
                return
            }
        }
    }
}

extension Monitor {
    static var preview: Monitor {
        let monitor = Monitor()
        monitor.name = "LG HDR 4K"
        monitor.brightnessPercent = 60
        return monitor
    }
}

extension NSScreen {
    fileprivate var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }

    fileprivate var isExternal: Bool {
        guard let displayID else { return false }
        return CGDisplayIsBuiltin(displayID) == 0
    }
}
