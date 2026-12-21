import AppIntents

struct OpenBrightX: AppIntent {
    static let title: LocalizedStringResource = "Open BrightX"
    static let supportedModes: IntentModes = .foreground

    func perform() async throws -> some IntentResult {
        .result()
    }
}
