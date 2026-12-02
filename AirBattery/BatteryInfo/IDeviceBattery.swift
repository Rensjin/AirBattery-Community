//
//  AirBatteryModel.swift
//  AirBattery
//
//  Created by apple on 2024/2/6.
//
import SwiftUI
import Foundation
import WidgetKit

class IDeviceBattery {
    static var shared: IDeviceBattery = IDeviceBattery()
    
    //var scanTimer: Timer?
    @AppStorage("readPencil") var readPencil = false
    @AppStorage("readIDevice") var readIDevice = true
    @AppStorage("updateInterval") var updateInterval = 1
    
    private let scanQueue = DispatchQueue(label: "AirBattery.companion-scan", qos: .utility)
    private let scanLock = NSLock()
    private var scanPending = false
    private var forcePending = false
    private var refreshCallbacks: [() -> Void] = []
    private var lastEnumeration: TimeInterval = -.infinity
    private var lastWatchAttempt: [String: TimeInterval] = [:]
    private var watchSucceeded: [String: Bool] = [:]
    private var watchCache: [String: Device] = [:]
    private let cacheURL: URL
    private let commandRunner: ((String, [String], Int) -> String?)?

    init(commandRunner: ((String, [String], Int) -> String?)? = nil, cacheURL: URL? = nil) {
        self.commandRunner = commandRunner
        self.cacheURL = cacheURL ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AirBattery/companion-watch-cache.json")
        if let data = try? Data(contentsOf: self.cacheURL),
           let devices = try? JSONDecoder().decode([Device].self, from: data) {
            for device in devices where device.deviceType == "Watch" && CompanionWatchPolicy.isRetained(device, now: Date().timeIntervalSince1970) {
                watchCache[device.deviceID] = device
                AirBatteryModel.updateDevice(device)
            }
        }
    }

    func startScan() { scanDevices() }
    func scanDevices() { enqueueScan(force: false) }
    func refreshDevices(completion: @escaping () -> Void) {
        enqueueScan(force: true, completion: completion)
    }

    func connectionChanged() { enqueueScan(force: true) }

    private func enqueueScan(force: Bool, completion: (() -> Void)? = nil) {
        guard readIDevice else { completion?(); return }
        scanLock.lock()
        if let completion { refreshCallbacks.append(completion) }
        forcePending = forcePending || force
        guard !scanPending else { scanLock.unlock(); return }
        scanPending = true
        scanLock.unlock()

        scanQueue.async {
            while true {
                self.scanLock.lock()
                let forceScan = self.forcePending
                self.forcePending = false
                let callbacks = self.refreshCallbacks
                self.refreshCallbacks.removeAll()
                self.scanLock.unlock()
                let now = ProcessInfo.processInfo.systemUptime
                if forceScan || !callbacks.isEmpty || now - self.lastEnumeration >= 20 {
                    self.lastEnumeration = now
                    self.getIDeviceBattery(force: forceScan || !callbacks.isEmpty)
                }
                DispatchQueue.main.async { callbacks.forEach { $0() } }

                self.scanLock.lock()
                if self.refreshCallbacks.isEmpty && !self.forcePending {
                    self.scanPending = false
                    self.scanLock.unlock()
                    return
                }
                self.scanLock.unlock()
            }
        }
    }

    func getPencil(d: Device, type: String = "") {
        if d.deviceType == "iPad" && readPencil {
            Thread.detachNewThread {
                if let result = process(path: "/bin/bash", arguments: ["\(Bundle.main.resourcePath!)/logReader.sh", "\(Bundle.main.resourcePath!)/libimobiledevice/bin/idevicesyslog", type, d.deviceID], timeout: 11 * self.updateInterval) {
                    if let json = try? JSONSerialization.jsonObject(with: Data(result.utf8), options: []) as? [String: Any] {
                        if let level = json["level"] as? Int, let model = json["model"] as? String, let vendor = json["vendor"] as? String {
                            let status = (json["status"] as? Int) ?? 0
                            print("ℹ️ Pencil of \(d.deviceName): \(result)")
                            AirBatteryModel.updateDevice(Device(deviceID: "Pencil_"+d.deviceID, deviceType: vendor == "Apple" ? "ApplePencil" : "Pencil", deviceName: vendor == "Apple" ? "Apple Pencil".local : "Pencil".local, deviceModel: model, batteryLevel: level, isCharging: status, parentName: d.deviceName, lastUpdate: Date().timeIntervalSince1970))
                        }
                    }
                }
            }
        }
    }
    
    private func run(_ tool: String, _ arguments: [String], timeout: Int = 8) -> String? {
        if let commandRunner { return commandRunner(tool, arguments.filter { !$0.isEmpty }, timeout) }
        guard let resources = Bundle.main.resourcePath else { return nil }
        return process(path: resources + "/libimobiledevice/bin/" + tool,
                       arguments: arguments.filter { !$0.isEmpty }, timeout: timeout)
    }

    private func identifiers(_ text: String?) -> [String] {
        (text ?? "").components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    func getIDeviceBattery(force: Bool = false) {
        let usb = identifiers(run("idevice_id", ["-l"], timeout: 4))
        let network = identifiers(run("idevice_id", ["-n"], timeout: 4))
        var visited = Set<String>()
        for id in usb + network where visited.insert(id).inserted {
            // Prefer USB, with network as a fallback when both are advertised.
            let transports = usb.contains(id) ? (network.contains(id) ? ["", "-n"] : [""]) : ["-n"]
            var phone = AirBatteryModel.getByID(id)
            if force || phone == nil || Date().timeIntervalSince1970 - phone!.lastUpdate >= Double(max(1, updateInterval) * 60) {
                for transport in transports {
                    if let updated = writeBatteryInfo(id, transport) { phone = updated; break }
                }
            }
            if let phone { getPencil(d: phone, type: transports[0]) }
            // Watch refresh is independent of the phone battery refresh gate.
            if phone == nil || phone?.deviceType == "iPhone" {
                readWatch(id: id, parentName: phone?.deviceName, force: force)
            }
        }
    }

    @discardableResult
    func writeBatteryInfo(_ id: String, _ connectType: String) -> Device? {
        guard !id.isEmpty else { return nil }
        if connectType.isEmpty { _ = run("wificonnection", ["-u", id, "true"], timeout: 4) }
        guard let info = run("ideviceinfo", [connectType, "-u", id]),
              let name = CompanionWatchParser.value("DeviceName", in: info),
              let model = CompanionWatchParser.value("ProductType", in: info),
              let type = CompanionWatchParser.value("DeviceClass", in: info),
              let battery = run("ideviceinfo", [connectType, "-u", id, "-q", "com.apple.mobile.battery"]),
              let levelText = CompanionWatchParser.value("BatteryCurrentCapacity", in: battery),
              let level = Int(levelText), (0...100).contains(level),
              let charging = CompanionWatchParser.boolean(CompanionWatchParser.value("BatteryIsCharging", in: battery)) else { return nil }
        let device = Device(deviceID: id, deviceType: type, deviceName: name, deviceModel: model,
            batteryLevel: level, isCharging: charging ? 1 : 0, lastUpdate: Date().timeIntervalSince1970)
        AirBatteryModel.updateDevice(device)
        return device
    }

    private func readWatch(id: String, parentName: String?, force: Bool) {
        let now = Date().timeIntervalSince1970
        guard CompanionWatchPolicy.shouldPoll(now: now, lastAttempt: lastWatchAttempt[id],
            succeeded: watchSucceeded[id] ?? false, interval: Double(max(1, updateInterval) * 60), force: force) else { return }
        lastWatchAttempt[id] = now
        let parent = parentName ?? "iPhone"
        var devices: [Device] = []
        // One bounded retry handles a temporarily unavailable companion service.
        for _ in 0..<2 {
            if let output = run("comptest", [id], timeout: 12) {
                devices = CompanionWatchParser.devices(in: output, parent: parent, now: Date().timeIntervalSince1970)
                if !devices.isEmpty { break }
            }
        }
        watchSucceeded[id] = !devices.isEmpty
        guard !devices.isEmpty else {
            NSLog("[AirBattery] Watch read unavailable; retaining the previous timestamped reading")
            return
        }
        var changed = false
        for device in devices {
            let previous = AirBatteryModel.getByID(device.deviceID)
            if previous?.batteryLevel != device.batteryLevel || previous?.isCharging != device.isCharging ||
                now - (previous?.lastUpdate ?? 0) > 600 { changed = true }
            watchCache[device.deviceID] = device
            AirBatteryModel.updateDevice(device)
        }
        let retained = watchCache.values.filter { CompanionWatchPolicy.isRetained($0, now: now) }
        if let data = try? JSONEncoder().encode(Array(retained)) {
            try? FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: cacheURL, options: .atomic)
        }
        if changed { DispatchQueue.main.async { WidgetCenter.shared.reloadAllTimelines() } }
    }
}

// Each paired watch has its own block. Never combine an ID from one watch with
// battery fields belonging to another watch, or accept incomplete/error output.
enum CompanionWatchParser {
    static func value(_ key: String, in text: String) -> String? {
        let prefix = key + ":"
        return text.components(separatedBy: .newlines).lazy
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { $0.hasPrefix(prefix) })
            .map { String($0.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces) }
    }
    static func boolean(_ value: String?) -> Bool? {
        switch value?.lowercased() { case "true", "1": return true; case "false", "0": return false; default: return nil }
    }
    static func devices(in text: String, parent: String, now: TimeInterval) -> [Device] {
        text.components(separatedBy: "Checking watch ").dropFirst().compactMap { block in
            guard let id = block.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespaces), !id.isEmpty,
                  let name = value("DeviceName", in: block), !name.isEmpty,
                  let model = value("ProductType", in: block),
                  let raw = value("BatteryCurrentCapacity", in: block), let level = Int(raw), (0...100).contains(level),
                  let charging = boolean(value("BatteryIsCharging", in: block)) else { return nil }
            return Device(deviceID: id, deviceType: "Watch", deviceName: name, deviceModel: model,
                batteryLevel: level, isCharging: charging ? 1 : 0, parentName: parent, lastUpdate: now)
        }
    }
}

enum CompanionWatchPolicy {
    static let retention: TimeInterval = 6 * 60 * 60
    static func isRetained(_ device: Device, now: TimeInterval) -> Bool {
        device.lastUpdate <= now + 60 && now - device.lastUpdate < retention
    }
    static func shouldPoll(now: TimeInterval, lastAttempt: TimeInterval?, succeeded: Bool, interval: TimeInterval, force: Bool) -> Bool {
        force || lastAttempt == nil || now - lastAttempt! >= (succeeded ? interval : 15)
    }
}
