# 霧枝の群島

まものを集めて育てるRPG。「若葉の丘」は3Dで探索できる。新規セーブで丘から始まる。南側の門から集落へ戻れる。集落と潮音の入り江は2Dで、3D戦闘はどのエリアでも遊べる。

## 操作と進行

- 画面左の方向パッドで移動する。右側の「走る」で切り替え、「ジャンプ」で跳ぶ。3Dフィールドの右半分で、ボタンのない場所をスワイプするとカメラを回せる。左で移動しながら、別の指でカメラ操作やジャンプができる。「カメラ設定」で高さを3段階から選んだり、上下のスワイプを反転したりできる。設定は自動で保存する。キーボードではWASD／矢印キー、Shift、Space。
- 丘ではモンスターが徘徊し、主人公を見つけると「！」を出して追ってくる。近くまで来るか、ぶつかると戦闘になる。地形や木の陰で視線を切れる。
- 仲間は最大3体で出撃する。「おまかせ攻撃」で全員が攻撃し、「個別に指示」で各メンバーの攻撃、技、防御を選べる。「技・呪文」には従来の強打があり、灯びれはホイミとメラも使える。ホイミは味方1体のHPを回復し、メラは敵1体に炎ダメージを与える。技・呪文は1体につき1戦で合計2回まで。HPを減らした野生のまものは仲間に誘える。捕獲、配合、レベル、編成と旧セーブを引き継ぐ。
- 丘の北側の番人を倒すと、集落の潮音の門が開く。集落の休憩所で回復し、工房で配合できる。

## 開発

Godot 4.7.2とPython 3を使用する。最初に `python3 ci/fetch_models.py` で固定バージョンのフリーモデルを取得し、Godotで `project.godot` を開く。初回の取得後はオフラインでも実行できる。GitHub Actionsも同じスクリプトでモデルのハッシュを検証してから、未署名のiOS IPAをビルドする。

## 素材

- 主人公と動きは Kay Lousberg の [KayKit Adventurers 1.0](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) の Rogue Hooded（CC0）。
- カエルとハチは Quaternius の [Easy Enemy Pack](https://quaternius.com/packs/easyenemy.html)、キツネとオオカミは [Ultimate Animated Animal Pack](https://quaternius.com/packs/ultimateanimatedanimals.html)（どちらもCC0）。配布用GLBは [Quaternius Showcase](https://github.com/trebeljahr/quaternius-showcase/blob/main/LICENSES.md) の変換版を使用。
- 樹木と岩は [Kenney Nature Kit](https://kenney.nl/assets/nature-kit)（CC0）。[ai-game-assets](https://github.com/syuhei176/ai-game-assets) のGLBを使用。
- アイコンは上記モデルをレンダリングしたもの。地形と遺跡、UI、効果音はプロジェクト内で生成する。
