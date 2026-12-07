import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct AILaunchSettingsView: View {
    @ObservedObject private var settings = AppSettings.shared
    @State private var installedApps = AILaunchTarget.installedApps()
    @State private var website = ""
    @State private var error: String?

    private var apps: [AILaunchTarget] {
        guard let chosen = settings.aiLaunchTarget, chosen.kind == .application,
              !installedApps.contains(chosen) else { return installedApps }
        return installedApps + [chosen]
    }

    var body: some View {
        Form {
            Section {
                Text("Choose one AI app or website to open from Hotbar. Nothing is sent automatically.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("AI app", selection: Binding(
                    get: { settings.aiLaunchTarget?.kind == .application ? settings.aiLaunchTarget?.id ?? "" : "" },
                    set: { selected in
                        settings.aiLaunchTarget = apps.first { $0.id == selected }
                        error = nil
                    }
                )) {
                    Text("Not selected").tag("")
                    ForEach(apps) { app in Text(app.displayName).tag(app.id) }
                }
                .accessibilityIdentifier("hotbar.ai.app-picker")
                Button("Choose another app…", action: chooseApplication)
                    .accessibilityIdentifier("hotbar.ai.choose-app")
            } header: { Text("AI app") }
            Section {
                TextField("https://example.com", text: $website)
                    .accessibilityIdentifier("hotbar.ai.website")
                Button("Use this website") {
                    guard let target = AILaunchTarget.website(website) else {
                        error = L10n.text("Enter an HTTPS URL without credentials, query, or fragment.")
                        return
                    }
                    settings.aiLaunchTarget = target
                    error = nil
                }
                .accessibilityIdentifier("hotbar.ai.save-website")
            } header: { Text("Or a website") }
            if let target = settings.aiLaunchTarget {
                Section {
                    Text(target.location).font(.caption).textSelection(.enabled)
                    AIQuickLaunchButton()
                    Button("Clear AI destination") {
                        settings.aiLaunchTarget = nil
                        error = nil
                    }
                    .accessibilityIdentifier("hotbar.ai.clear")
                } header: { Text("Selected destination") }
            }
            if let error {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .onAppear {
            installedApps = AILaunchTarget.installedApps()
            if settings.aiLaunchTarget?.kind == .website { website = settings.aiLaunchTarget?.location ?? "" }
        }
    }

    private func chooseApplication() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let target = AILaunchTarget.application(url) else {
            error = L10n.text("Choose an installed application.")
            return
        }
        settings.aiLaunchTarget = target
        error = nil
    }
}
