import Foundation

public enum PressureLevel: Equatable, Sendable {
    case normal
    case warning
    case critical
    case unknown

    /// Maps `kern.memorystatus_vm_pressure_level`.
    ///
    /// xnu reports 0x1 normal, 0x2 warning, 0x4 urgent, and 0x8 critical.
    /// A value of 0 is treated as normal. Urgent and critical are both shown
    /// as critical, because both mean the machine is short on RAM.
    public init(sysctlValue: Int32) {
        if sysctlValue < 0 {
            self = .unknown
            return
        }
        if sysctlValue == 0 || sysctlValue == 0x1 {
            self = .normal
            return
        }
        if sysctlValue & 0x4 != 0 || sysctlValue & 0x8 != 0 {
            self = .critical
            return
        }
        if sysctlValue & 0x2 != 0 {
            self = .warning
            return
        }
        self = .unknown
    }
}
