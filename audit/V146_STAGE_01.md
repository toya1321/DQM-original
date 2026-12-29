# v1.46 開始・A00/A01/A02の段階実装

最新基準: START_HERE_v1.46.md / CODEX_START_PROMPT.md / ROUND_107_CODEX_HANDOFF.md。196判断の採用は維持し、再承認を要求しない。1438整理番号も保持し、個別マスターや素材許諾と混同しない。

## A00: 現行版

Git fetch後のorigin/mainは61d544ef02409c42e60519c05b235784f4b7d0b8。作業は同mainから継続したcodex/v133-foundation（PR #1）、直前commit fbd876e0a6f87dda0356e912d002a503aad9872b。mainを置換せず、前工程の3倍速・保存回帰・編成検証を保持。

最新Actions run 52331949556はsuccess、artifact 18065875739は同main commitに対応しexpired=false、81,318,180 bytes、digest sha256:2f943bb1003ede1cab3cf6dd005f6366147e11ee8592962a661fec70cfe259ad。前工程のpackログでネイティブ元8c1db8857a95532f0351e48bcd0514cf303db0f2を追跡済み。作業ブランチの新IPAではない。IPA内部と実機は未検証。

Godot 4.7.2を継続。仕様の196判断の一意性、R85/R96/R107参照元hashを照合し、audit/v146-authority-index.jsonとv146-spec-baseline.jsonへ固定。これは設計索引であり本番マスターではない。旧rule_traceability.jsonはv1.33時点の歴史記録であり、最新承認索引はv146-authority-index.json。

## A01: 回帰

変更前に既存の人工編成23件・戦闘速度113件が成功。実際のv6保存/読込・ターン処理の人工試験を維持。街/移動/階段/カメラの操作記録、実セーブコピー、実機は未完。A00/A01全体を完了とはしない。

## A02: 実装した検証範囲

scripts/validation/master_envelope_validator.gdを追加。根拠C78-08、C83-01、ROUND_78_MASTER_SCHEMA.json common_master_fieldsとother_version_resolution、ROUND_83_SCHEMA_EXTENSION.json reference_contract。

- 明示schemaVersion、contentVersion、stable ID、ID/版重複、共通キー欠落、未承認状態、synthetic混入、非boolフラグ、未登録receipt、必須操作値の欠落と出典状態を検査。
- 明示された型付き参照先テーブルに対してID＋固定contentVersionがちょうど1件だけ解決されることを検査。最新版への自動fallbackなし。
- 読み取り専用。receiptの根拠/scopeは呼出側で事前検証が必要で、IDがあるだけで設計や個別値を承認しない。
- 本番loaderへ未接続。既存catalog、個体、保存、ゲーム操作を変更しない。

これは共通metadataと明示参照の部分検証で、全96型/式/単位/丸め/型別制約/全参照の自動発見/権利/テスト証跡/版manifest全体検査は未実装。productionEnabled=falseもmetadataとして受理するため、errorsが空でもproduction使用許可ではない。フィールドごとの完全provenance検証は今後の型adapterで追加する。

## 検証・不足

bash ci/test-headless.shで既存136件＋新規37件、計173件の人工/エンジン試験を実行。検証fixtureはtests/syntheticに隔離、tests/auditは.gdignoreでゲームのリソース走査から隔離。実データを作成/承認した意味ではない。

仕様同梱ROUND_107_SYNTHETIC_TEST.pyは旧原本DQM_original_spec_v1.45_round106.zipを要求しFileNotFoundErrorで停止。原本のないhash試験を再構成やskipで成功扱いしない。独立して196件の索引・参照元hashの整合を確認した。仕様原本のテストコードは変更なし。

ROUND_106_ACCEPTANCE_MATRIXの15領域の進捗はaudit/v146-acceptance-progress.json。V01/V02は部分、残りは未検収。G6/G7は閉鎖維持。必要な実セーブ/個別データ/正式ID/権利/実地形/実機は未登録として残す。

## 次工程・復帰

A02の型別adapterと版固定参照閉包→A03の原本非改変・別領域へのセーブ影移行→A04/A05の時計/原子取引へ進む。旧ゲーム操作は削除・置換しない。今回追加したvalidatorと人工suiteを外せば前工程に戻せ、実保存への移行操作は行っていない。
