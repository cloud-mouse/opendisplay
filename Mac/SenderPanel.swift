import Foundation

enum SenderLanguage: String {
    case system, chinese = "zh-Hans", english = "en"
}

/// Resolve the language inside the sender UI. Transport messages, status
/// comparisons, logs and device identifiers continue to use their original values.
struct SenderPanel {
    let appName: String
    private let chinese: Bundle?
    private let translation: Bundle?

    static func displayName(in bundle: Bundle = .main) -> String {
        bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "OpenDisplay"
    }

    init(_ language: SenderLanguage, bundle: Bundle = .main) {
        let locale = language == .system ? bundle.preferredLocalizations.first : language.rawValue
        appName = Self.displayName(in: bundle)
        chinese = bundle.url(forResource: "zh-Hans", withExtension: "lproj").flatMap(Bundle.init(url:))
        translation = locale == SenderLanguage.chinese.rawValue ? chinese : nil
    }

    func text(_ english: String) -> String {
        let result = translation?.localizedString(forKey: english, value: english, table: "SenderPanel") ?? english
        // Only change known UI copy. Device names and raw errors can also contain the upstream name.
        guard result.contains("OpenDisplay"), let chinese,
              chinese.localizedString(forKey: english, value: english, table: "SenderPanel") != english
        else { return result }
        return result.replacingOccurrences(of: "OpenDisplay", with: appName)
    }

    func format(_ key: String, _ values: String...) -> String {
        String(format: text(key), arguments: values)
    }

    func deviceName(_ name: String, manual: Bool) -> String {
        if manual, name.hasPrefix("Manual ("), name.hasSuffix(")") {
            return format("Manual (%@)", String(name.dropFirst("Manual (".count).dropLast()))
        }
        return name
    }

    func summary(_ count: Int) -> String {
        switch count {
        case 0: return text("Idle")
        case 1: return text("1 device connected")
        default: return format("%@ devices connected", String(count))
        }
    }

    func size(_ width: Int, _ height: Int, sameAsDefault: Bool) -> String {
        format("Looks like %@ × %@", String(width), String(height))
            + (sameAsDefault ? text(" (same as Default)") : "")
    }

    // Only split the sender's known templates. Opaque input, including
    // percent signs in a device name, never becomes a format string.
    func status(_ raw: String, accessibility: Bool = true) -> String {
        // The permission monitor updates independently of the stream. Never
        // overwrite the live resolution or a reconnect/error status.
        if !accessibility, raw.hasPrefix("Extending to ") {
            return text("Extending — grant Accessibility for touch input")
        }
        guard translation != nil else { return raw }
        for prefix in ["Failed: ", "USB connection failed: ", "Capture stopped: ",
                       "Stream reconfiguration failed: "] where raw.hasPrefix(prefix) {
            return format(prefix + "%@", text(String(raw.dropFirst(prefix.count))))
        }
        for prefix in ["Extending to ", "Mirroring to "] where raw.hasPrefix(prefix) {
            let detail = raw.dropFirst(prefix.count)
            let end = detail.range(of: " (", options: .backwards)?.lowerBound ?? detail.endIndex
            return format(prefix + "%@", text(String(detail[..<end])) + detail[end...])
        }
        for (prefix, suffix) in [
            ("Connected to ", ""),
            ("Waiting for receiver at ", "…"),
            ("Connection lost — retrying for ", "s…"),
            ("", " is asleep — reconnects when it wakes…"),
            ("", " is silent — keeping the display (app in background or brief stall)")
        ] where raw.hasPrefix(prefix) && raw.hasSuffix(suffix) {
            let argument = raw.dropFirst(prefix.count).dropLast(suffix.count)
            return format(prefix + "%@" + suffix, String(argument))
        }
        return text(raw)
    }
}

/// The manual field accepts only private IPv4 literals. No DNS lookup or
/// automatic dialing of a stored address when the app starts.
struct ReceiverAddress: Hashable {
    let value: String

    init?(_ input: String) {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return nil }
        let bytes = parts.compactMap { UInt8($0) }
        guard bytes.count == 4, bytes.map(String.init).joined(separator: ".") == trimmed,
              bytes[0] == 10 || (bytes[0] == 172 && (16...31).contains(bytes[1]))
              || (bytes[0] == 192 && bytes[1] == 168) else { return nil }
        value = trimmed
    }
}
