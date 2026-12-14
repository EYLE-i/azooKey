# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

このリポジトリは azooKey（iOS/iPadOS 向け日本語キーボード）のフォーク。フォークの目的・運用ルール・開発環境は親ディレクトリの `../CLAUDE.md` にある。ここにはコードに関することだけを書く。

## ルール（`AGENTS.md`）
- Conventional Commits を使う。
- PR は日本語で、第三者に分かるように書き、適切なタイトルを付ける。

## ビルド・テスト
- サブモジュール（絵文字辞書、zenz の gguf モデル2種）が必要：`git submodule update --init --recursive`
- アプリのビルド・実行は MobileBuildMCP（プロジェクト `azooKey.xcodeproj`、スキーム `MainApp`）。キーボード拡張は MainApp に埋め込まれる。
- スキーム一覧：`MainApp` / `Keyboard` / `azooKeyTests` / `AppUITests` / `KanaKanjiConverterModuleTests` / `KeyboardLayoutTests` / `CustardKitTests` ほか AzooKeyCore の各モジュール。
- AzooKeyCore のテスト（本家 CI と同じ方法）：
  ```sh
  cd AzooKeyCore && xcodebuild test -scheme CustardKitTests -destination 'platform=macOS'
  ```
  テストターゲットは `CustardKitTests` / `KeyboardExtensionUtilsTests` / `AzooKeyUtilsTests` / `KeyboardViewsTests`（`AzooKeyCore/Tests/`）。1件だけ実行するときは `-only-testing:<Target>/<Class>/<method>` を付ける。
- `azooKeyTests` は現在リンクエラーでビルドできない（`../CLAUDE.md` の「既知の問題」）。
- Lint：`.swiftlint.yml`（`sorted_imports`、`implicit_return`、`first_where` などを有効にしている）。

## アーキテクチャ
| ディレクトリ | 役割 |
|---|---|
| `AzooKeyCore/` | 共通の Swift Package（iOS 17+、Swift 6.2、C++ 相互運用、`ExistentialAny` 有効）。モジュールは `KeyboardViews`（キーボードUI）、`KeyboardThemes`（着せ替え）、`CustardKit`（カスタムタブ）、`AzooKeyUtils`（azooKey 固有の共有処理・`SharedStore`）、`KeyboardExtensionUtils`、`SwiftUIUtils` |
| `Keyboard/` | キーボード拡張。`Display/` に入力処理、`Dictionary/` に辞書データ |
| `MainApp/` | 設定アプリ（SwiftUI）。機能ごとに `Features/` 以下に分かれる |
| `Resources/` | 両ターゲットで共有するリソース（Localizable、フォント、色など） |

変換エンジンは外部パッケージ [AzooKeyKanaKanjiConverter](https://github.com/azooKey/AzooKeyKanaKanjiConverter)（`AzooKeyCore/Package.swift` でリビジョン固定、trait `ZenzaiCPU`）。標準辞書もそちらの `KanaKanjiConverterModuleWithDefaultDictionary` に同梱されている。

### キーボードの処理の流れ
1. `Keyboard/Display/KeyboardViewController.swift` の `viewDidLoad` が実質的な入口。`KeyboardActionManager` を1つ作り、UI を読み込む。
2. UI は `AzooKeyCore/Sources/KeyboardViews` の `KeyboardView<Extension>`。キー操作は `UserActionManager`（azooKey での実装が `KeyboardActionManager`）に送られる。
3. キーボード全体で共有する状態は `VariableStates`（ObservableObject）。
4. アプリ固有の振る舞い（ユーザー設定、お知らせなど）は `ApplicationSpecificKeyboardViewExtension` に準拠した型（`AzooKeyKeyboardViewExtension`）を通じて `KeyboardView` に注入する。
5. `KeyboardActionManager` → `InputManager` が変換状態を管理し、`KanaKanjiConverter` を呼ぶ。ライブ変換は `LiveConversionManager`、確定後の予測変換は `PredictionManager` が担当する。

### アプリとキーボードのデータ共有
- App Group `group.dev.eyle.ime` 経由で共有する（`AzooKeyUtils/SharedStore.swift`）。データは UserDefaults とファイルで保存しており、Core Data などは使っていない。
- キーボード拡張は、フルアクセスがないと App Group に書き込めない。

## ドキュメント
`docs/` に本家のドキュメントがある。用語集は `docs/overview.md`。ほかに `keyboard_layout_behavior.md`、`marked_text_notes.md`、`clipboard_history.md`、`view_controller_memory_leak.md`、`settings.md` など、作業の内容に応じて参照する。
