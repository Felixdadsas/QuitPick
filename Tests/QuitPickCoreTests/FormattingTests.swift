import XCTest
@testable import QuitPickCore

final class FormattingTests: XCTestCase {
    private let locale = Locale(identifier: "en_US_POSIX")

    func testMemoryLabelsUseBinaryUnits() {
        XCTAssertEqual(ByteFormatting.memoryString(0, locale: locale), "0 MB")
        XCTAssertEqual(ByteFormatting.memoryString(1_048_576, locale: locale), "1.0 MB")
        XCTAssertEqual(ByteFormatting.memoryString(640 * 1_048_576, locale: locale), "640 MB")
        XCTAssertEqual(ByteFormatting.memoryString(1_610_612_736, locale: locale), "1.5 GB")
        XCTAssertEqual(ByteFormatting.memoryString(10 * 1_073_741_824, locale: locale), "10 GB")
    }

    func testPressureMappingFollowsTheKernelLevels() {
        XCTAssertEqual(PressureLevel(sysctlValue: -1), .unknown)
        XCTAssertEqual(PressureLevel(sysctlValue: 0), .normal)
        XCTAssertEqual(PressureLevel(sysctlValue: 0x1), .normal)
        XCTAssertEqual(PressureLevel(sysctlValue: 0x2), .warning)
        XCTAssertEqual(PressureLevel(sysctlValue: 0x4), .critical)
        XCTAssertEqual(PressureLevel(sysctlValue: 0x8), .critical)
        XCTAssertEqual(PressureLevel(sysctlValue: 0x2 | 0x4), .critical)
        XCTAssertEqual(PressureLevel(sysctlValue: 0x10), .unknown)
    }
}
