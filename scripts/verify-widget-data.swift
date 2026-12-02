import Foundation
@main
struct DataSmoke {
    static func main() {
        let older = Device(deviceID: "airpods", deviceType: "ap_pod_left", deviceName: "Left", batteryLevel: 20, isCharging: 0, lastUpdate: 1)
        var newer = older
        newer.batteryLevel = 70
        newer.lastUpdate = 2
        let right = Device(deviceID: "airpods", deviceType: "ap_pod_right", deviceName: "Right", batteryLevel: 60, isCharging: 0, lastUpdate: 2)
        let macA = Device(deviceID: "@MacInternalBattery", deviceType: "macbook", deviceName: "Mac A", batteryLevel: 80, isCharging: 0, lastUpdate: 2)
        var macB = macA
        macB.deviceName = "Mac B"
        let merged = BatterySnapshot.uniqueDevices(in: [older, right, newer, macA, macB])
        precondition(merged.count == 4, "Lost an AirPods side or remote Mac battery")
        precondition(merged.first?.batteryLevel == 70, "Did not prefer the newer reading")
        print("Regression checks passed: AirPods sides, multiple Macs, newest reading")
        let now = Date().timeIntervalSince1970
        let first = Device(deviceID: "01:23:45:67:89:AB", deviceType: "Mouse",
            deviceName: "Identity test mouse", batteryLevel: 30, isCharging: 0, lastUpdate: now)
        var second = first
        second.deviceID = "02:23:45:67:89:AB"
        AirBatteryModel.updateDevice(first)
        AirBatteryModel.updateDevice(second)
        precondition(AirBatteryModel.getAll().filter { $0.deviceName == first.deviceName }.count == 2)
        var renamed = first
        renamed.deviceID = "01-23-45-67-89-ab"
        renamed.deviceName = "Renamed identity test mouse"
        renamed.lastUpdate += 1
        AirBatteryModel.updateDevice(renamed)
        AirBatteryModel.updateDevice(first)
        precondition(AirBatteryModel.getByID(first.deviceID)?.deviceName == renamed.deviceName)
        precondition(AirBatteryModel.getAll().filter { $0.deviceName == first.deviceName }.count == 1)
        print("Device identity regressions passed: same names, renamed devices, transport formatting and stale updates")
        let paired = Device(deviceID: "12345678-1234567890ABCDEF", deviceType: "iPhone",
            deviceName: "Test Duo", deviceModel: "iPhone19,4", batteryLevel: 39, isCharging: 0, lastUpdate: now)
        var bluetooth = paired
        bluetooth.deviceID = "12345678-1234-1234-1234-1234567890AB"
        precondition(AirBatteryModel.preferredCompanionReadings([paired, bluetooth]) == [paired])
        var secondPhone = paired
        secondPhone.deviceID = "22345678-1234567890ABCDEF"
        precondition(AirBatteryModel.preferredCompanionReadings([paired, secondPhone, bluetooth]).count == 3)
        var child = paired
        child.deviceID = "test-companion-watch"
        child.deviceType = "Watch"
        child.deviceName = "Test companion Watch"
        child.parentName = paired.deviceName
        for device in [paired, secondPhone, bluetooth, child] { AirBatteryModel.updateDevice(device) }
        precondition(AirBatteryModel.getAll().filter { $0.deviceID == child.deviceID }.count == 1)
        precondition(AirBatteryModel.getByID(bluetooth.deviceID) != nil)
        print("Companion regressions passed: paired preference, ambiguous identities, unique child")
        let watchOutput = """
        Checking watch watch-incomplete
        DeviceName: Incomplete Watch
        ProductType: Watch8,1
        Checking watch watch-valid
        DeviceName: Test Watch
        ProductType: Watch8,1
        BatteryCurrentCapacity: 48
        BatteryIsCharging: 0
        """
        let parsed = CompanionWatchParser.devices(in: watchOutput, parent: "Test iPhone", now: 1000)
        precondition(parsed.count == 1 && parsed[0].deviceID == "watch-valid", "Mixed fields from separate watches")
        precondition(parsed[0].batteryLevel == 48 && parsed[0].isCharging == 0)
        precondition(CompanionWatchParser.devices(in: watchOutput.replacingOccurrences(of: ": 48", with: ": 148"), parent: "Phone", now: 1000).isEmpty)
        precondition(CompanionWatchPolicy.shouldPoll(now: 1016, lastAttempt: 1000, succeeded: false, interval: 60, force: false))
        precondition(!CompanionWatchPolicy.shouldPoll(now: 1016, lastAttempt: 1000, succeeded: true, interval: 60, force: false))
        precondition(!CompanionWatchPolicy.isRetained(parsed[0], now: 1000 + 21600))
        let cache = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("watch-cache.json")
        defer { try? FileManager.default.removeItem(at: cache.deletingLastPathComponent()) }
        let phone = Device(deviceID: "test-phone", deviceType: "iPhone", deviceName: "Test iPhone",
            batteryLevel: 80, isCharging: 0, lastUpdate: Date().timeIntervalSince1970)
        AirBatteryModel.updateDevice(phone)
        var attempts = 0
        let reader = IDeviceBattery(commandRunner: { tool, arguments, timeout in
            precondition(timeout > 0, "Unbounded companion tool call")
            if tool == "idevice_id" { return arguments == ["-l"] ? "test-phone\n" : "test-phone\n" }
            if tool == "comptest" { attempts += 1; return attempts == 1 ? nil : watchOutput }
            fatalError("A fresh phone must not block Watch polling or be redundantly read")
        }, cacheURL: cache)
        reader.getIDeviceBattery()
        precondition(attempts == 2, "Companion failure was not retried, or USB/network duplicated the scan")
        precondition(AirBatteryModel.getByID("watch-valid")?.batteryLevel == 48, "Fresh phone suppressed Watch update")
        let stored = try! JSONDecoder().decode([Device].self, from: Data(contentsOf: cache))
        precondition(stored.count == 1 && stored[0].deviceID == "watch-valid", "Last-known Watch cache missing")
        reader.getIDeviceBattery()
        precondition(attempts == 2, "Successful Watch read was polled too frequently")
        let failedReader = IDeviceBattery(commandRunner: { tool, arguments, _ in
            if tool == "idevice_id" { return "test-phone" }
            if tool == "comptest" { return nil }
            fatalError("Fresh phone was redundantly queried during failure test")
        }, cacheURL: cache)
        failedReader.getIDeviceBattery()
        precondition(AirBatteryModel.getByID("watch-valid")?.lastUpdate == stored[0].lastUpdate,
            "Failed reads falsely refreshed the cached timestamp")
        print("Watch regressions passed: independent polling, retry, transport deduplication, multi-Watch parsing and timestamped cache")
        let data = BatterySnapshot.devices()
        precondition(data.allSatisfy { $0.hasBattery && !$0.isHidden }, "Blank/hidden devices leaked into snapshot")
        let keys = data.map { BatterySnapshot.identity(of: $0) }
        precondition(Set(keys).count == keys.count, "Duplicate devices in snapshot")
        if let battery = InternalFinder().getInternalBattery(), let charge = battery.charge {
            guard let local = data.first(where: { $0.deviceID == "@MacInternalBattery" }) else {
                fatalError("Internal battery missing")
            }
            precondition(abs(local.batteryLevel - Int(charge)) <= 1, "Internal battery is stale")
            precondition(Date().timeIntervalSince1970 - local.lastUpdate < 10, "Invalid update date")
            print("Live internal battery matches IOKit: \(local.batteryLevel)%")
        }
        print("Snapshot checks passed: \(data.count) real devices, unique IDs, no placeholders")
    }
}
