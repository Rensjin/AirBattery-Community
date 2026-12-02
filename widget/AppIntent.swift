import AppIntents
import WidgetKit

@available(macOS 14, *)
enum BatteryLayout: String, AppEnum {
    case automatic, list, rings
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "显示方式"
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .automatic: "自动", .list: "列表", .rings: "圆环"
    ]
}

@available(macOS 14, *)
struct ConfigurationAppIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "设备电量"
    static var description = IntentDescription("选择显示方式和设备。")
    @Parameter(title: "显示方式", default: .automatic)
    var layout: BatteryLayout
    @Parameter(title: "设备名称（留空显示全部）", default: "")
    var deviceName: String
}
