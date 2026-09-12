import SwiftUI
import AppKit

/// Two tanks that fill bottom-up: memory usage on the left, battery charge on
/// the right. The battery tank is dropped on Macs without a battery.
struct MenuBarTanks: View {
    var memoryFraction: Double
    var batteryFraction: Double?

    var body: some View {
        HStack(spacing: 2) {
            tank(fraction: memoryFraction)
            if let batteryFraction {
                tank(fraction: batteryFraction)
            }
        }
        .foregroundStyle(.primary)
        .accessibilityLabel(accessibilityLabel)
    }

    /// The outline is inset with `strokeBorder` so the stroke is not clipped at
    /// the tank edges, which made the corners look uneven.
    private func tank(fraction: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 2.5)
                .strokeBorder(lineWidth: 1.25)
            GeometryReader { geometry in
                RoundedRectangle(cornerRadius: 1)
                    .frame(height: geometry.size.height * fraction)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .padding(2.5)
        }
        .frame(width: 8)
    }

    private var accessibilityLabel: String {
        let memory = "Memory usage \(Int((memoryFraction * 100).rounded())) percent"
        guard let batteryFraction else { return memory }
        return memory + ", battery \(Int((batteryFraction * 100).rounded())) percent"
    }
}

/// A flat horizontal bar for inside the panel — no battery chrome,
/// just a track and a fill.
struct UsageBar: View {
    var fraction: Double
    var fill: Color = .primary

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(fill)
                    .frame(width: max(4, geometry.size.width * fraction))
            }
        }
        .frame(height: 6)
    }
}

/// The memory bar adds the pressure color cue on top of `UsageBar`.
struct MemoryUsageBar: View {
    var fraction: Double

    var body: some View {
        UsageBar(fraction: fraction, fill: memoryPressureColor(for: fraction))
    }
}

/// `MenuBarExtra` only renders `Text`/`Image` labels reliably — a raw SwiftUI
/// shape comes out blank. So we rasterize the gauge to a template `NSImage`,
/// which the menu bar tints to match its appearance (Light/Dark) automatically.
@MainActor
enum MenuBarGauge {
    static func image(memoryFraction: Double, batteryFraction: Double?) -> NSImage {
        let renderer = ImageRenderer(content:
            MenuBarTanks(memoryFraction: memoryFraction, batteryFraction: batteryFraction)
                .frame(width: batteryFraction == nil ? 8 : 18, height: 15)
        )
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        guard let image = renderer.nsImage else { return NSImage() }
        image.isTemplate = true
        return image
    }
}
