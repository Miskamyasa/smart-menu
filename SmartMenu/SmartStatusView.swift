import SwiftUI

@MainActor
final class SmartStatusModel: ObservableObject {
    @Published private(set) var fields: [SMARTField] = []
    @Published private(set) var errorMessage: String?

    func refresh() {
        do {
            fields = try DiskService.read()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct SmartStatusView: View {
    @ObservedObject var memory: MemoryMonitor
    @ObservedObject var battery: BatteryMonitor
    @StateObject private var model = SmartStatusModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Divider()

            VStack(alignment: .leading, spacing: 18) {
                memorySection
                    .padding(.horizontal, 14)
                diskSection
                batterySection
            }
            .padding(.vertical, 14)

            Divider()

            footer
        }
        .frame(width: 380)
        // No fixed color scheme: semantic colors and materials throughout
        // follow the system Light/Dark appearance (and accent) automatically.
        .task { refreshAll() }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "gauge.with.dots.needle.bottom.50percent")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.tint)
            Text("Smart Menu")
                .font(.headline)
            Spacer()
            if let version = Self.appVersion {
                Text("v\(version)")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    /// `MARKETING_VERSION` from the build settings, via the generated Info.plist.
    private static let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

    // MARK: - Memory

    private var memorySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Memory")

            HStack(alignment: .firstTextBaseline) {
                Text("\(memory.percent)%")
                    .font(.title3.weight(.semibold).monospacedDigit())
                Spacer()
                Text("\(memory.usedDescription) of \(memory.totalDescription)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            MemoryUsageBar(fraction: memory.usedFraction)

            HStack(alignment: .firstTextBaseline) {
                Text("Swap Used")
                    .font(.callout)
                Spacer(minLength: 16)
                Text(memory.swapUsedDescription)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Battery

    /// Hidden on Macs without an internal battery (for example, desktop models).
    @ViewBuilder
    private var batterySection: some View {
        if let snapshot = battery.snapshot {
            VStack(alignment: .leading, spacing: 8) {
                sectionHeader("Battery")
                    .padding(.horizontal, 14)
                FieldRows(fields: BatteryInfo.fields(from: snapshot))
            }
        }
    }

    // MARK: - Disk

    private var diskSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Disk")
                .padding(.horizontal, 14)
            diskContent
        }
    }

    @ViewBuilder
    private var diskContent: some View {
        if let errorMessage = model.errorMessage {
            Label {
                Text(errorMessage)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
            .font(.callout)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal, 14)
        } else {
            FieldRows(fields: model.fields)
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Button { refreshAll() } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }

            Spacer()

            Button { NSApplication.shared.terminate(nil) } label: {
                Label("Quit", systemImage: "power")
            }
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func refreshAll() {
        model.refresh()
        battery.refresh()
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.caption2.weight(.semibold))
            .tracking(0.6)
            .foregroundStyle(.secondary)
    }
}

private struct FieldRows: View {
    let fields: [SMARTField]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(fields.enumerated()), id: \.element.id) { index, field in
                SmartFieldRow(field: field)
                    .background(index.isMultiple(of: 2) ? Color.clear : Color.primary.opacity(0.04))
            }
        }
    }
}

private struct SmartFieldRow: View {
    let field: SMARTField

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(field.label)
                    .font(.callout)
                Spacer(minLength: 16)
                Text(field.value)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
            }
            if let fraction = field.fraction {
                UsageBar(fraction: fraction)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }
}
