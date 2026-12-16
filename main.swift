import Foundation
import IOBluetooth
import IOKit

setlinebuf(stdout)
let args = CommandLine.arguments

if args.count == 2 && args[1] == "--list" {
    var iterator: io_iterator_t = 0
    IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOUSBHostDevice"), &iterator)
    var seen = Set<String>()
    while case let service = IOIteratorNext(iterator), service != 0 {
        defer { IOObjectRelease(service) }
        let value = { (key: String) in
            IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue()
        }
        guard let v = value("idVendor") as? Int, let p = value("idProduct") as? Int else { continue }
        let id = String(format: "%04x:%04x", v, p)
        if seen.insert(id).inserted { print("usb", id, value("USB Product Name") as? String ?? "") }
    }
    for case let device as IOBluetoothDevice in IOBluetoothDevice.pairedDevices() ?? []
    where device.deviceClassMajor == kBluetoothDeviceClassMajorPeripheral {
        let address = device.addressString.uppercased().replacingOccurrences(of: "-", with: ":")
        print("bt", address, device.nameOrAddress ?? "", device.isConnected() ? "(connected)" : "")
    }
    exit(0)
}

let address = args[1]
let ids = args[2].split(separator: ":").map { Int($0, radix: 16)! }
let vendor = ids[0]
let product = ids[1]
let device = IOBluetoothDevice(addressString: address)!
let stamp = DateFormatter()
stamp.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"

func log(_ text: String) { print(stamp.string(from: Date()), text) }
func hex(_ code: IOReturn) -> String { String(format: "0x%x", code) }

func matching(_ cls: String, _ props: [String: Any]) -> NSMutableDictionary {
    let dict = IOServiceMatching(cls) as NSMutableDictionary
    dict.addEntries(from: props)
    return dict
}

func usb() -> NSMutableDictionary {
    matching("IOUSBHostDevice", ["idVendor": vendor, "idProduct": product])
}

func exists(_ dict: NSMutableDictionary) -> Bool {
    let service = IOServiceGetMatchingService(kIOMainPortDefault, dict)
    IOObjectRelease(service)
    return service != 0
}

func hid() -> Bool {
    exists(matching("AppleMultitouchDevice", [kIOPropertyMatchKey: ["SerialNumber": address]]))
}

final class Follow: NSObject, IOBluetoothDevicePairDelegate {
    var want = false
    var since = Date()
    var next = Date()
    var pair: IOBluetoothDevicePair?
    var check: Timer?
    var gap: TimeInterval { Date().timeIntervalSince(since) > 60 ? 30 : 2 }

    func sync() {
        check?.invalidate()
        guard exists(usb()) else {
            check = Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { _ in self.release() }
            return
        }
        guard !want else { return }
        want = true
        since = Date()
        next = since
        log("active")
        tick()
    }

    func release() {
        guard !exists(usb()) else { return }
        want = false
        pair?.stop()
        pair = nil
        guard device.isPaired() || device.isConnected() else { return log("inactive") }
        let start = Date()
        device.closeConnection()
        device.perform(Selector(("remove")))
        log(String(format: "inactive, released in %.2f s", Date().timeIntervalSince(start)))
    }

    func tick() {
        guard want else { return }
        let elapsed = Date().timeIntervalSince(since)
        if hid() {
            want = false
            pair = nil
            return log(String(format: "trackpad ready in %.2f s", elapsed))
        }
        guard Date() >= next else { return }
        if let stuck = pair {
            stuck.stop()
            pair = nil
            log("pairing timed out")
        }
        if device.isPaired() {
            device.perform(Selector(("remove")))
            next = Date() + 3
            return log("removed stale pairing")
        }
        let attempt = IOBluetoothDevicePair(device: device)!
        attempt.delegate = self
        pair = attempt
        let result = attempt.start()
        log("pairing \(hex(result))")
        next = Date() + 15
        if result != kIOReturnSuccess {
            pair = nil
            next = Date() + gap
        }
    }

    func devicePairingUserConfirmationRequest(_ sender: Any!, numericValue: BluetoothNumericValue) {
        log("confirming \(numericValue)")
        pair?.replyUserConfirmation(true)
    }

    func devicePairingFinished(_ sender: Any!, error: IOReturn) {
        guard want, (sender as AnyObject) === pair else { return }
        pair = nil
        log("paired \(hex(error))")
        if error == kIOReturnSuccess && !device.isConnected() {
            log("connect \(hex(device.openConnection()))")
        }
        next = Date() + (error == kIOReturnSuccess ? 10 : gap)
    }
}

func drain(_ iterator: io_iterator_t) {
    while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
}

let follow = Follow()
let port = IONotificationPortCreate(kIOMainPortDefault)!
CFRunLoopAddSource(
    CFRunLoopGetMain(), IONotificationPortGetRunLoopSource(port).takeUnretainedValue(), .defaultMode)
for type in [kIOFirstMatchNotification, kIOTerminatedNotification] {
    var iterator: io_iterator_t = 0
    IOServiceAddMatchingNotification(port, type, usb(), { _, it in
        drain(it)
        follow.sync()
    }, nil, &iterator)
    drain(iterator)
}
Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in follow.tick() }
log("start \(address) usb \(args[2])")
follow.sync()
RunLoop.main.run()
