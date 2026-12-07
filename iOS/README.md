# Hotbar for iPhone — 0.1.0 prototype

よく使うアプリやAIの起動用URLを、本人が選んで並べるランチャー。iOS 17以降・iPhone向け。Mac版から独立したプロジェクトで、Mac版のコード・設定・ライセンスとは共有しない。

## 機能

- 起動先の追加・名前/URL/アイコンの編集・削除・並べ替え・端末内保存。
- ChatGPT/Claude/GeminiのWeb起動先を入力補助として選択可能。初期状態は空。選択や保存だけでは起動しない。
- ほかのアプリは、そのアプリが公開するURL schemeを手入力。iPhoneに入っている全アプリの自動一覧や、他アプリ上への常時表示は実装していない。
- ホーム画面ウィジェット: 小は先頭1件、中は先頭6件。タップでHotbarを経由して保存済みの起動先を開く。
- Webリンクのアプリ/ブラウザへの振り分けはiOSと相手アプリのUniversal Links対応に依存する。特定のAIネイティブアプリ起動を保証しない。
- 開けない場合は起動先の名前と修正案を表示。保存データが破損している場合は上書きしない。

## プライバシー

外部API・APIキー・広告/分析SDK・課金処理なし。テキスト、クリップボード、インストール済みアプリ一覧を取得しない。明示タップ時だけ登録URLをOSへ渡す。認証情報・クエリ・フラグメント付きURL、HTTP、file/data/javascript、電話/メール等のURLは登録不可。登録先自体のログインや料金は各サービスに従う。

App Group `group.com.entaku.Hotbar.ios` はアプリとウィジェットの保存データ共有専用。Macの保存データやライセンスを読み込まない。ウィジェット用 `hotbar-ios://launch/<UUID>` は保存済みIDだけを解決し、外部から指定された任意のURLは起動しない。

## ビルド

```sh
xcodegen generate --spec iOS/project.yml
xcodebuild build -project iOS/Hotbar-iOS.xcodeproj -scheme HotbarIOS -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO
xcodebuild test -project iOS/Hotbar-iOS.xcodeproj -scheme HotbarIOS -destination 'platform=iOS Simulator,id=<device-id>' CODE_SIGNING_ALLOWED=NO
```

実機はXcodeで `iOS/Hotbar-iOS.xcodeproj` を開き、アプリとWidget両ターゲットで利用できる署名TeamとApp Groupを設定する。Apple Developer側のApp ID/App Group登録やプロビジョニングが必要になる場合がある。今回の実装だけでは実機インストール・TestFlight・App Store公開は行わない。

## 操作

右上の「追加」→名前と起動先を入力→保存。カードをタップして起動、長押しメニューで編集。「並べ替え」では移動/削除ができ、行をタップすると編集する。ホーム画面のウィジェット追加画面からHotbarを選ぶ。ウィジェットの内容更新はOSのタイミングに従う。

## 根拠

- Apple Link: https://developer.apple.com/documentation/swiftui/link/
- Apple Widget links: https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension
