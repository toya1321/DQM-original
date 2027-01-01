# v1.33 第二工程：完全取得・編成検証基盤

作業場所は /workspace/DQM-checkout、ブランチ codex/v133-foundation。前回の /workspace/DQM-original は監査スナップショットとして保持。

## 変更

scripts/validation/party_formation_validator.gd を追加。承認 C80-07 / C81-03 / C83-02 / D84-06（APP-20261228-R84-ALL）、ROUND_83_SCHEMA_EXTENSION.json の PartyFormation を根拠とする独立検証器。

前衛/控え各幅4以下、預かり5000体以下、live個体全件の一意所属、未登録参照・欠落・未知幅・型変換の拒否、入力不変性を検査する。HPは判定に使わず死亡個体も永久身体幅を占有する。空所属と未登録を区別する。

ゲーム本体/旧v6セーブへの接続は行っていない。live_widthsは呼出側が同一branchの全live個体と承認済み身体データから明示的に作る検証投影。UUIDは小文字標準表記だけを受け付け、別表記を自動変換しない。revisionはGodotのsigned intで扱える非負範囲のみで、uint64全域のcodecは未実装。出典/マスター版/UUID割当/身体幅の正当性そのものは別検証が必要。

tests/synthetic/test_party_formation.gd に人工試験23件。testsとauditに.gdignoreを置き、Godotの素材走査とリソース出力から隔離する。実データや原作再現の証明として扱わない。

audit/rule_traceability.json / RULE_TRACEABILITY.md に承認判断159件を登録。D84の10判断は静的差分確認、149候補は個別照合待ち。領域検索アンカーを実装証拠や完了分類に誤用しない。

## 取得・成果物追跡

通常sandboxのプロキシ接続失敗後、Cloud Runtime networking手順の承認付き同一Git取得が成功。固定main 61d544ef02409c42e60519c05b235784f4b7d0b8を取得。元の追跡ファイル523件すべてGit blobと照合し不一致0。

最新Actions 52331949556 / pack job 161853030232のログから、ネイティブ元commit 8c1db8857a95532f0351e48bcd0514cf303db0f2を確認。workflowが互換性判定に使うnative入力群にはHEADとの差分なし。最新成果物のIPA内部バイト照合・署名・端末実行は未実施。

## 依存素材

Git管理対象外assets/3dの7点を既存ci/fetch_models.pyで取得、全7点の固定SHA-256検査成功。新規モデル追加ではなく既存ビルド依存の復元。

- frog/wasp/fox/wolf: trebeljahr/quaternius-showcase の e47a86cdc6a7c57ea8c8e515602953da2e24c50e / LICENSES.mdに easy_enemies_pack と animals_pack のCC0-1.0記載を確認。READMEのMITはcode onlyと区別。原作者の各配布ページへの再照合は未実施。
- oak/pine/rock: syuhei176/ai-game-assets の ebfd758dea8db5793c765cc72564efadb36a4ed0 / README.mdで該当ファイルとKenney CC0記載を確認。ミラーの表明を確認した範囲であり全既存素材の権利を包括承認するものではない。

## 検証

Godot 4.7.2.stable.official.ed1daf0bf（CI指定一致）。独立編成試験23件PASS。初回importは依存モデル欠落とconfig書込先問題があり、依存を復元しXDG_CONFIG_HOME等をworkspaceの隔離領域へ設定して再実行。再importでSCRIPT ERRORは0。sandboxのsocket listenエラーは残るためログに記録し、無条件の環境正常とはしない。

実セーブは未使用。既存ファイルの差分0、生成インポートcacheは.gitignoreで隔離。iPhone・描画品質・長時間・戦闘/配合/保存操作の回帰は未完。

依存復元後、隔離XDGデータ領域で main.tscn を --headless --audio-driver Dummy --quit-after 120 で起動。終了コード0、smoke.logに実行時エラーなし。120フレームの起動確認でありゲーム全体の動作合格ではない。

人工テストの再実行例（Godot 4.7.2、プロジェクトrootから）:

```sh
godot --headless --path . --script tests/synthetic/test_party_formation.gd
```

環境で標準設定/保存ディレクトリへ書き込めない場合は、XDG_CONFIG_HOME / XDG_DATA_HOME / XDG_CACHE_HOME を書込可能な検証専用領域へ指定する。個人の既存保存領域を使わない。

## 次工程

149候補を分野単位で個別照合し、次に承認済み型/必須値/参照閉包の独立検証を実装する。保存方式・時計・個体IDの本番変更は、旧保存コピー/明示ID対応/移行前後比較が揃ってから進める。必要実入力はテスト用セーブコピーと個別データ/権利証拠。現段階で旧ゲームを制限・無効化する変更はない。
