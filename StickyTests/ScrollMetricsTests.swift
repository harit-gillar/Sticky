import XCTest
@testable import Sticky

/// The task list measures its own height and scroll position. That
/// measurement drives the line under the title and the green fit button.
final class ScrollMetricsTests: XCTestCase {

    private func combine(_ values: [ScrollMetrics]) -> ScrollMetrics {
        var result = ScrollMetricsKey.defaultValue
        for value in values {
            ScrollMetricsKey.reduce(value: &result) { value }
        }
        return result
    }

    func testAnEmptyReportNeverWipesARealMeasurement() {
        let real = ScrollMetrics(contentHeight: 350, offset: 60)
        XCTAssertEqual(combine([real, ScrollMetrics()]), real)
        XCTAssertEqual(combine([ScrollMetrics(), real]), real)
        XCTAssertEqual(combine([ScrollMetrics(), real, ScrollMetrics()]), real)
    }

    func testTheLatestRealMeasurementWins() {
        let first = ScrollMetrics(contentHeight: 350, offset: 0)
        let second = ScrollMetrics(contentHeight: 350, offset: 60)
        XCTAssertEqual(combine([first, second]), second)
    }

    func testNothingMeasuredStaysEmpty() {
        XCTAssertEqual(combine([ScrollMetrics(), ScrollMetrics()]), ScrollMetrics())
    }
}
