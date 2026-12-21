import AppKit
import SwiftUI

// Borderless so there's no title bar band; the glass needs the active look to render clear.
final class GlassWindow: NSWindow {
    static let cornerRadius: CGFloat = 22
    static let inset: CGFloat = 14
    static let controlCenterVariant = 9
    static let adaptiveAppearanceOff = 1

    init(rootView: some View) {
        let host = NSHostingView(rootView: rootView)
        let glass = NSGlassEffectView()
        glass.style = .clear
        Self.matchControlCenter(glass)
        glass.cornerRadius = Self.cornerRadius
        glass.contentView = host
        let frame = NSRect(origin: .zero, size: host.fittingSize)
        super.init(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        // Dark like Control Center, so primary text is white.
        appearance = NSAppearance(named: .darkAqua)
        contentView = glass
        forceActiveAppearance()
    }

    override var canBecomeKey: Bool { true }

    override var canBecomeMain: Bool { true }

    func show() {
        placeInTopRightCorner()
        NSApplication.shared.activate()
        makeKeyAndOrderFront(nil)
    }

    // Private AppKit call: borderless windows otherwise draw glass inactive. No-op if removed.
    private func forceActiveAppearance() {
        let selector = Selector(("_setForceMainAppearance:"))
        guard responds(to: selector) else { return }
        typealias Setter = @convention(c) (NSWindow, Selector, Bool) -> Void
        let setter = unsafeBitCast(method(for: selector), to: Setter.self)
        setter(self, selector, true)
    }

    // Control Center keeps its glass dark even over light windows.
    private static func matchControlCenter(_ glass: NSGlassEffectView) {
        guard glass.responds(to: Selector(("set_adaptiveAppearance:"))) else { return }
        glass.setValue(Self.controlCenterVariant, forKey: "_variant")
        glass.setValue(Self.adaptiveAppearanceOff, forKey: "_adaptiveAppearance")
    }

    private func placeInTopRightCorner() {
        guard let visibleFrame = NSScreen.main?.visibleFrame else { return }
        let x = visibleFrame.maxX - frame.width - Self.inset
        let y = visibleFrame.maxY - Self.inset
        let corner = NSPoint(x: x, y: y)
        setFrameTopLeftPoint(corner)
    }
}
