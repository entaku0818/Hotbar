import SwiftUI

struct LauncherView: View {
    @EnvironmentObject var store: LauncherStore
    @Environment(\.openURL) private var openURL
    @State private var editing: LaunchItem?
    @State private var managing = false
    @State private var pendingEdit: LaunchItem?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("いつものアプリを、すぐそばに。")
                        .foregroundStyle(.secondary)
                    if store.items.isEmpty {
                        ContentUnavailableView {
                            Label("自分だけのHotbar", systemImage: "square.grid.3x3.fill")
                        } description: {
                            Text("よく使うアプリやAIの起動先を登録しましょう。")
                        } actions: {
                            Button("起動先を追加", action: add).buttonStyle(.borderedProminent).disabled(store.loadFailed)
                        }
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 125))], spacing: 16) {
                            ForEach(store.items) { item in
                                Button { launch(item) } label: {
                                    VStack(spacing: 12) {
                                        Image(systemName: item.icon).font(.title).foregroundStyle(.indigo)
                                        Text(item.name).font(.headline).foregroundStyle(.primary)
                                        Text(item.destination).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 130)
                                    .padding(8)
                                    .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 22))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("\(item.name)を開く、\(item.address)")
                                .accessibilityIdentifier("launch.\(item.id)")
                                .contextMenu { Button("編集") { editing = item } }
                            }
                        }
                    }
                    Label("ホーム画面にHotbarウィジェットを追加すると、先頭の起動先をすぐ呼び出せます。", systemImage: "rectangle.grid.1x2")
                        .font(.footnote).foregroundStyle(.secondary)
                    if store.loadFailed {
                        Text("保存データを読み込めませんでした。元データは変更していません。")
                            .foregroundStyle(.red)
                    }
                }
                .padding()
            }
            .navigationTitle("Hotbar")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("並べ替え") { managing = true }.disabled(store.items.isEmpty) }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: add) { Label("追加", systemImage: "plus") }
                        .accessibilityIdentifier("add-destination").disabled(store.loadFailed)
                }
            }
            .sheet(item: $editing) { LaunchEditor(item: $0) { try store.save($0) } }
            .sheet(isPresented: $managing, onDismiss: {
                if let item = pendingEdit { editing = item; pendingEdit = nil }
            }, content: { manageSheet })
            .onOpenURL { url in
                guard let identifier = LaunchItem.identifier(from: url) else { return }
                guard let item = store.items.first(where: { $0.id == identifier }) else {
                    error = "この起動先は削除されています。ウィジェットの更新をお待ちください。"
                    return
                }
                launch(item)
            }
            .alert("起動できませんでした", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("閉じる", role: .cancel) { error = nil }
            } message: { Text(error ?? "") }
        }
    }

    private var manageSheet: some View {
        NavigationStack {
            List {
                ForEach(store.items) { item in
                    Button { pendingEdit = item; managing = false } label: {
                        Label(item.name, systemImage: item.icon)
                    }
                }
                .onDelete { offsets in do { try store.delete(at: offsets) } catch { self.error = "変更を保存できませんでした。" } }
                .onMove { offsets, destination in
                    do { try store.move(from: offsets, to: destination) } catch { self.error = "変更を保存できませんでした。" }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("起動先の管理")
            .toolbar { Button("完了") { managing = false } }
        }
    }

    private func add() { editing = LaunchItem(name: "", address: "", symbol: "app.fill") }

    private func launch(_ item: LaunchItem) {
        guard let url = item.url else { error = "登録したURLを編集してください。"; return }
        openURL(url) { accepted in
            if !accepted { error = "\(item.name)を開けません。アプリのインストール状況や起動用URLを確認してください。" }
        }
    }
}
