import SwiftUI
import AppKit
import ServiceManagement

struct SettingsView: View {
    var showSwitcher: () -> Void
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show Switcher", action: showSwitcher)
            .keyboardShortcut("s", modifiers: [.command, .shift])
            .accessibilityIdentifier("hotbar.show-switcher")
            .padding(.top)
            Picker("Settings section", selection: $selectedTab) {
                Text("General").tag(0)
                Text("Shortcut").tag(1)
                Text("Appearance").tag(2)
                Text("Filters").tag(3)
                Text("AI").tag(4)
            }
            .accessibilityIdentifier("hotbar.settings.section")
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding()
            Group {
                switch selectedTab {
                case 1: ShortcutSettingsTab()
                case 2: AppearanceSettingsTab()
                case 3: FiltersSettingsTab()
                case 4: AILaunchSettingsView()
                default: GeneralSettingsTab()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 560, height: 500)
    }
}

// MARK: - General

struct GeneralSettingsTab: View {
    @ObservedObject private var settings = AppSettings.shared
    @State private var launchAtLogin = (SMAppService.mainApp.status == .enabled)
    @State private var screenRecordingGranted = CGPreflightScreenCaptureAccess()

    var body: some View {
        Form {
            Section {
                Picker("Language", selection: $settings.language) {
                    ForEach(AppLanguage.allCases, id: \.self) { language in
                        Text(LocalizedStringKey(language.title)).tag(language)
                    }
                }
            }
            Section {
                if LicenseManager.isPersonalBuild {
                    Label("Personal build", systemImage: "checkmark.circle")
                        .accessibilityIdentifier("hotbar.personal-build")
                }
                Toggle("Launch Hotbar at login", isOn: $launchAtLogin)
                    .accessibilityIdentifier("hotbar.settings.launch-at-login")
                    .onChange(of: launchAtLogin) { enabled in
                        do {
                            if enabled {
                                try SMAppService.mainApp.register()
                            } else {
                                try SMAppService.mainApp.unregister()
                            }
                        } catch {
                            launchAtLogin = (SMAppService.mainApp.status == .enabled)
                        }
                    }
            } header: {
                Text("Startup")
            }

            Section {
                if screenRecordingGranted {
                    Label("Window previews enabled", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Text(
                        LocalizedStringKey("Preview permission explanation")
                    )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Enable window previews…") {
                        CGRequestScreenCaptureAccess()
                    }
                }
            } header: {
                Text("Window Previews")
            }
        }
        .formStyle(.grouped)
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            screenRecordingGranted = CGPreflightScreenCaptureAccess()
        }
    }
}

// MARK: - Shortcut

struct ShortcutSettingsTab: View {
    @ObservedObject private var settings = AppSettings.shared
    @State private var hotkey = HotkeyPreference.load()
    @State private var isRecording = false
    @State private var recorderMonitor: Any?

    var body: some View {
        Form {
            Section {
                HStack {
                    Text("Show switcher")
                    Spacer()
                    Button {
                        isRecording ? stopRecording() : startRecording()
                    } label: {
                        Text(isRecording ? L10n.text("Press keys…") : hotkey.displayString)
                            .font(.system(.body, design: .monospaced))
                            .frame(minWidth: 120)
                    }
                    .buttonStyle(.bordered)
                    .tint(isRecording ? .orange : nil)
                }
                Text("Click, then press a new shortcut. At least one modifier (⌘⌥⇧⌃) is required. Shift+shortcut cycles backwards.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Reset to default (⌥⇥)") {
                    hotkey = .default
                    hotkey.save()
                }
                .disabled(hotkey == .default)
            } header: {
                Text("Keyboard Shortcut")
            }

            Section {
                Picker("Switching style", selection: $settings.holdMode) {
                    Text("Hold (AltTab-style)").tag(true)
                    Text("Toggle").tag(false)
                }
                .pickerStyle(.radioGroup)
                Text(LocalizedStringKey(settings.holdMode
                    ? "Hold the modifier, tap the key to cycle windows, release to switch."
                    : "Press once to open, click or press ⌘1–9 to switch, ESC to close."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Behavior")
            }
        }
        .formStyle(.grouped)
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        isRecording = true
        recorderMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53, event.modifierFlags.isDisjoint(with: [.command, .option, .shift, .control]) {
                stopRecording()
                return nil
            }
            let candidate = HotkeyPreference(
                keyCode: event.keyCode,
                option: event.modifierFlags.contains(.option),
                command: event.modifierFlags.contains(.command),
                shift: event.modifierFlags.contains(.shift),
                control: event.modifierFlags.contains(.control)
            )
            guard candidate.hasModifier else { return nil }
            hotkey = candidate
            hotkey.save()
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor = recorderMonitor {
            NSEvent.removeMonitor(monitor)
            recorderMonitor = nil
        }
    }
}

// MARK: - Appearance

struct AppearanceSettingsTab: View {
    @ObservedObject private var settings = AppSettings.shared

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading) {
                    HStack {
                        Text("Thumbnail size")
                        Spacer()
                        Text("\(Int(settings.thumbnailSize)) pt")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(value: $settings.thumbnailSize, in: 120...220, step: 10)
                }
                Toggle("Show window titles", isOn: $settings.showTitles)
                Toggle("Show hotbar app names", isOn: $settings.showSlotNames)
                Picker("Switcher position", selection: $settings.overlayPosition) {
                    ForEach(OverlayPosition.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                }
                Picker("Accent color", selection: $settings.accent) {
                    ForEach(HotbarAccent.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                }
            } header: {
                Text("Window Grid")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Filters

struct FiltersSettingsTab: View {
    @ObservedObject private var settings = AppSettings.shared

    @State private var availableApps: [String] = []

    private var appNames: [String] {
        Array(Set(availableApps).union(settings.excludedApps).union(settings.favoriteApps)).sorted()
    }

    var body: some View {
        Form {
            Section {
                Picker("Window order", selection: $settings.windowOrder) {
                    ForEach(WindowOrder.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                }
                Text("Favorites appear first. Recent order is preserved within each app when names match.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Ordering")
            }
            Section {
                if appNames.isEmpty {
                    Text("Open an app window, then reopen this tab.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(appNames, id: \.self) { name in
                        HStack {
                            Button {
                                if settings.favoriteApps.contains(name) {
                                    settings.favoriteApps.remove(name)
                                } else {
                                    settings.favoriteApps.insert(name)
                                }
                            } label: {
                                Image(systemName: settings.favoriteApps.contains(name) ? "star.fill" : "star")
                                    .foregroundStyle(settings.favoriteApps.contains(name) ? .yellow : .secondary)
                            }
                            .buttonStyle(.borderless)
                            .help(L10n.format("Favorite %@", name))
                            .accessibilityLabel(L10n.format("Favorite %@", name))
                            Toggle(name, isOn: Binding(
                                get: { !settings.excludedApps.contains(name) },
                                set: { shown in
                                    if shown {
                                        settings.excludedApps.remove(name)
                                    } else {
                                        settings.excludedApps.insert(name)
                                    }
                                }
                            ))
                        }
                    }
                }
            } header: {
                Text("Show windows from")
            } footer: {
                Text("Unchecked apps are hidden from the switcher.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { availableApps = WindowFetcher.fetchAllWindows().map(\.appName) }
    }
}
