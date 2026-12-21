import AppKit
import SwiftUI

@main
struct BrightXApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

private final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: GlassWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let view = BrightnessView().environment(Monitor())
        let window = GlassWindow(rootView: view)
        window.show()
        self.window = window
    }
}
