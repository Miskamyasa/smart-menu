import SwiftUI

@main
struct SmartMenuApp: App {
    @StateObject private var memory = MemoryMonitor()
    @StateObject private var battery = BatteryMonitor()

    var body: some Scene {
        MenuBarExtra {
            SmartStatusView(memory: memory, battery: battery)
        } label: {
            Image(nsImage: MenuBarGauge.image(memoryFraction: memory.usedFraction,
                                              batteryFraction: battery.chargeFraction))
        }
        .menuBarExtraStyle(.window)
    }
}
