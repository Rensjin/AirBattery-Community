import SwiftUI
import WidgetKit

extension View {
    @ViewBuilder
    func batteryAccentable() -> some View {
        if #available(macOS 13, *) { widgetAccentable() } else { self }
    }

    @ViewBuilder
    func widgetBackground() -> some View {
        if #available(macOS 14, *) {
            // System clear/tinted appearances replace this removable backplate.
            // A widget snapshot cannot blur the desktop using SwiftUI Material.
            containerBackground(for: .widget) { Color.clear }
        } else {
            background(Color.clear)
        }
    }
}

@main
struct widgetBundle: WidgetBundle {
    var body: some Widget { widgets() }
    func widgets() -> some Widget {
        if #available(macOS 14, *) {
            return WidgetBundleBuilder.buildBlock(batteryWidget())
        } else {
            return WidgetBundleBuilder.buildBlock(LegacyBatteryWidget())
        }
    }
}
