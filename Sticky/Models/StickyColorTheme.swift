import SwiftUI

/// A named family of six note colours. Pastel is the original six, so a note
/// saved before sets existed is a Pastel note.
enum NoteColorSet: String, Codable, CaseIterable, Identifiable {
    case pastel, classic, paper, earth

    var id: String { rawValue }

    var displayName: String {
        rawValue.capitalized
    }
}

/// One of the six colour slots. Each set paints the slots its own way, so a
/// note keeps its slot when it moves to another set.
enum PresetColor: String, Codable, CaseIterable, Identifiable {
    case yellow, pink, green, blue, purple, orange

    var id: String { rawValue }

    /// The Pastel name
    var displayName: String {
        rawValue.capitalized
    }

    func displayName(in set: NoteColorSet) -> String {
        guard set == .earth else { return displayName }
        switch self {
        case .yellow: return "Sand"
        case .pink:   return "Clay"
        case .green:  return "Sage"
        case .blue:   return "Slate"
        case .purple: return "Heather"
        case .orange: return "Terracotta"
        }
    }

    var lightBackground: Color {
        switch self {
        case .yellow: return Color(red: 0.99, green: 0.98, blue: 0.70)
        case .pink:   return Color(red: 1.00, green: 0.82, blue: 0.86)
        case .green:  return Color(red: 0.78, green: 0.95, blue: 0.78)
        case .blue:   return Color(red: 0.78, green: 0.88, blue: 1.00)
        case .purple: return Color(red: 0.88, green: 0.80, blue: 1.00)
        case .orange: return Color(red: 1.00, green: 0.88, blue: 0.70)
        }
    }

    var darkBackground: Color {
        switch self {
        case .yellow: return Color(red: 0.45, green: 0.43, blue: 0.20)
        case .pink:   return Color(red: 0.50, green: 0.28, blue: 0.32)
        case .green:  return Color(red: 0.25, green: 0.40, blue: 0.25)
        case .blue:   return Color(red: 0.25, green: 0.32, blue: 0.45)
        case .purple: return Color(red: 0.35, green: 0.28, blue: 0.48)
        case .orange: return Color(red: 0.48, green: 0.35, blue: 0.20)
        }
    }

    var headerLight: Color {
        switch self {
        case .yellow: return Color(red: 0.95, green: 0.93, blue: 0.55)
        case .pink:   return Color(red: 0.95, green: 0.70, blue: 0.76)
        case .green:  return Color(red: 0.65, green: 0.88, blue: 0.65)
        case .blue:   return Color(red: 0.65, green: 0.78, blue: 0.95)
        case .purple: return Color(red: 0.78, green: 0.68, blue: 0.95)
        case .orange: return Color(red: 0.95, green: 0.78, blue: 0.55)
        }
    }

    var headerDark: Color {
        switch self {
        case .yellow: return Color(red: 0.38, green: 0.36, blue: 0.15)
        case .pink:   return Color(red: 0.42, green: 0.22, blue: 0.26)
        case .green:  return Color(red: 0.20, green: 0.33, blue: 0.20)
        case .blue:   return Color(red: 0.20, green: 0.26, blue: 0.38)
        case .purple: return Color(red: 0.28, green: 0.22, blue: 0.40)
        case .orange: return Color(red: 0.40, green: 0.28, blue: 0.15)
        }
    }

    var swatchColor: Color { lightBackground }

    // MARK: - Colours per set

    /// Light and dark note backgrounds (0xRRGGBB) for every set but Pastel,
    /// whose colours are the properties above. Slot order: yellow, pink,
    /// green, blue, purple, orange.
    private static let palettes: [NoteColorSet: (light: [UInt32], dark: [UInt32])] = [
        // Paper pad colours
        .classic: (light: [0xFFEB6B, 0xFF9EBB, 0xA9E37C, 0x8CCBFF, 0xC4A8FF, 0xFFB766],
                   dark:  [0x7A6A12, 0x8A3355, 0x3C6E24, 0x1F5788, 0x563C96, 0x8A4F14]),
        // Barely tinted
        .paper:   (light: [0xFBF3DB, 0xF9E9EF, 0xEAF3EB, 0xE5F1F8, 0xEFEAF8, 0xFBEADB],
                   dark:  [0x4A3F26, 0x4A2E3A, 0x2A3D31, 0x1F3A4A, 0x3A2F49, 0x523824]),
        // Sand, clay, sage, slate, heather, terracotta
        .earth:   (light: [0xE9DCC0, 0xE3BFB5, 0xC9D6BC, 0xBFCEDB, 0xCFC3DB, 0xE6B796],
                   dark:  [0x5E5235, 0x6A413A, 0x46553C, 0x3C4C5C, 0x50425F, 0x70472D]),
    ]

    private var slot: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    func lightBackground(in set: NoteColorSet) -> Color {
        guard let palette = Self.palettes[set] else { return lightBackground }
        return Color(rgb: palette.light[slot])
    }

    func darkBackground(in set: NoteColorSet) -> Color {
        guard let palette = Self.palettes[set] else { return darkBackground }
        return Color(rgb: palette.dark[slot])
    }

    /// The strip along the top of a note: the background, a shade darker.
    func headerLight(in set: NoteColorSet) -> Color {
        guard let palette = Self.palettes[set] else { return headerLight }
        return Color(rgb: palette.light[slot], scaledBy: 0.92)
    }

    func headerDark(in set: NoteColorSet) -> Color {
        guard let palette = Self.palettes[set] else { return headerDark }
        return Color(rgb: palette.dark[slot], scaledBy: 0.84)
    }

    func background(in set: NoteColorSet, for scheme: ColorScheme) -> Color {
        scheme == .dark ? darkBackground(in: set) : lightBackground(in: set)
    }
}

enum StickyColorTheme: Hashable, Equatable {
    /// One of the six colours of a set. `.preset(.yellow)` is Pastel yellow,
    /// the note every version so far has made.
    case preset(PresetColor, set: NoteColorSet = .pastel)
    case custom(String) // hex string like "#FF8800"

    static let defaultTheme: StickyColorTheme = .preset(.yellow)

    /// The set a preset note uses; nil for a custom colour
    var colorSet: NoteColorSet? {
        if case .preset(_, let set) = self { return set }
        return nil
    }

    /// The same colour slot in another set. A custom colour stays as it is.
    func moved(to set: NoteColorSet) -> StickyColorTheme {
        if case .preset(let color, _) = self { return .preset(color, set: set) }
        return self
    }

    var backgroundColor: Color {
        colorSchemeAware(light: lightBackgroundColor, dark: darkBackgroundColor)
    }

    private var lightBackgroundColor: Color {
        switch self {
        case .preset(let color, let set): return color.lightBackground(in: set)
        case .custom(let hex): return Color(hex: hex)
        }
    }

    private var darkBackgroundColor: Color {
        switch self {
        case .preset(let color, let set): return color.darkBackground(in: set)
        case .custom(let hex): return Color(hex: hex).darkened(by: 0.4)
        }
    }

    var headerColor: Color {
        colorSchemeAware(light: lightHeaderColor, dark: darkHeaderColor)
    }

    private var lightHeaderColor: Color {
        switch self {
        case .preset(let color, let set): return color.headerLight(in: set)
        case .custom(let hex): return Color(hex: hex).darkened(by: 0.08)
        }
    }

    private var darkHeaderColor: Color {
        switch self {
        case .preset(let color, let set): return color.headerDark(in: set)
        case .custom(let hex): return Color(hex: hex).darkened(by: 0.5)
        }
    }

    var textColor: Color {
        colorSchemeAware(light: .black.opacity(0.85), dark: .white.opacity(0.9))
    }

    var secondaryTextColor: Color {
        colorSchemeAware(light: .black.opacity(0.4), dark: .white.opacity(0.4))
    }

    var checkboxColor: Color {
        colorSchemeAware(light: .black.opacity(0.6), dark: .white.opacity(0.6))
    }

    private func colorSchemeAware(light: Color, dark: Color) -> Color {
        // We'll resolve this at the view level using @Environment(\.colorScheme)
        // Return light as default; views will choose appropriately
        return light
    }

    func backgroundColor(for scheme: ColorScheme) -> Color {
        scheme == .dark ? darkBackgroundColor : lightBackgroundColor
    }

    func headerColor(for scheme: ColorScheme) -> Color {
        scheme == .dark ? darkHeaderColor : lightHeaderColor
    }

    func textColor(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.9) : Color.black.opacity(0.85)
    }

    func secondaryTextColor(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.4) : Color.black.opacity(0.4)
    }

    func checkboxColor(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.6) : Color.black.opacity(0.6)
    }

    var displayName: String {
        switch self {
        case .preset(let color, let set): return color.displayName(in: set)
        case .custom: return "Custom"
        }
    }

    var swatchColor: Color {
        switch self {
        case .preset(let color, let set): return color.lightBackground(in: set)
        case .custom(let hex): return Color(hex: hex)
        }
    }

    // Convert custom color to/from SwiftUI Color for ColorPicker
    var asColor: Color {
        switch self {
        case .preset(let color, let set): return color.lightBackground(in: set)
        case .custom(let hex): return Color(hex: hex)
        }
    }
}

// MARK: - Saving

extension StickyColorTheme: Codable {
    // The layout is the one Swift wrote for this enum before it had sets, so
    // every notes file made so far still opens, and a Pastel note is saved
    // exactly as before:            {"preset":{"_0":"yellow"}}
    // Any other set adds one key:   {"preset":{"_0":"yellow","set":"classic"}}
    // Older builds skip that key and show the Pastel colour.
    private enum CodingKeys: String, CodingKey { case preset, custom }
    private enum PresetKeys: String, CodingKey { case color = "_0", set }
    private enum CustomKeys: String, CodingKey { case hex = "_0" }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if container.contains(.preset) {
            let preset = try container.nestedContainer(keyedBy: PresetKeys.self, forKey: .preset)
            let color = try preset.decode(PresetColor.self, forKey: .color)
            // A set this build doesn't know (from a newer one) shows as Pastel.
            let setName = try? preset.decodeIfPresent(String.self, forKey: .set)
            self = .preset(color, set: setName.flatMap(NoteColorSet.init(rawValue:)) ?? .pastel)
        } else if container.contains(.custom) {
            let custom = try container.nestedContainer(keyedBy: CustomKeys.self, forKey: .custom)
            self = .custom(try custom.decode(String.self, forKey: .hex))
        } else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: decoder.codingPath,
                debugDescription: "A colour theme is a preset or a custom colour"
            ))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .preset(let color, let set):
            var preset = container.nestedContainer(keyedBy: PresetKeys.self, forKey: .preset)
            try preset.encode(color, forKey: .color)
            if set != .pastel { try preset.encode(set.rawValue, forKey: .set) }
        case .custom(let hex):
            var custom = container.nestedContainer(keyedBy: CustomKeys.self, forKey: .custom)
            try custom.encode(hex, forKey: .hex)
        }
    }
}

// MARK: - Color Hex Extensions

extension Color {
    /// 0xRRGGBB, with every channel scaled if asked (below 1 darkens).
    init(rgb: UInt32, scaledBy factor: Double = 1) {
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255 * factor,
            green: Double((rgb >> 8) & 0xFF) / 255 * factor,
            blue: Double(rgb & 0xFF) / 255 * factor
        )
    }

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var rgbValue: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&rgbValue)

        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }

    func darkened(by amount: Double) -> Color {
#if os(macOS)
        let platformColor = NSColor(self)
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        let converted = platformColor.usingColorSpace(.sRGB) ?? platformColor
        converted.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
#else
        let platformColor = UIColor(self)
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        platformColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
#endif
        return Color(hue: Double(h), saturation: Double(s), brightness: Double(max(b - CGFloat(amount), 0.05)), opacity: Double(a))
    }

    var hexString: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
#if os(macOS)
        let platformColor = NSColor(self).usingColorSpace(.sRGB) ?? NSColor(self)
        platformColor.getRed(&r, green: &g, blue: &b, alpha: &a)
#else
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
#endif
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
