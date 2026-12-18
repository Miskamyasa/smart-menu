import Foundation

/// A pure-Swift view of the AppleSmartBattery registry data, decoupled from
/// IOKit so the display formatting can be unit-tested without hardware.
struct BatterySnapshot: Equatable {
    var cycleCount: UInt64
    var temperatureCentiCelsius: Int    // 1/100 °C, as reported by the SMC
    var currentCapacity: Int            // mAh
    var maxCapacity: Int                // mAh, full-charge capacity
    var designCapacity: Int             // mAh, factory capacity
    var chargingWatts: Double
}

enum BatteryInfo {
    static func fields(from snapshot: BatterySnapshot) -> [SMARTField] {
        let charge = fraction(snapshot.currentCapacity, of: snapshot.maxCapacity)
        let health = fraction(snapshot.maxCapacity, of: snapshot.designCapacity)
        return [
            SMARTField(label: "Battery Health", value: percent(health), fraction: health),
            SMARTField(label: "Charge Percentage", value: percent(charge), fraction: charge),
//            SMARTField(label: "Battery Charge", value: "\(DiskInfo.grouped(UInt64(snapshot.currentCapacity))) mAh"),
            SMARTField(label: "Charging With", value: String(format: "%.1f W", snapshot.chargingWatts)),
            SMARTField(label: "Charge Cycles", value: DiskInfo.grouped(snapshot.cycleCount)),
            SMARTField(label: "Temperature",
                       value: "\(String(format: "%.1f", Double(snapshot.temperatureCentiCelsius) / 100)) Celsius"),
        ]
    }

    static func fraction(_ part: Int, of whole: Int) -> Double {
        guard whole > 0 else { return 0 }
        return min(1, Double(part) / Double(whole))
    }

    static func percent(_ fraction: Double) -> String {
        String(format: "%.1f%%", fraction * 100)
    }
}
