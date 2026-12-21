import CoreGraphics
import Foundation
import IOKit

// Reads and writes monitor brightness over DDC/CI using macOS's private display interfaces.
actor DDC {
    func readBrightness(for displayID: CGDirectDisplayID) throws -> BrightnessLevel {
        let transport = try DDCTransport(displayID)
        return try transport.readBrightness()
    }

    func writeBrightness(_ rawValue: UInt16, to displayID: CGDirectDisplayID) throws {
        let transport = try DDCTransport(displayID)
        try transport.writeBrightness(rawValue)
    }
}

nonisolated struct BrightnessLevel: Sendable {
    let current: UInt16
    let maximum: UInt16

    var percent: Int {
        Int((100 * Double(current) / Double(maximum)).rounded())
    }

    func rawValue(for percent: Int) -> UInt16 {
        UInt16((Double(percent) * Double(maximum) / 100).rounded())
    }
}

private nonisolated struct DDCTransport {
    let service: CFTypeRef
    let chipAddress: UInt32
    static let luminanceCode: UInt8 = 0x10
    static let hostAddress: UInt32 = 0x51
    static let monitorAddress: UInt8 = 0x6E

    init(_ displayID: CGDirectDisplayID) throws {
        let proxy = Self.copyExternalProxy(for: displayID)
        guard let proxy else { throw DDCError.unavailable }
        defer { IOObjectRelease(proxy) }
        let service = IOAVServiceCreateWithService(nil, proxy)
        guard let service else { throw DDCError.unavailable }
        self.service = service
        self.chipAddress = Self.chipAddress(for: proxy)
    }

    func readBrightness() throws -> BrightnessLevel {
        let request: [UInt8] = [0x82, 0x01, Self.luminanceCode]
        let packet = request + [request.reduce(Self.monitorAddress, ^)]
        // Monitors differ in which register offset they answer on.
        for offset in [Self.hostAddress, 0, Self.hostAddress] {
            let level = try readBrightnessReply(packet, offset: offset)
            if let level { return level }
        }
        throw DDCError.read
    }

    private func readBrightnessReply(_ packet: [UInt8], offset: UInt32) throws -> BrightnessLevel? {
        guard send(packet) else { return nil }
        usleep(50_000)
        guard let reply = receive(offset: offset), Self.isBrightnessReply(reply) else { return nil }
        let maximum = Self.decode(reply[6], reply[7])
        let current = Self.decode(reply[8], reply[9])
        guard (reply[3] == 0), (maximum > 0), (current <= maximum) else { throw DDCError.read }
        return BrightnessLevel(current: current, maximum: maximum)
    }

    func writeBrightness(_ rawValue: UInt16) throws {
        let high = UInt8(rawValue >> 8)
        let low = UInt8(rawValue & 0xFF)
        let request = [0x84, 0x03, Self.luminanceCode, high, low]
        let checksum = request.reduce(Self.monitorAddress ^ UInt8(Self.hostAddress), ^)
        guard send(request + [checksum]) else { throw DDCError.write }
        usleep(50_000)
    }

    private func send(_ packet: [UInt8]) -> Bool {
        var bytes = packet
        var sent = false
        // Some monitors drop the first packet on an idle connection.
        for _ in 0..<2 {
            usleep(10_000)
            let result = bytes.withUnsafeMutableBytes { buffer in
                guard let address = buffer.baseAddress else { return kIOReturnBadArgument }
                return IOAVServiceWriteI2C(
                    service, chipAddress, Self.hostAddress, address, UInt32(buffer.count)
                )
            }
            sent = sent || (result == kIOReturnSuccess)
        }
        return sent
    }

    private func receive(offset: UInt32) -> [UInt8]? {
        var bytes = [UInt8](repeating: 0, count: 12)
        let result = bytes.withUnsafeMutableBytes { buffer in
            guard let address = buffer.baseAddress else { return kIOReturnBadArgument }
            return IOAVServiceReadI2C(service, chipAddress, offset, address, UInt32(buffer.count))
        }
        return (result == kIOReturnSuccess) ? bytes : nil
    }

    private static func isBrightnessReply(_ reply: [UInt8]) -> Bool {
        let hasExpectedHeader = (reply[0] == monitorAddress) && (reply[1] == 0x88)
        let isLuminanceReply = (reply[2] == 0x02) && (reply[4] == luminanceCode)
        guard hasExpectedHeader, isLuminanceReply else { return false }

        let checksum = reply.prefix(11).reduce(0x50, ^)
        return checksum == 0
    }

    private static func decode(_ high: UInt8, _ low: UInt8) -> UInt16 {
        (UInt16(high) << 8) | UInt16(low)
    }

    private static func copyExternalProxy(for displayID: CGDirectDisplayID) -> io_service_t? {
        let info = CoreDisplay_DisplayCreateInfoDictionary(displayID) as? [String: Any]
        guard let path = info?["IODisplayLocation"] as? String else { return nil }
        let framebuffer = IORegistryEntryCopyFromPath(kIOMainPortDefault, path as CFString)
        guard framebuffer != 0 else { return nil }
        defer { IOObjectRelease(framebuffer) }
        var iterator: io_iterator_t = 0
        let root = IORegistryGetRootEntry(kIOMainPortDefault)
        let flags = IOOptionBits(kIORegistryIterateRecursively)
        let result = IORegistryEntryCreateIterator(root, kIOServicePlane, flags, &iterator)
        IOObjectRelease(root)
        guard result == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        return copyProxy(after: framebuffer, in: iterator)
    }

    // The display's DCP proxy follows its framebuffer in IOService traversal order.
    private static func copyProxy(
        after framebuffer: io_service_t, in iterator: io_iterator_t
    ) -> io_service_t? {
        var hasFoundFramebuffer = false
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            if IOObjectConformsTo(entry, "IOMobileFramebuffer") != 0 {
                let isNextFramebuffer = hasFoundFramebuffer
                hasFoundFramebuffer = IOObjectIsEqualTo(entry, framebuffer) != 0
                IOObjectRelease(entry)
                if isNextFramebuffer {
                    return nil
                }
            } else if hasFoundFramebuffer && isExternalProxy(entry) {
                return entry
            } else {
                IOObjectRelease(entry)
            }
        }
        return nil
    }

    private static func isExternalProxy(_ entry: io_service_t) -> Bool {
        guard IOObjectConformsTo(entry, "DCPAVServiceProxy") != 0 else { return false }
        let flags = IOOptionBits(kIORegistryIterateRecursively)
        let key = "Location" as CFString
        let location = IORegistryEntrySearchCFProperty(entry, kIOServicePlane, key, nil, flags)
        return (location as? String) == "External"
    }

    private static func chipAddress(for proxy: io_service_t) -> UInt32 {
        var parent: io_registry_entry_t = 0
        let result = IORegistryEntryGetParentEntry(proxy, kIOServicePlane, &parent)
        guard result == KERN_SUCCESS else { return 0x37 }
        defer { IOObjectRelease(parent) }
        let key = "EPICProviderClass" as CFString
        let provider = IORegistryEntryCreateCFProperty(parent, key, nil, 0)?.takeRetainedValue()
        let providerName = provider as? String
        return (providerName == "AppleDCPMCDP29XX") ? 0xB7 : 0x37
    }

    private nonisolated enum DDCError: LocalizedError {
        case unavailable, read, write

        var errorDescription: String? {
            switch self {
            case .unavailable: "DDC/CI is unavailable for this monitor."
            case .read: "The monitor didn’t report its brightness."
            case .write: "The monitor didn’t accept the brightness change."
            }
        }
    }
}
