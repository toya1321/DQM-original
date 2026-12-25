extends RefCounted

const GROUPS := {
	"HP・MP回復": ["herb", "strong_herb", "choice_herb", "premium_herb", "dew", "magic_water"],
	"状態回復・蘇生": ["antidote", "moonwort", "needle", "cure", "revive"],
	"戦闘用": ["attack_boost", "spell_powder"],
	"おにく": ["monster_bait", "fruit", "bone_meat", "marbled_meat", "premium_meat", "rotten_meat", "mystery_meat", "choice_mystery"],
}

const ITEMS := {
	"herb": {"name": "やくそう", "kind": "hp", "amount": 30, "field": true, "description": "葉をすりつぶして傷口に当てる、旅の定番の薬草。", "tint": Color("#a7ed78")},
	"strong_herb": {"name": "上やくそう", "kind": "hp", "amount": 60, "field": true, "description": "薬効の強い葉を選び抜いた薬草。深い傷を手当てできる。", "tint": Color("#55f595")},
	"choice_herb": {"name": "特やくそう", "kind": "hp", "amount": 120, "field": true, "description": "薬効の強い葉だけを束ねた薬草。大きな傷を癒やす。", "tint": Color("#bde353")},
	"premium_herb": {"name": "特上やくそう", "kind": "hp", "amount": 240, "field": true, "description": "希少な葉で仕立てた、特に薬効の高い薬草。", "tint": Color("#83f9c4")},
	"dew": {"name": "まほうの小ビン", "kind": "mp", "amount": 10, "field": true, "description": "魔力を帯びた水を入れた小さなビン。少しだけ魔力を補える。", "tint": Color("#89e8ff")},
	"magic_water": {"name": "まほうのせいすい", "kind": "mp", "amount": 30, "field": true, "description": "澄んだ青い水に魔力が宿っている。呪文を続けて使いたいときに。", "tint": Color("#7fb7ff")},
	"antidote": {"name": "どくけしそう", "kind": "ailments", "clears": ["poison", "venom"], "effect": "仲間1体の毒・猛毒を治す", "description": "苦い汁が毒を打ち消す薬草。", "tint": Color("#a8efc7")},
	"moonwort": {"name": "まんげつそう", "kind": "ailments", "clears": ["paralyze"], "effect": "仲間1体のマヒを治す", "description": "月のように丸い葉を持つ薬草。しびれて動けない仲間に使う。", "tint": Color("#e2dc76")},
	"needle": {"name": "めざめのはり", "kind": "ailments", "clears": ["sleep", "confuse"], "effect": "仲間1体の眠り・混乱を治す", "description": "小さな刺激で眠気や意識の乱れを払う細い針。", "tint": Color("#d3d7ef")},
	"cure": {"name": "ばんのうぐすり", "kind": "cure", "effect": "仲間1体の状態異常・能力低下を治す", "description": "複数の薬草を調合した薬。悪い効果が重なった仲間に使える。", "tint": Color("#b4f8c8")},
	"revive": {"name": "せかいじゅのは", "kind": "revive", "field": true, "effect": "倒れた仲間1体を最大HPの半分で蘇生", "description": "世界樹の生命力を宿した葉。倒れた仲間を呼び戻す。", "tint": Color("#ffe683")},
	"attack_boost": {"name": "バイキルミン", "kind": "buff", "effect": "仲間1体の攻撃力を2～5ターン大きく上げる", "description": "飲むと力がみなぎる薬。戦闘中の打撃を強くする。", "tint": Color("#f1a85f")},
	"spell_powder": {"name": "まふうじのこな", "kind": "seal", "effect": "敵1体の呪文を封じる。相手の耐性で失敗することがある", "description": "呪文の詠唱を妨げる粉。呪文を多用する相手に投げて使う。", "tint": Color("#d4a0f3")},
	"monster_bait": {"name": "魔物のエサ", "kind": "bait", "boost": [5.0], "effect": "野生の敵1体がほんの少し仲間になりやすくなる", "description": "まものが好む小さな干し肉。スカウトに使う手頃なエサ。", "tint": Color("#dbad7e")},
	"fruit": {"name": "くんせいにく", "kind": "bait", "boost": [20.0], "effect": "野生の敵1体が少し仲間になりやすくなる", "description": "煙でじっくりいぶした香ばしい肉。", "tint": Color("#ffc163")},
	"bone_meat": {"name": "ほねつきにく", "kind": "bait", "boost": [40.0], "effect": "野生の敵1体が仲間になりやすくなる", "description": "骨のまわりまで旨みが詰まった肉。", "tint": Color("#ef9468")},
	"marbled_meat": {"name": "しもふりにく", "kind": "bait", "boost": [70.0], "effect": "野生の敵1体がかなり仲間になりやすくなる", "description": "細かな霜降りが入ったやわらかい肉。", "tint": Color("#fea4a1")},
	"premium_meat": {"name": "特上しもふりにく", "kind": "bait", "boost": [100.0], "effect": "野生の敵1体がとても仲間になりやすくなる", "description": "きめ細かな霜降りの中から選び抜いた極上の肉。", "tint": Color("#ffcd70")},
	"rotten_meat": {"name": "くさったにく", "kind": "bait", "boost": [5.0], "ailments": ["poison"], "effect": "野生の敵1体がほんの少し仲間になりやすくなる。毒にすることがある", "description": "酸っぱいにおいのする傷んだ肉。与えた相手に毒が回ることがある。", "tint": Color("#a8b870")},
	"mystery_meat": {"name": "なぞのにく", "kind": "bait", "boost": [5.0, 20.0, 40.0], "effect": "野生の敵1体が仲間になりやすくなる。効き目は与えるたびに変わる", "description": "包みの中身も味も不思議な肉。", "tint": Color("#cda8e1")},
	"choice_mystery": {"name": "なぞの上にく", "kind": "bait", "boost": [20.0, 40.0, 70.0], "ailments": ["sleep", "confuse", "paralyze"], "effect": "効き目が変わる肉。相手を状態異常にすることもある", "description": "上等な包みに入った不思議な肉。効き目にも癖がある。", "tint": Color("#d2a3fe")},
}

const CAMP_SUPPLIES := {"herb": 3, "monster_bait": 4, "antidote": 1, "moonwort": 1, "needle": 1}


static func effect_text(item: String) -> String:
	var data: Dictionary = ITEMS[item]
	if data.has("amount"):
		return "仲間1体の%sを%d回復" % [data["kind"].to_upper(), data["amount"]]
	return data["effect"]


static func icon(item: String) -> Texture2D:
	return load("res://assets/ui/items/%s.webp" % item) as Texture2D


static func icon_view(texture: Texture2D, side: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.custom_minimum_size = Vector2(side, side)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art
