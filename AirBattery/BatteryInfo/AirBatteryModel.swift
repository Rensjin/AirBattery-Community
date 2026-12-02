//
//  AirBatteryModel.swift
//  AirBattery
//
//  Created by apple on 2024/2/9.
//

import Foundation

struct btdDevice: Codable, Equatable {
    let time: Date
    let vid: String
    let pid: String
    let type: String
    let mac: String
    let name: String
    let level: Int
}

struct Device: Hashable, Codable {
    var hasBattery: Bool = true
    var deviceID: String
    var deviceType: String
    var deviceName: String
    var deviceModel: String?
    var batteryLevel: Int
    var isCharging: Int
    var isCharged: Bool = false
    var isPaused: Bool = false
    var acPowered: Bool = false
    var isHidden: Bool = false
    var lowPower: Bool = false
    var parentName: String = ""
    var lastUpdate: Double
    var realUpdate: Double = 0.0
    
    struct Identity: Hashable {
        let identifier: String
        let role: String
    }

    var identity: Identity { Self.identity(for: deviceID, type: deviceType, fallback: "\(parentName):\(deviceName)") }

    static func identity(for deviceID: String, type deviceType: String, fallback: String = "") -> Identity {
        var identifier = deviceID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let address = identifier.replacingOccurrences(of: ":", with: "").replacingOccurrences(of: "-", with: "")
        if address.count == 12 && address.allSatisfy({ $0.isHexDigit }) {
            identifier = address
        }
        // A case and each earbud can share one hardware ID.
        let role = deviceType.hasPrefix("ap_") ? deviceType : ""
        for (kind, suffix) in [("ap_pod_all", "_all"), ("ap_pod_left", "_left"), ("ap_pod_right", "_right")]
            where role == kind && identifier.hasSuffix(suffix) {
            identifier.removeLast(suffix.count)
        }
        if identifier.isEmpty { identifier = "unidentified:\(deviceType):\(fallback)" }
        return Identity(identifier: identifier, role: role)
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(hasBattery)
        hasher.combine(deviceID)
        hasher.combine(deviceType)
        hasher.combine(deviceName)
        hasher.combine(deviceModel)
        hasher.combine(batteryLevel)
        hasher.combine(isCharging)
        hasher.combine(isCharged)
        hasher.combine(isPaused)
        hasher.combine(acPowered)
        hasher.combine(isHidden)
        hasher.combine(lowPower)
        hasher.combine(lastUpdate)
        hasher.combine(realUpdate)
        hasher.combine(parentName)
    }
}

class AirBatteryModel {
    private static let deviceLock = NSLock()
    private static var Devices: [Device] = []
    static let machineType = ud.string(forKey: "machineType") ?? "Mac"
    static let key = "com.lihaoyun6.AirBattery.widget"
    
    static func updateDevice(_ device: Device) {
        deviceLock.lock()
        defer { deviceLock.unlock() }
        if let index = Devices.firstIndex(where: { $0.identity == device.identity }) {
            let previous = Devices[index]
            // A stale placeholder can explicitly hide an earbud.
            guard device.lastUpdate >= previous.lastUpdate || device.lastUpdate == 0 else { return }
            Devices[index] = device
        } else {
            Devices.append(device)
        }
    }
    
    static func hideDevice(id: String, type: String) {
        let identity = Device.identity(for: id, type: type)
        deviceLock.lock()
        defer { deviceLock.unlock() }
        if let index = Devices.firstIndex(where: { $0.identity == identity }) {
            Devices[index].isHidden = true
        }
    }

    static func hideDevice(_ name: String) {
        deviceLock.lock()
        defer { deviceLock.unlock() }
        for index in Devices.indices {
            if Devices[index].deviceName == name {
                Devices[index].isHidden = true
            }
        }
    }
    
    static func unhideDevice(_ name: String) {
        deviceLock.lock()
        defer { deviceLock.unlock() }
        for index in Devices.indices {
            if Devices[index].deviceName == name {
                Devices[index].isHidden = false
            }
        }
    }
    
    static func getBlackList() -> [Device] {
        let blackList = (ud.object(forKey: "blackList") ?? []) as! [String]
        let devices = getAll(noFilter: true)
        return devices.filter({ blackList.contains($0.deviceName) })
    }
    
    static func getAll(reverse: Bool = false, noFilter: Bool = false) -> [Device] {
        deviceLock.lock()
        defer { deviceLock.unlock() }
        let thisMac = ud.string(forKey: "deviceName")
        let disappearTime = (ud.object(forKey: "disappearTime") ?? 20) as! Int
        let blackList = (ud.object(forKey: "blackList") ?? []) as! [String]
        let now = Double(Date().timeIntervalSince1970)
        var list = (reverse ? Array(Devices.reversed()) : Devices).filter {
            // Companion connections can sleep. Keep a bounded last-known Watch
            // reading without refreshing its timestamp or calling it live.
            let lifetime = $0.deviceType == "Watch" ? max(Double(disappearTime * 60), 6 * 60 * 60) : Double(disappearTime * 60)
            return now - $0.lastUpdate < lifetime
        }
        if !noFilter { list = list.filter { !blackList.contains($0.deviceName) && !$0.isHidden } }
        var newList: [Device] = list.filter({ $0.parentName == thisMac })
        for d in list {
            if d.parentName == "" && d.parentName != thisMac {
                newList.append(d)
                for sd in list.filter({ $0.parentName == d.deviceName }) {
                    newList.append(sd)
                }
            }
        }
        for dd in list.filter({ !newList.contains($0) }) { newList.append(dd) }
        return newList.filter({ !checkIfBlocked(name: $0.deviceName) })
    }
    
    static func getByName(_ name: String) -> Device? {
        for d in getAll(noFilter: true) { if d.deviceName == name { return d } }
        return nil
    }
    
    static func getByID(_ id: String, type: String = "") -> Device? {
        let identity = Device.identity(for: id, type: type)
        return getAll(noFilter: true).first { $0.identity == identity }
    }
    
    static func singleDeviceName() -> String {
        var url: URL
        let bundleIdentifier = Bundle.main.bundleIdentifier
        if bundleIdentifier == key {
            url = fd.urls(for: .documentDirectory, in: .userDomainMask).first!.appendingPathComponent("singleDeviceName")
            let devicename = try? String(contentsOf: url, encoding: .utf8)
            return devicename ?? ""
        } else {
            url = fd.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent("Containers/\(key)/Data/Documents/singleDeviceName")
            try? ud.string(forKey: "deviceOnWidget")?.write(to: url, atomically: true, encoding: .utf8)
        }
        return ""
    }
    
    static func getJsonURL() -> URL {
        var url: URL
        let bundleIdentifier = Bundle.main.bundleIdentifier
        if bundleIdentifier == key {
            url = fd.urls(for: .documentDirectory, in: .userDomainMask).first!.appendingPathComponent("data.json")
        } else {
            url = fd.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent("Containers/\(key)/Data/Documents/data.json")
        }
        return url
    }
    
    static func widgetSnapshot() -> [Device] {
        let reverse = ud.bool(forKey: "revListOnWidget")
        var devices = getAll(reverse: reverse)
        let battery = InternalBattery.status
        if battery.hasBattery { devices.insert(ib2ab(battery), at: 0) }
        return devices
    }

    static func writeData(){
        let devices = widgetSnapshot()
        do {
            let jsonData = try JSONEncoder().encode(devices)
            try jsonData.write(to: getJsonURL(), options: .atomic)
        } catch {
            print("Write JSON error：\(error)")
        }
    }
    
    static func readData(url: URL = getJsonURL()) -> [Device]{
        do {
            let jsonData = try Data(contentsOf: url)
            let list = try JSONDecoder().decode([Device].self, from: jsonData)
            return list
        } catch {
            print("Read JSON error：\(error)")
        }
        return []
    }
    
    static func ncGetAll(url: URL, fromWidget: Bool = false) -> [Device] {
        let disappearTime = (ud.object(forKey: "disappearTime") ?? 20) as! Int
        let devices = readData(url: url)
        let now = Double(Date().timeIntervalSince1970)
        var localDevices = getAll().map({ $0.deviceName })
        if fromWidget { localDevices = readData().map({ $0.deviceName }) }
        var list = devices.filter{(now - $0.lastUpdate < Double(disappearTime * 60))}.filter({!localDevices.contains($0.deviceName)})
        if let first = devices.first { if !list.contains(first) && list.count != 0 { list.insert(first, at: 0) }}
        if let first = list.first { if list.count == 1 && !first.hasBattery { return [] }}
        return list
    }
    
    static func checkIfBlocked(name: String) -> Bool {
        let whitelistMode = ud.bool(forKey: "whitelistMode")
        let blockedItems = (ud.object(forKey: "blockedDevices") as? [String]) ?? [String]()
        if (blockedItems.contains(name) && !whitelistMode) || (!blockedItems.contains(name) && whitelistMode) {
            return true
        }
        return false
    }
}
