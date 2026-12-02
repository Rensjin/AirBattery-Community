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
