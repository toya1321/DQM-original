# v1.61 段階実装1：既存シーンの住民会話

## 基準と変更

添付 START_HERE.md / 00_CODEX_START.md / AGENTS.md / STRICT_IMPLEMENTATION_CONTRACT.md / PRODUCTION_HANDOFF_V159.md / NPC_CONVERSATION_REVIEW_V161.md を読み、mainの914a1ae3f389ddc80a25fe2534a21991f94da780からcodex/v161-playableを作成。旧v1.46ブランチをmainへ上書きせず保持した。

同梱setup_project.pyで234素材をhash検証・配置。マルティナ/DQ11住民/フリーモデルは私用作業環境のみ。既存.gitignoreに従い公開Gitには追加しない。正式モンスターモデルと新規BGMは未受領として扱い、新たなモデル割当・音楽制作は行っていない。

DESIGN_V161のexisting_and_key_topics、settlement_topics、resident_conversationを変更せず収録し、入力hashをv161-inputs.jsonに記録。全1,469枠と28拠点の会話参照を読める共通selectorを実装。既存talk:area/index経路から生活話・夕方の話・利用可能な施設案内を接続。

会話は時刻・復旧フラグ・対象ごとの到達性/進行条件を検査する。城の新しい案内は歩行経路が明示的に確認された場合だけ、試練/依頼の手掛かりはconnectedと全条件が揃う場合だけ表示する。旧ridge/shoreフラグを新試練の解決フラグに推測変換しない。現controllerは時刻と既存の宿の利用可否のみ渡すため、新試練/依頼/城経路のヒントはまだ有効化しない。

同拠点で直前に聞いた共通文の重複は、別の生活話/繰り返し用本文/既存本文へ切り替える。明示的に選ぶ手掛かりは再表示可能。条件が揃った場合は「世間話」「冒険の手掛かり/寄り道の噂」「やめる」で選択できる。空の日常本文は選択肢を作らない。

施設の宿/交換/書庫/配合は既存の通常入口を維持。会話で受注/報酬/解放を確定しない。セーブschemaや個体・所持・取得済みフラグは変更しない。会話の重複履歴はセッション内だけで、旧セーブへ新しい必須キーを足さない。

## 検証

- Godot 4.7.2。setup後のimportでスクリプトエラーなし。sandboxのeditor socket listenエラーは記録し、エクスポート完了と区別。
- MONSTER_DATA/validate_bundle.py: 1,423体 / 911スキル / 8,322ノード / 408技 / 917特性名の入力検証PASS。全体の実ゲーム接続合格ではない。
- RUNTIME_COMBAT/audit.py --report: 408レコード / 5,194参照ノード / 1,656火力ケースPASS。本編の実戦検収とは別。
- bash ci/test-dialogue.sh: 共通selector3,027件＋controller統合9件、合計3,036件PASS。時刻境界/未接続先/取得済み/終章前後/手掛かり再表示/入力不変/別住民の共通文/施設入口を検査。fixtureと実保存領域を分離。
- 実画面: 隔離データで既存main.tscnを起動し、セリカ18:00の男の子の夕方本文と読みやすい折り返し、会話を閉じて探索へ戻る動作、タッチ「話す」から日常本文への切替を確認。画像は作業環境の/workspace/v161-evidence/serica-evening.pngに保持し、私用モデルの画像を公開Gitへ含めない。
- iOS用PCKを書出し。初回検査で.gdignoreだけではテストが混入することを発見し、exclude_filterにtests/*とdocs/*を明示。最終PCKを実際にGodotへ読み込み、会話データ3ファイル、loader、全1,469枠、テストファイル非収録の検査PASS。データのJSON/JSONLをinclude_filterへ明示し、source-onlyで動く状態と区別する。

再実行には引継ぎZIPの私用素材を先にsetupし、Godotでimportしてからbash ci/test-dialogue.shを実行する。表示テストはDQM_DIALOGUE_PREVIEW=1を指定しtests/synthetic/preview_dialogue.gdを隔離XDG領域で起動する。

## 残作業と復帰

既存シーンの生活会話を接続した段階。1,469人を全28拠点へ配置済みという意味ではない。朝/夜/復旧/終章の全実シーン検収、予定表、依頼受付、古聖堂の新試練、城の最新経路、全1,423体のruntime接続、本編〜クリア後は継続作業。正式モデル/BGMは後日受領する。

土台DQM_Original_Martina.ipaはSTART_HEREのLibrary参照で、この作業環境に実体未配置。PCKは生成したがIPA差替え・新規署名・iPhone17 Pro実機は未実施。正式な端末合格を宣言しない。

復帰はこの段階のソース/data/export変更のrevertで可能。実セーブを書き換える移行は行っていない。
