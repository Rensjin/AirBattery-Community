import SwiftUI
import WidgetKit

let fd = FileManager.default
let ud = UserDefaults.standard
let ncFolder = fd.urls(for: .documentDirectory, in: .userDomainMask).first!
    .appendingPathComponent("NearcastData")

struct BatteryEntry: TimelineEntry {
    let date: Date
    let devices: [Device]
    var layout: String = "automatic"
    var deviceName: String = ""
}

// One data path for previews, snapshots and timeline updates. Never persist
// fake devices just to fill empty ring slots.
enum BatterySnapshot {
    static func devices(from liveDevices: [Device]? = nil) -> [Device] {
        var devices = liveDevices ?? AirBatteryModel.readData()
        // The extension has its own defaults domain. Read the internal battery
        // directly rather than relying on the main app's machineType preference.
        if let battery = InternalFinder().getInternalBattery(), let charge = battery.charge {
            devices.removeAll { $0.deviceID == "@MacInternalBattery" }
            devices.insert(Device(deviceID: "@MacInternalBattery", deviceType: "macbook",
                deviceName: Host.current().localizedName ?? "MacBook", batteryLevel: Int(charge),
                isCharging: battery.isCharging == true ? 1 : 0,
                isCharged: battery.isCharged ?? false, acPowered: battery.acPowered ?? false,
                lastUpdate: Date().timeIntervalSince1970), at: 0)
        }
        if liveDevices == nil {
            for file in getFiles(withExtension: "json", in: ncFolder) {
                devices += AirBatteryModel.ncGetAll(url: file, fromWidget: true)
            }
        }
        return uniqueDevices(in: devices)
    }

    static func loadDevices() async -> [Device] {
        var request = URLRequest(url: URL(string: "http://127.0.0.1:48297/v1/devices")!)
        request.timeoutInterval = 2
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let live: [Device]? = await withCheckedContinuation { continuation in
            URLSession.shared.dataTask(with: request) { data, response, error in
                guard error == nil, (response as? HTTPURLResponse)?.statusCode == 200,
                      let data, data.count <= 2_000_000,
                      let devices = try? JSONDecoder().decode([Device].self, from: data) else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: devices)
            }.resume()
        }
        return devices(from: live)
    }

    struct Identity: Hashable {
        let id: String
        let type: String
        let name: String
        let parent: String
    }

    static func identity(of device: Device) -> Identity {
        Identity(id: device.deviceID, type: device.deviceType,
                 name: device.deviceName, parent: device.parentName)
    }

    static func uniqueDevices(in devices: [Device]) -> [Device] {
        var order: [Identity] = []
        var newest: [Identity: Device] = [:]
        for device in devices where device.hasBattery && !device.isHidden {
            let key = identity(of: device)
            if let previous = newest[key] {
                if device.lastUpdate > previous.lastUpdate { newest[key] = device }
            } else {
                order.append(key)
                newest[key] = device
            }
        }
        return order.compactMap { newest[$0] }
    }

    static var sample: [Device] {
        [Device(deviceID: "preview-mac", deviceType: "macbook", deviceName: "MacBook Pro",
                batteryLevel: 86, isCharging: 0, lastUpdate: Date().timeIntervalSince1970),
         Device(deviceID: "preview-mouse", deviceType: "Mouse", deviceName: "Magic Mouse",
                batteryLevel: 64, isCharging: 0, lastUpdate: Date().timeIntervalSince1970)]
    }
}

struct BatteryProvider: TimelineProvider {
    func placeholder(in context: Context) -> BatteryEntry {
        BatteryEntry(date: Date(), devices: BatterySnapshot.sample)
    }
    func getSnapshot(in context: Context, completion: @escaping (BatteryEntry) -> Void) {
        Task {
            let devices = context.isPreview ? BatterySnapshot.sample : await BatterySnapshot.loadDevices()
            completion(BatteryEntry(date: Date(), devices: devices))
        }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<BatteryEntry>) -> Void) {
        Task {
            let devices = await BatterySnapshot.loadDevices()
            completion(Timeline(entries: [BatteryEntry(date: Date(), devices: devices)],
                                policy: .after(Date().addingTimeInterval(300))))
        }
    }
}

@available(macOS 14, *)
struct ConfigurableBatteryProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> BatteryEntry {
        BatteryEntry(date: Date(), devices: BatterySnapshot.sample)
    }
    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> BatteryEntry {
        await entry(configuration, preview: context.isPreview)
    }
    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<BatteryEntry> {
        Timeline(entries: [await entry(configuration)], policy: .after(Date().addingTimeInterval(300)))
    }
    private func entry(_ configuration: ConfigurationAppIntent, preview: Bool = false) async -> BatteryEntry {
        BatteryEntry(date: Date(), devices: preview ? BatterySnapshot.sample : await BatterySnapshot.loadDevices(),
                     layout: configuration.layout.rawValue, deviceName: configuration.deviceName)
    }
}

struct DeviceBatteryIcon: View {
    let device: Device
    var body: some View {
        Image(getDeviceIcon(device)).renderingMode(.template)
            .resizable().scaledToFit().frame(width: 20, height: 20)
            .accessibilityHidden(true)
    }
}

struct BatteryLevel: View {
    let device: Device
    private var level: Int { min(100, max(0, device.batteryLevel)) }
    var body: some View {
        HStack(spacing: 8) {
            Text("\(level)%").font(.system(size: 11, weight: .medium))
            HStack(spacing: 1) {
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 1.8)
                        .stroke(Color.primary.opacity(0.55), lineWidth: 1)
                    RoundedRectangle(cornerRadius: 0.8)
                        .fill(batteryColor(device))
                        .frame(width: max(0, 15 * CGFloat(level) / 100), height: 6)
                        .padding(.leading, 1.5)
                        .batteryAccentable()
                    if device.isCharging != 0 {
                        Image(systemName: "bolt.fill").font(.system(size: 7, weight: .bold))
                            .frame(width: 18, alignment: .center)
                    }
                }.frame(width: 18, height: 9)
                Capsule().fill(Color.primary.opacity(0.45)).frame(width: 1.5, height: 3.5)
            }
        }
        .accessibilityLabel("\(level)%")
    }
}

func batteryColor(_ device: Device) -> Color {
    if device.batteryLevel <= 10 { return .red }
    if device.lowPower || device.batteryLevel <= 20 { return .orange }
    return .green
}

struct BatteryList: View {
    let devices: [Device]
    let rows: Int
    let date: Date
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { index in
                HStack(spacing: 10) {
                    if index < devices.count {
                        let device = devices[index]
                        DeviceBatteryIcon(device: device)
                        Text(device.deviceName).lineLimit(1).truncationMode(.middle)
                        if date.timeIntervalSince1970 - device.lastUpdate > (device.deviceType == "Watch" ? 120 : 600) {
                            Image(systemName: "clock.badge.exclamationmark").foregroundColor(.secondary)
                                .accessibilityLabel("电量信息已过期")
                        }
                        Spacer(minLength: 4)
                        BatteryLevel(device: device)
                    } else {
                        Color.clear.frame(width: 20, height: 20)
                        Spacer(minLength: 0)
                    }
                }
                .font(.system(size: 11, weight: .medium))
                .frame(maxHeight: .infinity)
                if index < rows - 1 { Divider().padding(.leading, 34).opacity(0.55) }
            }
        }
    }
}

struct BatteryRing: View {
    let device: Device?
    var diameter: CGFloat = 52
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.18), lineWidth: 6)
                if let device {
                    Circle().trim(from: 0, to: CGFloat(min(100, max(0, device.batteryLevel))) / 100)
                        .stroke(batteryColor(device), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90)).batteryAccentable()
                    DeviceBatteryIcon(device: device)
                }
            }.frame(width: diameter, height: diameter).padding(3)
            if let device {
                Text("\(min(100, max(0, device.batteryLevel)))%")
                    .font(.system(size: 11, weight: .medium))
            } else {
                Text(" ").font(.system(size: 11))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(device.map { "\($0.deviceName), \($0.batteryLevel)%" } ?? "空位")
    }
}

// Size rings from both available axes. A width-only square grid overflows
// small widgets once the percentage labels and row gaps are included.
struct BatteryRingGrid: View {
    let devices: [Device]
    let columns: Int
    let slots: Int
    var body: some View {
        GeometryReader { geometry in
            let rowCount = (slots + columns - 1) / columns
            let gap: CGFloat = 10
            let cellWidth = max(0, (geometry.size.width - gap * CGFloat(columns - 1)) / CGFloat(columns))
            let cellHeight = max(0, (geometry.size.height - gap * CGFloat(rowCount - 1)) / CGFloat(rowCount))
            // Ring padding (6), label height (14), label gap (6).
            let diameter = max(0, min(cellWidth - 6, cellHeight - 26))
            VStack(spacing: gap) {
                ForEach(0..<rowCount, id: \.self) { row in
                    HStack(spacing: gap) {
                        ForEach(0..<columns, id: \.self) { column in
                            let index = row * columns + column
                            BatteryRing(device: index < devices.count && index < slots ? devices[index] : nil,
                                        diameter: diameter)
                                .frame(width: cellWidth, height: cellHeight)
                        }
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

struct BatteryWidgetView: View {
    let entry: BatteryEntry
    @Environment(\.widgetFamily) private var family
    private var devices: [Device] {
        let name = entry.deviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? entry.devices : entry.devices.filter { $0.deviceName == name }
    }
    private var showList: Bool { entry.layout == "list" || (entry.layout == "automatic" && family == .systemLarge) }
    private var rows: Int {
        family == .systemLarge ? max(6, min(8, devices.count)) : (family == .systemMedium ? 3 : 2)
    }
    var body: some View {
        Group {
            if devices.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "battery.0percent").font(.title2)
                    Text(entry.deviceName.isEmpty ? "暂无设备电量" : "未找到指定设备")
                    Text("打开 AirBattery 更新设备信息").font(.caption).foregroundColor(.secondary)
                }.multilineTextAlignment(.center)
            } else if !entry.deviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && family == .systemSmall {
                BatteryRing(device: devices.first, diameter: 96).frame(maxWidth: 104)
            } else if showList {
                VStack(spacing: 0) {
                    BatteryList(devices: devices, rows: rows, date: entry.date)
                    if devices.count > rows {
                        Text("另有 \(devices.count - rows) 台设备")
                            .font(.system(size: 10)).foregroundColor(.secondary)
                            .padding(.bottom, 6)
                    }
                }
            } else {
                let columns = family == .systemSmall ? 2 : 4
                let slots = family == .systemMedium ? 4 : (family == .systemLarge ? 8 : 4)
                BatteryRingGrid(devices: devices, columns: columns, slots: slots)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, showList ? 0 : 16)
        .widgetBackground()
        .widgetURL(URL(string: "airbattery://reloadwingets"))
    }
}

@available(macOS 14, *)
struct batteryWidget: Widget {
#if AIRBATTERY_TRANSPARENT_WIDGET_KIND
    let kind = "widget.battery.blur-experiment"
#else
    let kind = "widget.battery"
#endif
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: ConfigurableBatteryProvider()) { entry in
                BatteryWidgetView(entry: entry)
            }
            .configurationDisplayName("设备电量")
            .description("查看设备电量；右键编辑可切换列表、圆环或指定设备。")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
            .contentMarginsDisabled()
#if AIRBATTERY_PRIVATE_BACKGROUND
            .preferredBackgroundStyle(.blur)
#endif
    }
}

struct LegacyBatteryWidget: Widget {
    let kind = "widget.battery"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BatteryProvider()) { entry in
                BatteryWidgetView(entry: entry)
            }
            .configurationDisplayName("设备电量")
            .description("查看 AirBattery 收集的设备电量。")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
