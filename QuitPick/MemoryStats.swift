import Foundation

struct MemorySnapshot: Equatable {
    var usedBytes: UInt64?
    var totalBytes: UInt64?
    var pressure: PressureLevel
}

@MainActor
protocol MemoryReading {
    func footprint(pid: Int32) -> UInt64?
    func systemSnapshot() -> MemorySnapshot
}

@MainActor
struct LiveMemoryProbe: MemoryReading {
    func footprint(pid: Int32) -> UInt64? {
        var bytes: UInt64 = 0
        guard qp_physical_footprint(pid, &bytes) == 0, bytes > 0 else { return nil }
        return bytes
    }

    func systemSnapshot() -> MemorySnapshot {
        var used: UInt64 = 0
        var total: UInt64 = 0
        let pressure = PressureLevel(sysctlValue: qp_pressure_level())
        guard qp_memory_counts(&used, &total) == 0, total > 0 else {
            return MemorySnapshot(usedBytes: nil, totalBytes: nil, pressure: pressure)
        }
        // Clamp so a compressed-memory accounting quirk cannot draw "17 GB of 16 GB".
        return MemorySnapshot(
            usedBytes: min(used, total),
            totalBytes: total,
            pressure: pressure
        )
    }
}
