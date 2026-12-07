import Foundation

struct LaunchItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var address: String
    var symbol: String

    static let symbols = ["sparkles", "app.fill", "globe", "bubble.left.and.bubble.right.fill"]

    static func validatedURL(_ address: String) -> URL? {
        let text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.contains(where: { $0.isWhitespace }),
              let parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased(),
              !["http", "file", "data", "javascript", "tel", "sms", "mailto", "facetime", "hotbar-ios"].contains(scheme),
              parts.user == nil, parts.password == nil, parts.query == nil, parts.fragment == nil,
              scheme != "https" || !(parts.host ?? "").isEmpty else { return nil }
        return parts.url
    }

    var url: URL? { Self.validatedURL(address) }
    var destination: String { url?.host ?? address }
    var icon: String { Self.symbols.contains(symbol) ? symbol : "app.fill" }
    var widgetURL: URL? { URL(string: "hotbar-ios://launch/\(id.uuidString)") }

    static func identifier(from url: URL) -> UUID? {
        guard url.scheme == "hotbar-ios", url.host == "launch", url.user == nil, url.password == nil,
              url.query == nil, url.fragment == nil, url.pathComponents.count == 2 else { return nil }
        return UUID(uuidString: url.lastPathComponent)
    }
}

enum LaunchStorage {
    static let group = "group.com.entaku.Hotbar.ios"
    static let key = "launchItems.v1"
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }

    static func read(from defaults: UserDefaults = defaults) throws -> [LaunchItem] {
        guard let data = defaults.data(forKey: key) else { return [] }
        let items = try JSONDecoder().decode([LaunchItem].self, from: data)
        guard Set(items.map(\.id)).count == items.count else { throw CocoaError(.coderReadCorrupt) }
        return items
    }
}
