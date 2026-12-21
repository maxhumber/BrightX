import SwiftUI
import WidgetKit

@main
struct BrightXControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "ltd.bracket.BrightX.control") {
            ControlWidgetButton(action: OpenBrightX()) {
                Label("BrightX", image: "display.sun")
            }
        }
        .displayName("BrightX")
        .description("Adjust your external monitor’s brightness.")
    }
}
