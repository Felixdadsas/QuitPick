import Foundation

public enum ByteFormatting {
    /// A short memory label such as "640 MB" or "1.5 GB".
    /// Units are binary (1,024). GB and MB are left in Latin, which is how
    /// Activity Monitor labels them in Chinese as well.
    public static func memoryString(_ bytes: UInt64, locale: Locale = .current) -> String {
        let megabytes = Double(bytes) / 1_048_576
        let value: Double
        let unit: String
        if megabytes >= 1024 {
            value = megabytes / 1024
            unit = "GB"
        } else {
            value = megabytes
            unit = "MB"
        }

        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.roundingMode = .halfUp
        if value > 0 && value < 10 {
            formatter.minimumFractionDigits = 1
            formatter.maximumFractionDigits = 1
        } else {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
        }
        let number = formatter.string(from: NSNumber(value: value)) ?? "0"
        return "\(number) \(unit)"
    }
}
