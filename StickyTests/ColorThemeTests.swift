import XCTest
import SwiftUI
@testable import Sticky

/// Colour sets: notes saved before sets existed must open and save exactly as
/// before, and every colour of every set must keep its text readable.
final class ColorThemeTests: XCTestCase {
    private func decode(_ json: String) throws -> StickyColorTheme {
        try JSONDecoder().decode(StickyColorTheme.self, from: Data(json.utf8))
    }

    private func encode(_ theme: StickyColorTheme) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return String(decoding: try encoder.encode(theme), as: UTF8.self)
    }

    // MARK: - Saved format

    func testNotesSavedBeforeSetsOpenAsPastel() throws {
        XCTAssertEqual(try decode(#"{"preset":{"_0":"yellow"}}"#), .preset(.yellow, set: .pastel))
        XCTAssertEqual(try decode(#"{"preset":{"_0":"purple"}}"#), .preset(.purple))
        XCTAssertEqual(try decode(##"{"custom":{"_0":"#FF8800"}}"##), .custom("#FF8800"))
    }

    func testPastelAndCustomSaveExactlyAsBefore() throws {
        XCTAssertEqual(try encode(.preset(.yellow)), #"{"preset":{"_0":"yellow"}}"#)
        XCTAssertEqual(try encode(.custom("#FF8800")), ##"{"custom":{"_0":"#FF8800"}}"##)
    }

    func testOtherSetsAddOneKeyAndRoundTrip() throws {
        XCTAssertEqual(try encode(.preset(.green, set: .classic)), #"{"preset":{"_0":"green","set":"classic"}}"#)
        for set in NoteColorSet.allCases {
            for color in PresetColor.allCases {
                let theme = StickyColorTheme.preset(color, set: set)
                XCTAssertEqual(try decode(try encode(theme)), theme)
            }
        }
    }

    func testUnknownSetShowsAsPastel() throws {
        XCTAssertEqual(try decode(#"{"preset":{"_0":"blue","set":"neon"}}"#), .preset(.blue))
    }

    func testNeitherPresetNorCustomIsRejected() {
        XCTAssertThrowsError(try decode(#"{"other":{"_0":"blue"}}"#))
        XCTAssertThrowsError(try decode(#"{"preset":{"_0":"teal"}}"#))
    }

    func testNoteWithASetSurvivesTheNotesFile() throws {
        let note = StickyNote(title: "Groceries", colorTheme: .preset(.orange, set: .earth))
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(StickyFileFormat(stickies: [note]))

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let loaded = try decoder.decode(StickyFileFormat.self, from: data)
        XCTAssertEqual(loaded.stickies.first?.colorTheme, .preset(.orange, set: .earth))
    }

    // MARK: - Sets

    func testPastelIsTheOriginalSix() {
        for color in PresetColor.allCases {
            XCTAssertEqual(color.lightBackground(in: .pastel), color.lightBackground)
            XCTAssertEqual(color.darkBackground(in: .pastel), color.darkBackground)
            XCTAssertEqual(color.headerLight(in: .pastel), color.headerLight)
            XCTAssertEqual(color.headerDark(in: .pastel), color.headerDark)
        }
    }

    func testEverySetHasSixDifferentColours() {
        for set in NoteColorSet.allCases {
            for scheme in [ColorScheme.light, .dark] {
                let colours = Set(PresetColor.allCases.map { rgb($0.background(in: set, for: scheme)) })
                XCTAssertEqual(colours.count, 6, "\(set) \(scheme)")
            }
        }
    }

    func testNames() {
        XCTAssertEqual(PresetColor.yellow.displayName(in: .pastel), "Yellow")
        XCTAssertEqual(PresetColor.yellow.displayName(in: .classic), "Yellow")
        XCTAssertEqual(PresetColor.allCases.map { $0.displayName(in: .earth) },
                       ["Sand", "Clay", "Sage", "Slate", "Heather", "Terracotta"])
        XCTAssertEqual(StickyColorTheme.preset(.blue, set: .earth).displayName, "Slate")
        XCTAssertEqual(NoteColorSet.allCases.map(\.displayName), ["Pastel", "Classic", "Paper", "Earth"])
    }

    func testMovingToAnotherSetKeepsTheSlot() {
        let theme = StickyColorTheme.preset(.pink)
        XCTAssertEqual(theme.colorSet, .pastel)
        XCTAssertEqual(theme.moved(to: .paper), .preset(.pink, set: .paper))
        XCTAssertEqual(theme.moved(to: .paper).colorSet, .paper)

        let custom = StickyColorTheme.custom("#336699")
        XCTAssertNil(custom.colorSet)
        XCTAssertEqual(custom.moved(to: .classic), custom)
    }

    // MARK: - Readable text

    func testTaskTextIsReadableOnEveryColour() {
        for set in NoteColorSet.allCases {
            for color in PresetColor.allCases {
                for scheme in [ColorScheme.light, .dark] {
                    let theme = StickyColorTheme.preset(color, set: set)
                    let background = rgb(theme.backgroundColor(for: scheme))
                    let text = blended(theme.textColor(for: scheme), over: background)
                    let ratio = contrast(text, background)
                    XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(set) \(color) \(scheme): \(ratio)")
                }
            }
        }
    }

    // MARK: - Colour maths (WCAG contrast)

    private struct RGB: Hashable { var r, g, b: Double }

    private func components(_ color: Color) -> (rgb: RGB, alpha: Double) {
        let c = NSColor(color).usingColorSpace(.sRGB)!
        return (RGB(r: Double(c.redComponent), g: Double(c.greenComponent), b: Double(c.blueComponent)),
                Double(c.alphaComponent))
    }

    private func rgb(_ color: Color) -> RGB { components(color).rgb }

    private func blended(_ color: Color, over background: RGB) -> RGB {
        let (fg, a) = components(color)
        return RGB(r: fg.r * a + background.r * (1 - a),
                   g: fg.g * a + background.g * (1 - a),
                   b: fg.b * a + background.b * (1 - a))
    }

    private func luminance(_ c: RGB) -> Double {
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b)
    }

    private func contrast(_ a: RGB, _ b: RGB) -> Double {
        let (la, lb) = (luminance(a), luminance(b))
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }
}
