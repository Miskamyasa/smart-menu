import Foundation
import IOKit
import SwiftUI

/// Samples the battery on a timer so the menu bar gauge and the panel share
/// one source. `snapshot` is nil on Macs without an internal battery.
@MainActor
final class BatteryMonitor: ObservableObject {
    @Published private(set) var snapshot: BatterySnapshot?

    private var timer: Timer?

    /// Charge level for the menu bar gauge; nil hides the battery bar.
    var chargeFraction: Double? {
        guard let snapshot else { return nil }
        return BatteryInfo.fraction(snapshot.currentCapacity, of: snapshot.maxCapacity)
    }

    init() {
        start()
    }

    func start() {
        guard timer == nil else { return }
        refresh()
        // Charge moves slowly, so a minute between samples is enough.
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        snapshot = BatteryService.read()
    }
}

/// Reads the AppleSmartBattery service via IOKit — no external tools required.
/// Returns nil on Macs without a battery, so the panel hides the section.
enum BatteryService {
    static func read() -> BatterySnapshot? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }

        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = properties?.takeRetainedValue() as? [String: Any]
        else { return nil }

        // Desktop Macs publish the service with zero capacities.
        guard let designCapacity = dict["DesignCapacity"] as? Int, designCapacity > 0,
              let currentCapacity = dict["AppleRawCurrentCapacity"] as? Int,
              let maxCapacity = dict["AppleRawMaxCapacity"] as? Int
        else { return nil }

        return BatterySnapshot(
            cycleCount: UInt64(dict["CycleCount"] as? Int ?? 0),
            temperatureCentiCelsius: dict["VirtualTemperature"] as? Int ?? dict["Temperature"] as? Int ?? 0,
            currentCapacity: currentCapacity,
            maxCapacity: maxCapacity,
            designCapacity: designCapacity,
            chargingWatts: chargingWatts(dict)
        )
    }

    /// Instant amperage (mA) times battery voltage (mV) gives the power that
    /// actually flows into the pack; the adapter rating overstates it.
    private static func chargingWatts(_ dict: [String: Any]) -> Double {
        guard let amperage = dict["InstantAmperage"] as? Int,
              let voltage = dict["Voltage"] as? Int
        else { return 0 }
        return Double(abs(amperage)) * Double(voltage) / 1_000_000
    }
}
