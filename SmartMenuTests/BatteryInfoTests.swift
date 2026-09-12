import XCTest

final class BatteryInfoTests: XCTestCase {
    private let sample = BatterySnapshot(
        cycleCount: 185,
        temperatureCentiCelsius: 3389,
        currentCapacity: 7474,
        maxCapacity: 7556,
        designCapacity: 8694,
        chargingWatts: 0
    )

    func testExposesExpectedLabels() {
        let labels = BatteryInfo.fields(from: sample).map(\.label)
        XCTAssertEqual(labels, [
            "Charge Cycles", "Temperature", "Battery Charge",
            "Charge Percentage", "Battery Health", "Charging With",
        ])
    }

    func testValueFormatting() {
        let fields = BatteryInfo.fields(from: sample)
        func value(_ label: String) -> String? { fields.first { $0.label == label }?.value }

        XCTAssertEqual(value("Charge Cycles"), "185")
        XCTAssertEqual(value("Temperature"), "33.9 Celsius")
        XCTAssertEqual(value("Battery Charge"), "7,474 mAh")
        XCTAssertEqual(value("Charge Percentage"), "98.9%")  // 7474 / 7556
        XCTAssertEqual(value("Battery Health"), "86.9%")     // 7556 / 8694
        XCTAssertEqual(value("Charging With"), "0.0 W")
    }

    func testPercentRowsCarryABarFraction() {
        let fields = BatteryInfo.fields(from: sample)
        func fraction(_ label: String) -> Double? { fields.first { $0.label == label }?.fraction }

        XCTAssertEqual(fraction("Charge Percentage") ?? 0, 0.989, accuracy: 0.001)
        XCTAssertEqual(fraction("Battery Health") ?? 0, 0.869, accuracy: 0.001)
        XCTAssertNil(fraction("Charge Cycles"))
    }

    func testChargingWattsFormatting() {
        var charging = sample
        charging.chargingWatts = 61.45
        let value = BatteryInfo.fields(from: charging).first { $0.label == "Charging With" }?.value
        XCTAssertEqual(value, "61.5 W")
    }

    func testFractionClamping() {
        XCTAssertEqual(BatteryInfo.fraction(7474, of: 0), 0)
        XCTAssertEqual(BatteryInfo.fraction(100, of: 50), 1)
    }
}
