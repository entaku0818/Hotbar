import AppKit
import SwiftUI

/// One explicitly chosen destination. Contains no prompt or clipboard content.
struct AILaunchTarget: Codable, Equatable, Identifiable {
    enum Kind: String, Codable { case application, website }
    let kind: Kind
    let location: String
    var id: String { "\(kind.rawValue):\(location)" }

    var displayName: String {
        switch kind {
        case .application: return URL(fileURLWithPath: location).deletingPathExtension().lastPathComponent
        case .website: return URL(string: location)?.host ?? location
        }
    }

    static func website(_ text: String) -> AILaunchTarget? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: trimmed), components.scheme?.lowercased() == "https",
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil,
              let url = components.url else { return nil }
        return AILaunchTarget(kind: .website, location: url.absoluteString)
    }

    static func application(_ url: URL) -> AILaunchTarget? {
        guard url.isFileURL, url.pathExtension.lowercased() == "app",
              let bundle = Bundle(url: url), bundle.bundleIdentifier != nil,
              bundle.object(forInfoDictionaryKey: "CFBundlePackageType") as? String == "APPL",
              let executable = bundle.executableURL,
              FileManager.default.isExecutableFile(atPath: executable.path) else { return nil }
        return AILaunchTarget(kind: .application, location: url.standardizedFileURL.path)
    }

    /// Revalidate persisted data at launch, including apps that have since been removed.
    var launchURL: URL? {
        switch kind {
        case .application:
            let url = URL(fileURLWithPath: location)
            return Self.application(url) == self ? url : nil
        case .website: return Self.website(location).flatMap { URL(string: $0.location) }
        }
    }

    static func installedApps() -> [AILaunchTarget] {
        // These are discovery hints, not preselected services or downloaded integrations.
        ["com.openai.codex", "com.anthropic.claudefordesktop"].compactMap {
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0).flatMap(Self.application)
        }
    }
}

enum AILauncher {
    static func open(_ target: AILaunchTarget) {
        guard let url = target.launchURL else {
            showError()
            return
        }
        NotificationCenter.default.post(name: .hideOverlay, object: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            // Open only the chosen app or page; never read/paste/send text.
            if !NSWorkspace.shared.open(url) { showError() }
        }
    }

    private static func showError() {
        let alert = NSAlert()
        alert.messageText = L10n.text("Could not open AI destination")
        alert.informativeText = L10n.text("Check the AI destination in Hotbar Settings.")
        alert.addButton(withTitle: L10n.text("OK"))
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}

struct AIQuickLaunchButton: View {
    @ObservedObject private var settings = AppSettings.shared

    var body: some View {
        if let target = settings.aiLaunchTarget {
            Button {
                AILauncher.open(target)
            } label: {
                Label(L10n.format("Open AI: %@", target.displayName), systemImage: "sparkles")
            }
            .accessibilityIdentifier("hotbar.ai.open")
            .help(target.location)
        }
    }
}

extension Notification.Name {
    static let aiLaunchTargetChanged = Notification.Name("aiLaunchTargetChanged")
}
