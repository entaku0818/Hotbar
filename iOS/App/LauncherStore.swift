import SwiftUI
import WidgetKit

final class LauncherStore: ObservableObject {
    @Published private(set) var items: [LaunchItem] = []
    @Published private(set) var loadFailed = false
    private let defaults: UserDefaults

    init(defaults: UserDefaults = LaunchStorage.defaults) {
        self.defaults = defaults
        do { items = try LaunchStorage.read(from: defaults) } catch { loadFailed = true }
    }

    func save(_ item: LaunchItem) throws {
        guard !item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, item.url != nil else {
            throw CocoaError(.validationMissingMandatoryProperty)
        }
        var updated = items
        if let index = updated.firstIndex(where: { $0.id == item.id }) { updated[index] = item } else { updated.append(item) }
        try persist(updated)
    }

    func delete(at offsets: IndexSet) throws {
        var updated = items
        updated.remove(atOffsets: offsets)
        try persist(updated)
    }

    func move(from offsets: IndexSet, to destination: Int) throws {
        var updated = items
        updated.move(fromOffsets: offsets, toOffset: destination)
        try persist(updated)
    }

    private func persist(_ updated: [LaunchItem]) throws {
        guard !loadFailed else { throw CocoaError(.coderReadCorrupt) }
        defaults.set(try JSONEncoder().encode(updated), forKey: LaunchStorage.key)
        items = updated
        WidgetCenter.shared.reloadTimelines(ofKind: "HotbarQuickLaunch")
    }
}
