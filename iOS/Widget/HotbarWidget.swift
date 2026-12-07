import SwiftUI
import WidgetKit

struct HotbarEntry: TimelineEntry {
    let date: Date
    let items: [LaunchItem]
}

struct HotbarProvider: TimelineProvider {
    func placeholder(in context: Context) -> HotbarEntry { HotbarEntry(date: Date(), items: []) }
    func getSnapshot(in context: Context, completion: @escaping (HotbarEntry) -> Void) { completion(entry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<HotbarEntry>) -> Void) {
        completion(Timeline(entries: [entry()], policy: .never))
    }
    private func entry() -> HotbarEntry { HotbarEntry(date: Date(), items: (try? LaunchStorage.read()) ?? []) }
}

struct HotbarWidgetView: View {
    let entry: HotbarEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hotbar").font(.headline)
            if entry.items.isEmpty {
                Text("アプリで起動先を追加").font(.caption).foregroundStyle(.secondary)
            } else if family == .systemSmall, let first = entry.items.first {
                Label(first.name, systemImage: first.icon).font(.title3)
                Text(first.destination).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 14) {
                    ForEach(Array(entry.items.prefix(6))) { item in
                        if let url = item.widgetURL {
                            Link(destination: url) {
                                VStack(spacing: 4) {
                                    Image(systemName: item.icon).foregroundStyle(.indigo)
                                    Text(item.name).font(.caption2).lineLimit(1)
                                }
                            }
                            .accessibilityLabel("\(item.name)を開く")
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(.background, for: .widget)
        .widgetURL(family == .systemSmall ? entry.items.first?.widgetURL : nil)
    }
}

@main
struct HotbarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HotbarQuickLaunch", provider: HotbarProvider()) { HotbarWidgetView(entry: $0) }
            .configurationDisplayName("Hotbar")
            .description("よく使うアプリやAIを開きます。小は先頭1件、中は先頭6件。")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
