import SwiftUI

struct LaunchEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var item: LaunchItem
    let save: (LaunchItem) throws -> Void
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("起動先") {
                    TextField("名前", text: $item.name).accessibilityIdentifier("destination-name")
                    TextField("https://… または アプリ用URL", text: $item.address)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                        .accessibilityIdentifier("destination-url")
                    Picker("アイコン", selection: $item.symbol) {
                        Label("アプリ", systemImage: "app.fill").tag("app.fill")
                        Label("AI", systemImage: "sparkles").tag("sparkles")
                        Label("Web", systemImage: "globe").tag("globe")
                        Label("チャット", systemImage: "bubble.left.and.bubble.right.fill").tag("bubble.left.and.bubble.right.fill")
                    }
                }
                Section {
                    preset("ChatGPT", address: "https://chatgpt.com/")
                    preset("Claude", address: "https://claude.ai/")
                    preset("Gemini", address: "https://gemini.google.com/")
                } header: { Text("Web版AIから選ぶ") } footer: {
                    Text("対応アプリがあればアプリで、なければブラウザで開きます。別のアプリは、そのアプリが公開する起動用URLを入力してください。")
                }
                Section {
                    Text("タップした起動先だけを開きます。テキストやクリップボードは送信しません。認証情報・クエリ・フラグメント付きURLは登録できません。")
                        .font(.footnote).foregroundStyle(.secondary)
                    if let error { Text(error).foregroundStyle(.red) }
                }
            }
            .navigationTitle("起動先を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        item.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        item.address = item.address.trimmingCharacters(in: .whitespacesAndNewlines)
                        do { try save(item); dismiss() } catch { self.error = "保存できませんでした。入力内容と保存状態を確認してください。" }
                    }
                    .disabled(item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || item.url == nil)
                    .accessibilityIdentifier("save-destination")
                }
            }
        }
    }

    private func preset(_ name: String, address: String) -> some View {
        Button(name) { item.name = name; item.address = address; item.symbol = "sparkles" }
    }
}
