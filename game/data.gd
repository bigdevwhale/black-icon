extends RefCounted

# Content Database for «Чёрная Икона» (Godot 4.5.1 Native Edition)

const SUITS := {
	"wax": {"name": "Воск", "icon": "candle"},
	"blood": {"name": "Кровь", "icon": "thread"},
	"bone": {"name": "Кость", "icon": "sword"},
	"mirror": {"name": "Зеркало", "icon": "mirror"},
	"swamp": {"name": "Болото", "icon": "blight"},
	"bell": {"name": "Звон", "icon": "bell"},
	"phobia": {"name": "Фобия", "icon": "eye"}
}

const SEALS := {
	"gold": {"id": "gold", "name": "Сусальное золото", "short": "Золото", "desc": "×1.5 к урону и оберегу карты; +1 Свет при розыгрыше."},
	"wax": {"id": "wax", "name": "Восковая печать", "short": "Воск", "desc": "Остаётся в руке в конце хода; даёт +3 Оберега."},
	"blood": {"id": "blood", "name": "Кровавая роса", "short": "Кровь", "desc": "-1 к цене Воли, пьёт 2 ОЗ, но за каждое убийство навсегда получает +2 к силе."},
	"glass": {"id": "glass", "name": "Чёрное стекло", "short": "Стекло ×2", "desc": "Срабатывает ДВАЖДЫ! Шанс 25% расколоться в Осколок зеркала."},
	"moss": {"id": "moss", "name": "Болотный мох", "short": "Мох", "desc": "+3 Порчи всем врагам и +3 к силе соседней карте в руке на этот бой."}
}

const KNOT_SYNERGIES := [
	{"a": "blood", "b": "wax", "id": "crimson_wax", "name": "Кипящий сургуч", "desc": "+4 Опалы цели и лечит 2 ОЗ", "fx": {"burn": 4, "heal": 2}},
	{"a": "blood", "b": "bone", "id": "marrow_knot", "name": "Костяной шов", "desc": "+5 урона и сшивает всех врагов нитью", "fx": {"dmg": 5, "threadAll": true}},
	{"a": "mirror", "b": "wax", "id": "candle_reflection", "name": "Свеча за стеклом", "desc": "Тянет 1 карту и даёт +4 Оберега", "fx": {"draw": 1, "ward": 4}},
	{"a": "swamp", "b": "blood", "id": "blooming_wound", "name": "Цветущая рана", "desc": "+5 Порчи цели и лечит 2 ОЗ", "fx": {"blight": 5, "heal": 2}},
	{"a": "bell", "b": "mirror", "id": "sunken_echo", "name": "Подводный набат", "desc": "Оцепенение цели и тянет 1 карту", "fx": {"daze": 1, "draw": 1}},
	{"a": "wax", "b": "bell", "id": "liturgy_chime", "name": "Чистый благовест", "desc": "+1 Свет, -10 Морока и +5 Оберега", "fx": {"light": 1, "madness": -10, "ward": 5}},
	{"a": "swamp", "b": "bone", "id": "peat_corpse", "name": "Торфяной оберег", "desc": "+4 Порчи всем и +4 Оберега", "fx": {"allBlight": 4, "ward": 4}},
	{"a": "mirror", "b": "blood", "id": "double_gaze", "name": "Двойной прищур", "desc": "Создаёт в руке Осколок зеркала (0 Воли)", "fx": {"addToken": "mirror_shard"}}
]

const DEFAULT_KNOT := {
	"id": "linen_cross",
	"name": "Крестовый стежок",
	"desc": "+3 к силе Химеры и +1 карта на Изнанке",
	"fx": {"bonusPower": 3, "drawOnIznanka": 1}
}

const CLASSES := [
	{
		"id": "iconographer", "name": "Иконописец", "sub": "Мастер почерневшего оклада",
		"cell": Vector2i(0, 0), "suit": "wax", "hp": 70, "light": 4, "madness": 15,
		"desc": "Золотит карты прямо в бою и обращает контраст Света с Изнанкой в сокрушительные чары.",
		"passive": "Карты с любой Печатью дают +3 к урону и Оберегу.",
		"relic_name": "Кисть с киноварью", "tool": "Кисть", "deed": "золото, Воля, Оберег",
		"relic_desc": "Раз за бой: +1 Воля, +6 Оберега и Позолота (×1.5) на сильнейшую карту, на которую хватает Воли.",
		"deck": ["board_strike", "board_strike", "board_strike", "linen_ward", "linen_ward", "gesso_board", "gold_leaf_stroke", "dark_varnish", "candle_prayer", "two_finger_sign"],
		"stitch": []
	},
	{
		"id": "stitcher", "name": "Красная Швея", "sub": "Веретенница узелковой крови",
		"cell": Vector2i(1, 0), "suit": "blood", "hp": 66, "light": 3, "madness": 20,
		"desc": "Сшивает расколотые иконы в могучие Химеры и связывает нечисть единой жильной нитью.",
		"passive": "Начинает с Химерой за 2 Воли. Первый шов карты без наценки. Каждая сшитая карта даёт +2 Оберега.",
		"relic_name": "Костяное веретено", "tool": "Веретено", "deed": "нить, карта, Оберег",
		"relic_desc": "Раз за бой: связать ВСЕХ врагов Алой Нитью (50% урона делится), вытянуть 1 карту и получить +6 Оберега.",
		"deck": ["board_strike", "board_strike", "linen_ward", "iron_thimble", "red_towel", "red_thread_lash", "red_thread_lash", "bone_needle_jab", "widow_shroud"],
		"stitch": ["board_strike", "bone_needle_jab"]
	},
	{
		"id": "candlebearer", "name": "Свечник", "sub": "Старовер неугасимого воска",
		"cell": Vector2i(2, 0), "suit": "wax", "hp": 70, "light": 5, "madness": 10,
		"desc": "Выжигает тьму медным кадилом, обращая лишние карты и страхи в Священный Пепел.",
		"passive": "При Свете ≥ 4 враги на Свету получают +2 Опалы каждый ход.",
		"relic_name": "Медное кадило", "tool": "Кадило", "deed": "+2 Света, +6 Оберега",
		"relic_desc": "Раз за бой: +2 Света, 5 Опалы всем врагам и +6 Оберега.",
		"deck": ["board_strike", "board_strike", "wax_drop", "linen_ward", "candle_stub", "wax_seal_guard", "censer_swing", "censer_swing", "immolation_psalm", "candle_prayer"],
		"stitch": []
	},
	{
		"id": "sineater", "name": "Грехоед", "sub": "Плакальщик у чёрной купели",
		"cell": Vector2i(0, 1), "suit": "mirror", "hp": 64, "light": 2, "madness": 25,
		"desc": "Пьёт чужие проклятия и собственные Фобии. На кровавой Изнанке его удары не знают пощады.",
		"passive": "+1 к урону за каждую Фобию в колоде. Чёрный припадок лечит 4 ОЗ.",
		"relic_name": "Чаша чёрной воды", "tool": "Чаша", "deed": "+4 ОЗ, +1 Воля",
		"relic_desc": "Раз за бой: поглотить Фобию из руки (или +20 Морока), +4 ОЗ и +1 Воля.",
		"deck": ["board_strike", "board_strike", "linen_ward", "funeral_bread", "sin_gulp", "sin_gulp", "mirror_gaze", "grave_earth", "penance_lash", "phobia_nycto"],
		"stitch": []
	},
	{
		"id": "whisperer", "name": "Шептунья", "sub": "Травница гиблых мхов",
		"cell": Vector2i(1, 1), "suit": "swamp", "hp": 66, "light": 2, "madness": 25,
		"desc": "Укрывает скит болотным туманом и проращивает сквозь врагов ядовитые споры во Тьме.",
		"passive": "Тьма для неё своя: враги во Тьме не бьют сильнее и получают +1 лишнюю Порчу от ваших чар.",
		"relic_name": "Пучок багульника", "tool": "Багульник", "deed": "5 Порчи всем, +1 Воля",
		"relic_desc": "Раз за бой: 5 Порчи всем врагам, -1 Свет и +1 Воля.",
		"deck": ["board_strike", "board_strike", "linen_ward", "linen_ward", "herb_knot", "marsh_spores", "marsh_spores", "black_dew_brew", "fog_veil", "witch_root"],
		"stitch": []
	},
	{
		"id": "bellringer", "name": "Звонарь", "sub": "Страж затопленной колокольни",
		"cell": Vector2i(2, 1), "suit": "bell", "hp": 72, "light": 3, "madness": 20,
		"desc": "Оглушает чудовищ медным набатом и копит сокрушительный резонанс каждой третьей картой.",
		"passive": "Каждая 3-я сыгранная за ход карта бьёт волной на 4 урона всем врагам.",
		"relic_name": "Язык колокола", "tool": "Колокол", "deed": "удар −40%, +1 карта",
		"relic_desc": "Раз за бой: наложить Оцепенение (-40% удара) на всех врагов и вытянуть 1 карту.",
		"deck": ["board_strike", "board_strike", "linen_ward", "linen_ward", "palm_on_bronze", "sunken_chime", "sunken_chime", "vow_of_silence", "iron_knell", "echo_shield"],
		"stitch": []
	}
]

# The second kit of each pilgrim: another tool and another starting deck, the law of the path stays.
# Every field here replaces the same field of the class (see kit_class in engine.gd).
const KITS := {
	"iconographer": {
		"relic_name": "Скребок левкасщика", "tool": "Скребок", "deed": "на другую сторону",
		"relic_desc": "Раз за бой: Морок станет 35 на Изнанке или 60 на Лике, и рука перевернётся. +8 Оберега, +1 Воля и 1 карта.",
		"deck": ["board_strike", "board_strike", "linen_ward", "linen_ward", "gesso_board", "dark_varnish", "dark_varnish", "reverse_perspective", "mirror_gaze", "gold_leaf_stroke"]
	},
	"stitcher": {
		"passive": "Первый шов карты без наценки Воли. Каждая сшитая карта даёт +2 Оберега.",
		"relic_name": "Портновские ножницы", "tool": "Ножницы", "deed": "сшить 2 карты, +1 карта",
		"relic_desc": "Раз за бой: сшить две левые карты руки в Химеру на этот бой (с наценкой в 1 Волю) и вытянуть 1 карту. Начальной Химеры нет.",
		"deck": ["board_strike", "board_strike", "linen_ward", "linen_ward", "bone_needle_jab", "board_strike", "skin_stitch", "red_thread_lash", "living_spool", "iron_thimble"],
		"stitch": []
	},
	"candlebearer": {
		"relic_name": "Медный гасильник", "tool": "Гасильник", "deed": "Свет → удар по всем",
		"relic_desc": "Раз за бой: свеча падает до 2, и каждый снятый Свет бьёт всех врагов на 6. +1 Воля и 1 карта.",
		"deck": ["board_strike", "board_strike", "wick_spear", "wick_spear", "last_ember", "wax_rain", "linen_ward", "candle_stub", "wax_seal_guard", "candle_prayer"]
	},
	"sineater": {
		"relic_name": "Поминальный рушник", "tool": "Рушник", "deed": "удар всем, −20 Морока",
		"relic_desc": "Раз за бой: 5 урона всем врагам и ещё по 3 за каждую Фобию в колоде. −20 Морока и +6 Оберега.",
		"deck": ["board_strike", "board_strike", "linen_ward", "ash_loaf", "funeral_bread", "whisper_confession", "whisper_confession", "penance_lash", "swallow_fear", "phobia_nycto"]
	},
	"whisperer": {
		"relic_name": "Берестяной туес с пиявками", "tool": "Пиявки", "deed": "Порча бьёт, +1 Воля",
		"relic_desc": "Раз за бой: вся Порча на врагах ранит их сразу и не убывает. Вы исцеляете 6 ОЗ, получаете +1 Волю и 1 карту.",
		"deck": ["board_strike", "board_strike", "linen_ward", "linen_ward", "herb_knot", "rot_bloom", "rot_bloom", "leech_kiss", "marsh_spores", "fog_step"]
	},
	"bellringer": {
		"relic_name": "Кованая цепь набата", "tool": "Цепь", "deed": "Оберег бьёт всех",
		"relic_desc": "Раз за бой: +10 Оберега, затем удар по всем врагам на половину вашего Оберега.",
		"deck": ["board_strike", "board_strike", "linen_ward", "linen_ward", "palm_on_bronze", "bell_ram", "torn_tongue", "torn_tongue", "echo_shield", "sunken_chime"]
	}
}

# Every card maps to (atlas_idx, col, row) in cards1.jpg / cards2.jpg (4x4) cards3.jpg / cards4.jpg (3x3) and cards5.jpg (3x2)
# "found": true — offered only after its entry in discoveries.gd is reached
const CARDS := {
	"board_strike": {"id": "board_strike", "cost": 1, "suit": "bone", "art": [1, 0, 0], "rarity": "basic", "target": "enemy",
		"face": {"name": "Удар окладом", "fx": {"dmg": 7}},
		"reverse": {"name": "Раскол доски", "fx": {"dmg": 11, "madness": 6}},
		"lore": "Старая лиственница тяжелее железа, когда из-под олифы глядит чужое око."},
	"linen_ward": {"id": "linen_ward", "cost": 1, "suit": "wax", "art": [1, 1, 0], "rarity": "basic", "target": "self",
		"face": {"name": "Льняной оберег", "fx": {"ward": 6, "madness": -4}},
		"reverse": {"name": "Саван морока", "fx": {"ward": 9, "allBlight": 2, "madness": 5}},
		"lore": "Красный крест по домотканому льну держит удар до первых петухов."},
	"candle_prayer": {"id": "candle_prayer", "cost": 1, "suit": "wax", "art": [1, 2, 0], "rarity": "common", "target": "self",
		"face": {"name": "Тёплая свеча", "fx": {"light": 1, "ward": 5, "draw": 1, "madness": -8}},
		"reverse": {"name": "Чёрный огарок", "fx": {"light": -1, "will": 1, "draw": 2, "madness": 8}},
		"lore": "Пчелиный воск плачет золотом, пока ветер из проруби не задует фитиль."},
	"gold_leaf_stroke": {"id": "gold_leaf_stroke", "cost": 1, "suit": "wax", "art": [1, 3, 0], "rarity": "common", "target": "enemy",
		"face": {"name": "Золотой росчерк", "fx": {"dmg": 8, "lightBonus": 5, "gildHand": 1}},
		"reverse": {"name": "Ложный нимб", "fx": {"dmg": 13, "burn": 4, "madness": 8}},
		"lore": "Тончайший листок сусального золота режет нечисть острее бритвы."},
	"dark_varnish": {"id": "dark_varnish", "cost": 1, "suit": "mirror", "art": [1, 0, 1], "rarity": "common", "target": "enemy",
		"face": {"name": "Тёмная олифа", "fx": {"dmg": 6, "darkBonus": 7, "madness": 12}},
		"reverse": {"name": "Взгляд из доски", "fx": {"dmg": 12, "darkBonus": 8, "heal": 2}},
		"lore": "Восемьдесят лет олифа темнеет — а на девяностый начинает видеть."},
	"two_finger_sign": {"id": "two_finger_sign", "cost": 2, "suit": "wax", "art": [1, 1, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Двуперстие", "fx": {"dmg": 13, "ward": 7, "lightBonus": 6}},
		"reverse": {"name": "Перст Судии", "fx": {"allDmg": 14, "burn": 5, "madness": 10}},
		"lore": "Старый чин не прощает тех, кто пришёл из-за замёрзшего моря."},
	"red_thread_lash": {"id": "red_thread_lash", "cost": 1, "suit": "blood", "art": [1, 2, 1], "rarity": "common", "target": "enemy",
		"face": {"name": "Красная нить", "fx": {"dmg": 7, "threadTarget": true, "draw": 1}},
		"reverse": {"name": "Жильная петля", "fx": {"dmg": 11, "threadAll": true, "selfDmg": 1}},
		"lore": "Кого красной ниткой сшили, те одной раной истекают."},
	"bone_needle_jab": {"id": "bone_needle_jab", "cost": 1, "suit": "bone", "art": [1, 3, 1], "rarity": "common", "target": "enemy",
		"face": {"name": "Костяная игла", "fx": {"dmg": 9, "scaleStitches": 4}},
		"reverse": {"name": "Игла под ноготь", "fx": {"dmg": 13, "scaleStitches": 6, "madness": 7}},
		"lore": "Выточена из щучьей челюсти и заговорена на семь швов."},
	"widow_shroud": {"id": "widow_shroud", "cost": 1, "suit": "blood", "art": [1, 0, 2], "rarity": "uncommon", "target": "self",
		"face": {"name": "Вдовий плат", "fx": {"ward": 9, "threadAll": true}},
		"reverse": {"name": "Багряная кудель", "fx": {"ward": 7, "allDmg": 7, "threadAll": true, "madness": 6}},
		"lore": "Сорок зим плат хранили в сундуке, не вынимая на белый свет."},
	"wax_seal_guard": {"id": "wax_seal_guard", "cost": 1, "suit": "wax", "art": [1, 1, 2], "rarity": "common", "target": "self",
		"face": {"name": "Восковой заслон", "fx": {"ward": 9, "light": 1}},
		"reverse": {"name": "Кипящий воск", "fx": {"ward": 7, "allBurn": 5}},
		"lore": "Семь крестовых печатей запирают порог от ночного гостя."},
	"censer_swing": {"id": "censer_swing", "cost": 1, "suit": "wax", "art": [1, 2, 2], "rarity": "common", "target": "enemy",
		"face": {"name": "Взмах кадила", "fx": {"dmg": 6, "burn": 5, "lightBonus": 4}},
		"reverse": {"name": "Угарный дым", "fx": {"allDmg": 7, "allBurn": 5, "madness": 7}},
		"lore": "Смола можжевельника горит багрово, когда рядом нежить."},
	"immolation_psalm": {"id": "immolation_psalm", "cost": 1, "suit": "blood", "art": [1, 3, 2], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Гарь скита", "fx": {"burnHandCard": true, "dmg": 14, "light": 1, "addToken": "sacred_ash"}},
		"reverse": {"name": "Самосожжение", "fx": {"burnHandCard": true, "allDmg": 17, "selfDmg": 2, "addToken": "sacred_ash"}},
		"lore": "Староверы запирали двери изнутри и пели до последнего бревна."},
	"sin_gulp": {"id": "sin_gulp", "cost": 1, "suit": "mirror", "art": [1, 0, 3], "rarity": "common", "target": "enemy",
		"face": {"name": "Глоток греха", "fx": {"dmg": 8, "madness": 14, "heal": 2}},
		"reverse": {"name": "Пир плакальщика", "fx": {"dmg": 11, "heal": 1, "scalePhobias": 2}},
		"lore": "Вода с обмытой доски горька, как полынь, и черна, как дёготь."},
	"mirror_gaze": {"id": "mirror_gaze", "cost": 1, "suit": "mirror", "art": [1, 1, 3], "rarity": "common", "target": "self",
		"face": {"name": "Зеркало в проруби", "fx": {"ward": 6, "draw": 1, "madness": 12, "addToken": "mirror_shard"}},
		"reverse": {"name": "Тот, кто за стеклом", "fx": {"ward": 8, "draw": 2, "addToken": "mirror_shard"}},
		"lore": "Не гляди в чёрную полынью со свечой — выйдет суженый без лица."},
	"grave_earth": {"id": "grave_earth", "cost": 1, "suit": "bone", "art": [1, 2, 3], "rarity": "common", "target": "self",
		"face": {"name": "Горсть земли", "fx": {"consumePhobia": true, "ward": 8, "heal": 3}},
		"reverse": {"name": "Могильный хлад", "fx": {"consumePhobia": true, "ward": 11, "allBlight": 4}},
		"lore": "Мёрзлая земля за пазухой глушит любой страх."},
	"penance_lash": {"id": "penance_lash", "cost": 2, "suit": "blood", "art": [1, 3, 3], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Вериги", "fx": {"dmg": 14, "scalePhobias": 4, "ward": 5}},
		"reverse": {"name": "Кровавый канон", "fx": {"dmg": 18, "scalePhobias": 4, "selfDmg": 2, "heal": 3}},
		"lore": "Кованые цепи носили под рубахой тридцать лет без сна."},
	"marsh_spores": {"id": "marsh_spores", "cost": 1, "suit": "swamp", "art": [2, 0, 0], "rarity": "common", "target": "enemy",
		"face": {"name": "Болотная пыль", "fx": {"dmg": 4, "blight": 5}},
		"reverse": {"name": "Чёрные споры", "fx": {"dmg": 5, "blight": 8, "madness": 5}},
		"lore": "Вдохнёшь жёлтую пыльцу над трясиной — к утру прорастёшь мхом."},
	"black_dew_brew": {"id": "black_dew_brew", "cost": 1, "suit": "swamp", "art": [2, 1, 0], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Отвар багульника", "fx": {"blight": 6, "doubleBlightDark": true}},
		"reverse": {"name": "Трупное цветение", "fx": {"blight": 7, "doubleBlightAll": true, "selfDmg": 2}},
		"lore": "От багульника голова чугунная, а болотная гниль закипает вдвое."},
	"fog_veil": {"id": "fog_veil", "cost": 1, "suit": "swamp", "art": [2, 2, 0], "rarity": "common", "target": "self",
		"face": {"name": "Белый туман", "fx": {"ward": 7, "light": -1, "allBlight": 3}},
		"reverse": {"name": "Гиблая топь", "fx": {"ward": 10, "allBlight": 5, "madness": 6}},
		"lore": "Ни зги не видать — только хлюпает чёрная вода под половицами."},
	"witch_root": {"id": "witch_root", "cost": 0, "suit": "swamp", "art": [2, 3, 0], "rarity": "uncommon", "target": "self",
		"face": {"name": "Плакун-трава", "fx": {"will": 1, "draw": 1, "heal": 2, "exhaust": true}},
		"reverse": {"name": "Разрыв-трава", "fx": {"will": 2, "draw": 2, "selfDmg": 2, "exhaust": true}},
		"lore": "Корень вырывают в полночь без железа, пока он кричит."},
	"sunken_chime": {"id": "sunken_chime", "cost": 1, "suit": "bell", "art": [2, 0, 1], "rarity": "common", "target": "enemy",
		"face": {"name": "Дальний благовест", "fx": {"dmg": 8, "daze": 1}},
		"reverse": {"name": "Набат из-подо льда", "fx": {"allDmg": 10, "daze": 1, "madness": 7}},
		"lore": "Колокольня ушла под воду сто лет назад, а по пятницам всё звонит."},
	"vow_of_silence": {"id": "vow_of_silence", "cost": 1, "suit": "bell", "art": [2, 1, 1], "rarity": "common", "target": "self",
		"face": {"name": "Обет безмолвия", "fx": {"ward": 9, "madness": -10, "nextTurnWill": 1}},
		"reverse": {"name": "Немой крик", "fx": {"ward": 11, "allDmg": 6, "nextTurnWill": 1}},
		"lore": "Молчальник копит гул под рёбрами, как треснувший колокол."},
	"iron_knell": {"id": "iron_knell", "cost": 2, "suit": "bell", "art": [2, 2, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Чугунный удар", "fx": {"dmg": 16, "daze": 1, "lightBonus": 6}},
		"reverse": {"name": "Расколотый набат", "fx": {"dmg": 23, "allDmg": 6, "madness": 10}},
		"lore": "От первого же удара лёд на Белом море трескается до дна."},
	"echo_shield": {"id": "echo_shield", "cost": 1, "suit": "bell", "art": [3, 2, 0], "rarity": "common", "target": "self",
		"face": {"name": "Медный гул", "fx": {"ward": 7, "draw": 1}},
		"reverse": {"name": "Звон в висках", "fx": {"ward": 6, "draw": 2, "will": 1, "madness": 10}},
		"lore": "Медь ещё долго гудит в темноте, отгоняя мелкую мошкару и бесов."},
	"northern_aurora": {"id": "northern_aurora", "cost": 0, "suit": "mirror", "art": [2, 3, 1], "rarity": "rare", "target": "self",
		"face": {"name": "Сполохи зари", "fx": {"will": 2, "draw": 2, "light": 1, "exhaust": true}},
		"reverse": {"name": "Кровавое сияние", "fx": {"will": 2, "draw": 3, "allBurn": 5, "exhaust": true}},
		"lore": "Когда небо горит алым, поморы запирают ставни на железный крюк."},
	"silver_sickle": {"id": "silver_sickle", "cost": 1, "suit": "bone", "art": [2, 0, 2], "rarity": "common", "target": "enemy",
		"face": {"name": "Полуночный серп", "fx": {"dmg": 9, "darkBonus": 6}},
		"reverse": {"name": "Жатва полудницы", "fx": {"allDmg": 12, "heal": 2, "madness": 6}},
		"lore": "Зазубренный серп жнёт не рожь, а тени за спиной."},
	"birch_bark_mask": {"id": "birch_bark_mask", "cost": 1, "suit": "bone", "art": [2, 1, 2], "rarity": "common", "target": "self",
		"face": {"name": "Берестяная личина", "fx": {"ward": 8, "madness": 8, "draw": 1}},
		"reverse": {"name": "Лик лешего", "fx": {"ward": 12, "allBlight": 3}},
		"lore": "В берестяной харе лесной хозяин принимает путника за своего."},
	"rowan_cross": {"id": "rowan_cross", "cost": 1, "suit": "wax", "art": [2, 2, 2], "rarity": "common", "target": "self",
		"face": {"name": "Рябиновый крест", "fx": {"ward": 7, "heal": 3, "light": 1, "madness": -10}},
		"reverse": {"name": "Сухая рябина", "fx": {"ward": 8, "allBurn": 5, "heal": 2}},
		"lore": "Мёрзлая рябина сладка после первой метели и хранит от сглаза."},
	"wolf_jaw_trap": {"id": "wolf_jaw_trap", "cost": 2, "suit": "bone", "art": [2, 3, 2], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Волчий капкан", "fx": {"dmg": 15, "daze": 1, "threadTarget": true}},
		"reverse": {"name": "Звериный оскал", "fx": {"dmg": 22, "heal": 4, "madness": 8}},
		"lore": "Зубья кованы из старых церковных гвоздей."},
	"six_winged_icon": {"id": "six_winged_icon", "cost": 2, "suit": "wax", "art": [2, 0, 3], "rarity": "rare", "target": "self",
		"face": {"name": "Шестикрылый оклад", "fx": {"ward": 12, "allBurn": 6, "light": 2, "draw": 1}},
		"reverse": {"name": "Чёрный Серафим", "fx": {"allDmg": 20, "allBurn": 6, "will": 1, "madness": 12}},
		"lore": "Под шестью медными крыльями скрыто то, чему нельзя молиться."},
	"crimson_stitchery": {"id": "crimson_stitchery", "cost": 1, "suit": "blood", "art": [3, 0, 0], "rarity": "rare", "target": "enemy",
		"face": {"name": "Живой шов", "fx": {"dmg": 11, "heal": 4, "threadAll": true, "draw": 1}},
		"reverse": {"name": "Кровавое шитьё", "fx": {"allDmg": 15, "heal": 5, "threadAll": true}},
		"lore": "Нитка сама ищет иглу и стягивает чужие раны."},
	"black_ice_hole": {"id": "black_ice_hole", "cost": 2, "suit": "mirror", "art": [2, 2, 3], "rarity": "rare", "target": "enemy",
		"face": {"name": "Чёрная полынья", "fx": {"dmg": 16, "darkBonus": 12, "daze": 1, "light": -1}},
		"reverse": {"name": "Зов со дна моря", "fx": {"allDmg": 22, "allBlight": 6, "daze": 1}},
		"lore": "Из незамерзающей проруби тянет солёной бездной."},

	# Found between pilgrimages
	"leech_jar": {"id": "leech_jar", "found": true, "cost": 1, "suit": "swamp", "art": [3, 1, 2], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Банка пиявок", "fx": {"blight": 5, "heal": 3}},
		"reverse": {"name": "Голодные пиявки", "fx": {"blight": 9, "heal": 4, "madness": 8}},
		"lore": "Знахарь клялся, что они пьют только дурную кровь."},
	"bear_paw": {"id": "bear_paw", "found": true, "cost": 2, "suit": "bone", "art": [3, 2, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Медвежья лапа", "fx": {"dmg": 17, "ward": 6}},
		"reverse": {"name": "Шатун", "fx": {"allDmg": 16, "ward": 4, "madness": 9}},
		"lore": "Сушёную лапу вешают в хлеву, и по ночам она сжимает когти."},
	"blood_knot": {"id": "blood_knot", "found": true, "cost": 1, "suit": "blood", "art": [3, 0, 2], "rarity": "uncommon", "target": "self",
		"face": {"name": "Кровный узел", "fx": {"ward": 7, "threadAll": true, "nextTurnWill": 1}},
		"reverse": {"name": "Удавка рода", "fx": {"allDmg": 9, "threadAll": true, "nextTurnWill": 1, "selfDmg": 2}},
		"lore": "Таким узлом вяжут побратимов. Развязать его можно только ножом."},
	"frozen_tear": {"id": "frozen_tear", "found": true, "cost": 1, "suit": "mirror", "art": [3, 1, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Мёрзлая слеза", "fx": {"dmg": 8, "draw": 1, "madness": -12}},
		"reverse": {"name": "Ледяной плач", "fx": {"dmg": 14, "allBlight": 3, "selfDmg": 1}},
		"lore": "Кто плачет на Белом море, носит слёзы в кармане до весны."},
	"bell_tongue": {"id": "bell_tongue", "found": true, "cost": 1, "suit": "bell", "art": [3, 2, 2], "rarity": "rare", "target": "enemy",
		"face": {"name": "Язык колокола", "fx": {"dmg": 11, "daze": 1, "draw": 1}},
		"reverse": {"name": "Вырванный язык", "fx": {"allDmg": 13, "daze": 2, "madness": 8}},
		"lore": "Опальному колоколу рвали язык и ссылали его в Сибирь."},
	"forty_candles": {"id": "forty_candles", "found": true, "cost": 2, "suit": "wax", "art": [3, 0, 1], "rarity": "rare", "target": "self",
		"face": {"name": "Сорокоуст", "fx": {"ward": 14, "light": 2, "heal": 4, "madness": -10}},
		"reverse": {"name": "Поминальный жар", "fx": {"ward": 9, "allBurn": 9, "draw": 1, "madness": 8}},
		"lore": "Сорок свечей за упокой. Одна из них уже ваша."},

	# One card of each pilgrim's own trade, only in the starting deck; painted on cards5.jpg (3x2)
	"gesso_board": {"id": "gesso_board", "cost": 1, "suit": "wax", "art": [5, 0, 0], "rarity": "basic", "target": "self",
		"face": {"name": "Белый левкас", "fx": {"ward": 5, "gildHand": 1}},
		"reverse": {"name": "Чёрный левкас", "fx": {"ward": 7, "gildHand": 1, "madness": 6}},
		"lore": "Семь слоёв мела на рыбьем клею. Под восьмым уже кто-то смотрит."},
	"iron_thimble": {"id": "iron_thimble", "cost": 1, "suit": "blood", "art": [5, 1, 0], "rarity": "basic", "target": "enemy",
		"face": {"name": "Железный напёрсток", "fx": {"dmg": 4, "ward": 5, "threadTarget": true}},
		"reverse": {"name": "Проколотый палец", "fx": {"dmg": 7, "ward": 6, "threadTarget": true, "selfDmg": 1}},
		"lore": "Мать носила его на живой руке, бабка на мёртвой."},
	"candle_stub": {"id": "candle_stub", "cost": 1, "suit": "wax", "art": [5, 2, 0], "rarity": "basic", "target": "self",
		"face": {"name": "Огарок в ладони", "fx": {"ward": 5, "light": 1, "allBurn": 2}},
		"reverse": {"name": "Обожжённая ладонь", "fx": {"ward": 5, "allBurn": 5, "selfDmg": 1}},
		"lore": "Ветер гасит свечу, но не того, кто её прикрыл."},
	"funeral_bread": {"id": "funeral_bread", "cost": 1, "suit": "mirror", "art": [5, 0, 1], "rarity": "basic", "target": "self",
		"face": {"name": "Поминальный кусок", "fx": {"ward": 7, "heal": 2, "madness": 10}},
		"reverse": {"name": "Чужая вина", "fx": {"ward": 9, "heal": 2, "madness": 4}},
		"lore": "Съел хлеб с груди покойного — съел и то, что он натворил."},
	"herb_knot": {"id": "herb_knot", "cost": 1, "suit": "swamp", "art": [5, 1, 1], "rarity": "basic", "target": "self",
		"face": {"name": "Заговор на узел", "fx": {"ward": 5, "allBlight": 2}},
		"reverse": {"name": "Развязанный узел", "fx": {"ward": 6, "allBlight": 4, "madness": 5}},
		"lore": "Три узла на хворь, четвёртый на того, кто развяжет."},
	"palm_on_bronze": {"id": "palm_on_bronze", "cost": 1, "suit": "bell", "art": [5, 2, 1], "rarity": "basic", "target": "enemy",
		"face": {"name": "Ладонь на меди", "fx": {"ward": 5, "daze": 1}},
		"reverse": {"name": "Дрожь в костях", "fx": {"ward": 4, "dmg": 6, "daze": 1, "madness": 5}},
		"lore": "Пока ладонь лежит на колоколе, он молчит. Дрожь уходит в кость."},

	# Cheap tricks and heavy blows: prices other than 1 Will, painted on cards4.jpg (3x3)
	"poppy_seed": {"id": "poppy_seed", "cost": 0, "suit": "swamp", "art": [4, 0, 0], "rarity": "common", "target": "enemy",
		"face": {"name": "Горсть мака", "fx": {"dmg": 3, "madness": -2}},
		"reverse": {"name": "Сонное зерно", "fx": {"dmg": 5, "blight": 1, "madness": 4}},
		"lore": "Пока нечисть не пересчитает все зёрна, за порог ей хода нет."},
	"wax_drop": {"id": "wax_drop", "cost": 0, "suit": "wax", "art": [4, 1, 0], "rarity": "common", "target": "self",
		"face": {"name": "Капля воска", "fx": {"ward": 3}},
		"reverse": {"name": "Жгучая капля", "fx": {"ward": 2, "allBurn": 3, "madness": 4}},
		"lore": "Одна капля на ладонь, и пальцы уже не дрожат."},
	"sheepskin_coat": {"id": "sheepskin_coat", "cost": 0, "suit": "mirror", "art": [4, 2, 0], "rarity": "uncommon", "target": "self",
		"face": {"name": "Тулуп наизнанку", "fx": {"madness": 25, "draw": 1, "exhaust": true}},
		"reverse": {"name": "Тулуп налицо", "fx": {"madness": -25, "draw": 1, "exhaust": true}},
		"lore": "Заплутал в бору — выверни тулуп: увидишь того, кто водит."},
	"birch_box": {"id": "birch_box", "cost": 2, "suit": "bone", "art": [4, 0, 1], "rarity": "uncommon", "target": "self",
		"face": {"name": "Берестяной короб", "fx": {"ward": 15, "nextTurnWill": 1}},
		"reverse": {"name": "Короб шорохов", "fx": {"ward": 17, "allBlight": 4, "madness": 7}},
		"lore": "Не садись на пенёк и не спрашивай, кто в коробе дышит."},
	"red_towel": {"id": "red_towel", "cost": 2, "suit": "blood", "art": [4, 1, 1], "rarity": "uncommon", "target": "self",
		"face": {"name": "Обетный рушник", "fx": {"ward": 11, "threadAll": true, "draw": 1}},
		"reverse": {"name": "Рушник удавленника", "fx": {"allDmg": 13, "threadAll": true, "selfDmg": 2}},
		"lore": "Повязан на крест за живых. Развязывать его приходят другие."},
	"viper_knot": {"id": "viper_knot", "cost": 2, "suit": "swamp", "art": [4, 2, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Гадючий клубок", "fx": {"dmg": 8, "blight": 9}},
		"reverse": {"name": "Змеиная свадьба", "fx": {"dmg": 10, "blight": 13, "madness": 8}},
		"lore": "На Воздвиженье гады сползаются в один узел и шепчутся о людях."},
	"great_bell": {"id": "great_bell", "cost": 3, "suit": "bell", "art": [4, 0, 2], "rarity": "rare", "target": "enemy",
		"face": {"name": "Большой колокол", "fx": {"allDmg": 25, "daze": 1}},
		"reverse": {"name": "Безъязыкий рёв", "fx": {"allDmg": 34, "daze": 1, "madness": 12}},
		"lore": "Его поднимали всем посадом. Опускался он сам."},
	"pine_coffin": {"id": "pine_coffin", "cost": 3, "suit": "bone", "art": [4, 1, 2], "rarity": "rare", "target": "self",
		"face": {"name": "Домовина", "fx": {"ward": 24, "heal": 5, "madness": -10}},
		"reverse": {"name": "Стук изнутри", "fx": {"ward": 22, "allDmg": 14, "madness": 6}},
		"lore": "Старики долбили её загодя и спали в ней, чтобы смерть привыкла."},
	"fire_baptism": {"id": "fire_baptism", "cost": 3, "suit": "wax", "art": [4, 2, 2], "rarity": "rare", "target": "enemy",
		"face": {"name": "Огненное крещение", "fx": {"dmg": 35, "burn": 9, "light": 1}},
		"reverse": {"name": "Гарь до небес", "fx": {"dmg": 46, "allBurn": 9, "selfDmg": 3}},
		"lore": "Двери заложили изнутри. Пели до самой крыши."},

	# Offered only to their own pilgrim ("own"); painted on cards6.jpg - cards10.jpg (3x2)
	"gold_dust": {"id": "gold_dust", "own": "iconographer", "cost": 1, "suit": "wax", "art": [6, 0, 0], "rarity": "common", "target": "self",
		"face": {"name": "Золотая пыль", "fx": {"ward": 5, "draw": 1, "gildHand": 1}},
		"reverse": {"name": "Сусальный туман", "fx": {"draw": 2, "gildHand": 1, "madness": 8}},
		"lore": "У позолотчика и после смерти в складках ладоней светает."},
	"cinnabar_line": {"id": "cinnabar_line", "own": "iconographer", "cost": 1, "suit": "blood", "art": [6, 1, 0], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Киноварная черта", "fx": {"dmg": 8, "perSealed": 4}},
		"reverse": {"name": "Кровавая разметка", "fx": {"dmg": 12, "perSealed": 5, "madness": 6}},
		"lore": "Через киноварную черту на пороге тень перешагивает отдельно от хозяина."},
	"reverse_perspective": {"id": "reverse_perspective", "own": "iconographer", "cost": 1, "suit": "mirror", "art": [6, 2, 0], "rarity": "uncommon", "target": "self",
		"face": {"name": "Обратная перспектива", "fx": {"ward": 8, "draw": 1, "madness": 16}},
		"reverse": {"name": "Точка схода", "fx": {"ward": 10, "draw": 1, "madness": -20}},
		"lore": "Чем дальше в глубь образа уходит дорога, тем просторнее на ней саням."},
	"burning_oil": {"id": "burning_oil", "own": "iconographer", "cost": 2, "suit": "wax", "art": [6, 0, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Горящая олифа", "fx": {"dmg": 11, "burn": 8}},
		"reverse": {"name": "Пожар в мастерской", "fx": {"allDmg": 10, "allBurn": 8, "madness": 8}},
		"lore": "Когда на образе вспыхнула олифа, в писаных избах затопили печи."},
	"blank_face": {"id": "blank_face", "own": "iconographer", "cost": 2, "suit": "wax", "art": [6, 1, 1], "rarity": "rare", "target": "self",
		"face": {"name": "Ненаписанный лик", "fx": {"ward": 13, "gildHand": 2}},
		"reverse": {"name": "Стёртый лик", "fx": {"allDmg": 13, "gildHand": 2, "madness": 8}},
		"lore": "Где мастер оставил чистый левкас, там к утру отпечаталась чья-то щека."},
	"living_spool": {"id": "living_spool", "own": "stitcher", "cost": 0, "suit": "blood", "art": [6, 2, 1], "rarity": "common", "target": "self",
		"face": {"name": "Живая катушка", "fx": {"threadAll": true, "draw": 1, "exhaust": true}},
		"reverse": {"name": "Голодная катушка", "fx": {"allDmg": 4, "threadAll": true, "draw": 1, "madness": 4, "exhaust": true}},
		"lore": "На ночь катушку клали в рукавицу, чтоб по избе не бегала."},
	"skin_stitch": {"id": "skin_stitch", "own": "stitcher", "cost": 1, "suit": "blood", "art": [7, 0, 0], "rarity": "common", "target": "self",
		"face": {"name": "Шов по коже", "fx": {"ward": 8, "heal": 3}},
		"reverse": {"name": "Рваный шов", "fx": {"ward": 9, "allDmg": 6, "selfDmg": 2}},
		"lore": "Марфа по старому шву на запястье узнала свою работу ещё с моровой зимы."},
	"rag_twin": {"id": "rag_twin", "own": "stitcher", "cost": 1, "suit": "mirror", "art": [7, 1, 0], "rarity": "uncommon", "target": "self",
		"face": {"name": "Тряпичная кукла", "fx": {"sewHand": true, "draw": 1, "exhaust": true}},
		"reverse": {"name": "Кукла без лица", "fx": {"sewHand": true, "draw": 2, "madness": 8, "exhaust": true}},
		"lore": "Кукле из хозяйской рубахи полагалось стелить у печи, где спал хозяин."},
	"tailor_shears": {"id": "tailor_shears", "own": "stitcher", "cost": 2, "suit": "bone", "art": [7, 2, 0], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Портняжные ножницы", "fx": {"dmg": 13, "scaleStitches": 5}},
		"reverse": {"name": "Ножницы по живому", "fx": {"dmg": 19, "scaleStitches": 7, "selfDmg": 2}},
		"lore": "В доме покойного ножницы связывали за кольца, чтоб не кроили ночью."},
	"common_shroud": {"id": "common_shroud", "own": "stitcher", "cost": 2, "suit": "blood", "art": [7, 0, 1], "rarity": "rare", "target": "self",
		"face": {"name": "Саван на всех", "fx": {"ward": 12, "allDmg": 9, "threadAll": true}},
		"reverse": {"name": "Общая могила", "fx": {"allDmg": 18, "heal": 3, "threadAll": true}},
		"lore": "В моровую зиму у савана знали, где начало, а до края так и не дошили."},
	"wick_spear": {"id": "wick_spear", "own": "candlebearer", "cost": 1, "suit": "wax", "art": [7, 1, 1], "rarity": "common", "target": "enemy",
		"face": {"name": "Фитиль-копьё", "fx": {"dmg": 8, "burn": 3, "lightBonus": 3}},
		"reverse": {"name": "Чадящее копьё", "fx": {"dmg": 12, "burn": 5, "light": -1}},
		"lore": "Старец выдернул из свечи фитиль, а за ним из воска вышло железное остриё."},
	"wax_rain": {"id": "wax_rain", "own": "candlebearer", "cost": 1, "suit": "wax", "art": [7, 2, 1], "rarity": "common", "target": "self",
		"face": {"name": "Восковой дождь", "fx": {"ward": 5, "allBurn": 5}},
		"reverse": {"name": "Жгучий ливень", "fx": {"allBurn": 8, "selfDmg": 1}},
		"lore": "После воскового дождя на елях до весны горели кончики иголок."},
	"last_ember": {"id": "last_ember", "own": "candlebearer", "cost": 1, "suit": "wax", "art": [8, 0, 0], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Последний уголь", "fx": {"dmg": 6, "detonate": true}},
		"reverse": {"name": "Уголь за пазухой", "fx": {"dmg": 9, "allBurn": 3, "detonate": true, "madness": 6}},
		"lore": "Уголь с родного пепелища везли за пазухой, и он всю дорогу грелся о сердце."},
	"burning_vow": {"id": "burning_vow", "own": "candlebearer", "cost": 2, "suit": "wax", "art": [8, 1, 0], "rarity": "uncommon", "target": "self",
		"face": {"name": "Горящий обет", "fx": {"ward": 12, "light": 2, "nextTurnWill": 1}},
		"reverse": {"name": "Обет пепла", "fx": {"ward": 10, "allBurn": 8, "nextTurnWill": 1, "selfDmg": 2}},
		"lore": "Сгорела грамота с обетом, а буквы ещё долго тлели на языке."},
	"host_of_candles": {"id": "host_of_candles", "own": "candlebearer", "cost": 3, "suit": "wax", "art": [8, 2, 0], "rarity": "rare", "target": "self",
		"face": {"name": "Свечное воинство", "fx": {"allDmg": 17, "allBurn": 9, "light": 2}},
		"reverse": {"name": "Чёрная всенощная", "fx": {"allDmg": 23, "allBurn": 11, "madness": 10}},
		"lore": "Поутру на месте сгоревшего скита стояли ровными рядами восковые свечи."},
	"whisper_confession": {"id": "whisper_confession", "own": "sineater", "cost": 1, "suit": "mirror", "art": [8, 0, 1], "rarity": "common", "target": "enemy",
		"face": {"name": "Исповедь шёпотом", "fx": {"dmg": 8, "scalePhobias": 3, "madness": 8}},
		"reverse": {"name": "Исповедь криком", "fx": {"dmg": 11, "scalePhobias": 4}},
		"lore": "Что умирающий шепнул Фоме на ухо, то у Фомы под рёбрами кричало до утра."},
	"swallow_fear": {"id": "swallow_fear", "own": "sineater", "cost": 0, "suit": "mirror", "art": [8, 1, 1], "rarity": "uncommon", "target": "self",
		"face": {"name": "Проглотить страх", "fx": {"consumePhobia": true, "heal": 4, "draw": 1, "exhaust": true}},
		"reverse": {"name": "Распробовать страх", "fx": {"consumePhobia": true, "ward": 8, "draw": 1, "exhaust": true}},
		"lore": "Чужой страх глотают целиком, потому как он зубами за зубы цепляется."},
	"ash_loaf": {"id": "ash_loaf", "own": "sineater", "cost": 1, "suit": "bone", "art": [8, 2, 1], "rarity": "common", "target": "self",
		"face": {"name": "Зольный хлеб", "fx": {"ward": 12, "heal": 3, "gainPhobia": 1}},
		"reverse": {"name": "Горелая корка", "fx": {"ward": 14, "heal": 3, "gainPhobia": 1}},
		"lore": "На поминках по сгоревшей деревне зола в хлебе скрипела на зубах у родни."},
	"legion_inside": {"id": "legion_inside", "own": "sineater", "cost": 2, "suit": "mirror", "art": [9, 0, 0], "rarity": "rare", "target": "enemy",
		"face": {"name": "Легион внутри", "fx": {"dmg": 15, "scalePhobias": 6, "gainPhobia": 1}},
		"reverse": {"name": "Имя нам легион", "fx": {"allDmg": 19, "heal": 4, "gainPhobia": 1}},
		"lore": "Когда Фома во сне поворачивается на бок, под рубахой у него теснее садятся."},
	"washed_hands": {"id": "washed_hands", "own": "sineater", "cost": 1, "suit": "wax", "art": [9, 1, 0], "rarity": "uncommon", "target": "self",
		"face": {"name": "Омытые руки", "fx": {"ward": 8, "heal": 2, "madness": -20}},
		"reverse": {"name": "Грязная вода", "fx": {"ward": 8, "draw": 2, "madness": -20}},
		"lore": "Фома мыл руки в проруби, а ниже по реке всплывали чёрные отпечатки пальцев."},
	"rot_bloom": {"id": "rot_bloom", "own": "whisperer", "cost": 1, "suit": "swamp", "art": [9, 2, 0], "rarity": "common", "target": "enemy",
		"face": {"name": "Цвет на гнили", "fx": {"blight": 6, "spreadBlight": true}},
		"reverse": {"name": "Поздний цвет", "fx": {"blight": 9, "spreadBlight": true, "madness": 6}},
		"lore": "На гнилом пне цветы раскрываются с той стороны, где под корнями лежит кость."},
	"fog_step": {"id": "fog_step", "own": "whisperer", "cost": 0, "suit": "swamp", "art": [9, 0, 1], "rarity": "common", "target": "self",
		"face": {"name": "Шаг в туман", "fx": {"ward": 5, "light": -1}},
		"reverse": {"name": "Шаг мимо тропы", "fx": {"ward": 5, "allBlight": 2, "light": -1}},
		"lore": "Ульяна шагнула в туман по росе, а вышла по первому снегу."},
	"leech_kiss": {"id": "leech_kiss", "own": "whisperer", "cost": 1, "suit": "blood", "art": [9, 1, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Поцелуй пиявки", "fx": {"dmg": 6, "blight": 4, "heal": 3}},
		"reverse": {"name": "Долгий поцелуй", "fx": {"dmg": 8, "blight": 7, "heal": 3, "madness": 6}},
		"lore": "Пиявку с больного места Ульяна отпускала лишь там, где вода течёт от жилья."},
	"hungry_bog": {"id": "hungry_bog", "own": "whisperer", "cost": 2, "suit": "swamp", "art": [9, 2, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Голодная топь", "fx": {"blight": 11, "daze": 1}},
		"reverse": {"name": "Топь проснулась", "fx": {"allBlight": 9, "daze": 1, "madness": 8}},
		"lore": "По весне трясина отдала пустые сани, старательно обглодав оглобли."},
	"heart_of_moss": {"id": "heart_of_moss", "own": "whisperer", "cost": 2, "suit": "swamp", "art": [10, 0, 0], "rarity": "rare", "target": "enemy",
		"face": {"name": "Сердце мха", "fx": {"blight": 7, "heal": 4, "doubleBlightAll": true}},
		"reverse": {"name": "Чёрное сердце", "fx": {"allBlight": 7, "heal": 4, "doubleBlightAll": true, "madness": 8}},
		"lore": "Под белым мхом земля бьётся в ладонь, особенно если долго лежать тихо."},
	"hand_bell": {"id": "hand_bell", "own": "bellringer", "cost": 0, "suit": "bell", "art": [10, 1, 0], "rarity": "common", "target": "enemy",
		"face": {"name": "Ручной колокольчик", "fx": {"dmg": 5, "draw": 1, "exhaust": true}},
		"reverse": {"name": "Звонок с того света", "fx": {"dmg": 8, "draw": 1, "madness": 4, "exhaust": true}},
		"lore": "Малый колокол отлили из медных крестиков, собранных на дне проруби."},
	"three_strikes": {"id": "three_strikes", "own": "bellringer", "cost": 1, "suit": "bell", "art": [10, 2, 0], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Три удара", "fx": {"dmg": 7, "perPlayed": 4}},
		"reverse": {"name": "Счёт до трёх", "fx": {"dmg": 10, "perPlayed": 5, "madness": 6}},
		"lore": "На первый стук проснулись в избе, на другой в хлеву, на третий на погосте."},
	"bell_ram": {"id": "bell_ram", "own": "bellringer", "cost": 2, "suit": "bone", "art": [10, 0, 1], "rarity": "uncommon", "target": "enemy",
		"face": {"name": "Медный таран", "fx": {"ward": 10, "wardStrike": true}},
		"reverse": {"name": "Таран без знамени", "fx": {"ward": 12, "wardStrike": true, "madness": 8}},
		"lore": "Ворота скита вышибло звоном, а засов так и остался в скобах."},
	"torn_tongue": {"id": "torn_tongue", "own": "bellringer", "cost": 1, "suit": "bell", "art": [10, 1, 1], "rarity": "common", "target": "self",
		"face": {"name": "Тряпьё на языке", "fx": {"ward": 8, "draw": 1, "madness": -10}},
		"reverse": {"name": "Глухой удар", "fx": {"ward": 10, "allDmg": 5, "madness": 5}},
		"lore": "Колокольный язык обмотали ветошью, и к ночи на ней проступила кровь."},
	"world_alarm": {"id": "world_alarm", "own": "bellringer", "cost": 3, "suit": "bell", "art": [10, 2, 1], "rarity": "rare", "target": "enemy",
		"face": {"name": "Набат всем миром", "fx": {"allDmg": 19, "daze": 1, "will": 1, "draw": 1}},
		"reverse": {"name": "Набат никому", "fx": {"allDmg": 27, "daze": 2, "madness": 10}},
		"lore": "К набатной верёвке встали всем миром, а тянуло её ещё и снизу."},

	# Tokens
	"mirror_shard": {"id": "mirror_shard", "cost": 0, "suit": "mirror", "art": [2, 1, 3], "rarity": "token", "isToken": true, "target": "enemy",
		"face": {"name": "Осколок зеркала", "fx": {"dmg": 7, "madness": 4, "exhaust": true}},
		"reverse": {"name": "Бритва стекла", "fx": {"dmg": 11, "draw": 1, "exhaust": true}},
		"lore": "В каждом осколке остаётся чей-то прищур."},
	"sacred_ash": {"id": "sacred_ash", "cost": 0, "suit": "wax", "art": [3, 1, 0], "rarity": "token", "isToken": true, "target": "self",
		"face": {"name": "Священный пепел", "fx": {"ward": 6, "light": 1, "draw": 1, "exhaust": true}},
		"reverse": {"name": "Горячая зола", "fx": {"allBurn": 6, "will": 1, "exhaust": true}},
		"lore": "Тёплая ещё зола сгоревшего иконостаса."},

	# Living Phobias
	"phobia_nycto": {"id": "phobia_nycto", "cost": 1, "suit": "phobia", "art": [2, 2, 3], "rarity": "phobia", "isPhobia": true, "target": "self",
		"onDraw": {"light": -1, "madness": 6, "msg": "Боязнь тьмы притушила свечу!"},
		"onTurnEnd": {"madness": 6},
		"face": {"name": "Боязнь тьмы", "fx": {"light": 1, "madness": -6, "exhaust": true}},
		"reverse": {"name": "Боязнь тьмы", "fx": {"light": 1, "madness": -6, "exhaust": true}},
		"lore": "При доборе гасит Свечу на 1. Разыграйте, чтобы сжечь страх."},
	"phobia_web": {"id": "phobia_web", "cost": 1, "suit": "phobia", "art": [2, 3, 3], "rarity": "phobia", "isPhobia": true, "target": "self",
		"onDraw": {"webNeighbor": true, "msg": "Паучья кудель спеленала соседнюю карту!"},
		"face": {"name": "Паучья кудель", "fx": {"clearWebs": true, "ward": 3, "exhaust": true}},
		"reverse": {"name": "Паучья кудель", "fx": {"clearWebs": true, "ward": 3, "exhaust": true}},
		"lore": "При доборе опутывает соседнюю карту в руке."},
	"phobia_chill": {"id": "phobia_chill", "cost": 1, "suit": "phobia", "art": [2, 3, 3], "rarity": "phobia", "isPhobia": true, "target": "self",
		"onTurnEnd": {"selfDmg": 3, "madness": 5},
		"face": {"name": "Трупный озноб", "fx": {"exhaust": true}},
		"reverse": {"name": "Трупный озноб", "fx": {"exhaust": true}},
		"lore": "Если остаётся в руке в конце хода — отнимает 3 ОЗ."},
	"phobia_mimic": {"id": "phobia_mimic", "cost": 1, "suit": "phobia", "art": [2, 1, 3], "rarity": "phobia", "isPhobia": true, "isMimic": true, "target": "self",
		"onDraw": {"disguise": true},
		"face": {"name": "Фобия: Двойник", "fx": {"selfDmg": 3, "madness": 10, "draw": 1, "exhaust": true}},
		"reverse": {"name": "Фобия: Двойник", "fx": {"selfDmg": 3, "madness": 10, "draw": 1, "exhaust": true}},
		"lore": "Притворяется другой картой в вашей руке, пока не поднесёте к свече."}
}

const OKLADS := [
	{"id": "seven_eyes", "name": "Оклад Семи Очей", "desc": "Во Тьме ваши атаки бьют ×1.45 (мин. +4). Вплетает Боязнь тьмы.", "curse": "phobia_nycto"},
	{"id": "paraskeva_needle", "name": "Игла Параскевы", "desc": "Сшитые Химеры стоят на 1 Волю меньше (но не меньше 1, а сшитые дважды — 2) и дают +4 к урону и оберегу."},
	{"id": "black_ice_mirror", "name": "Осколок Зазеркалья", "desc": "На Изнанке первая карта в ход срабатывает ДВАЖДЫ! Вплетает Фобию «Двойник».", "curse": "phobia_mimic"},
	{"id": "beeswax_heart", "name": "Восковое сердце", "desc": "Неиспользованная Воля даёт по +5 Оберега. Свет не падает ниже 1."},
	{"id": "old_believer_crown", "name": "Венец Старовера", "desc": "+4 урона по врагам на Свету. В начале боя +1 Свет."},
	{"id": "birch_seraph", "name": "Берестяной Шестикрыл", "desc": "Каждая 3-я карта за ход даёт +1 Волю и тянет 1 карту."},
	{"id": "mourner_belt", "name": "Пояс Плакальщика", "desc": "При доборе любой Фобии вы получаете 5 Оберега и тянете карту."},
	{"id": "swamp_censer", "name": "Торфяная ладанка", "desc": "В начале хода все враги получают +3 Порчи."},
	{"id": "sunken_bell_rim", "name": "Край Колокола", "desc": "Наложение Оцепенения наносит врагу 8 урона."},
	{"id": "skete_ember", "name": "Уголь Скита", "desc": "Сжигание карты бьёт случайного врага на 8 урона и лечит 2 ОЗ."},
	{"id": "hermit_lamp", "found": true, "name": "Лампада Затворника", "desc": "Каждая победа в бою исцеляет ещё 5 ОЗ."},
	{"id": "raven_coin", "found": true, "name": "Вороний грош", "desc": "За победы серебра в полтора раза больше. Каждые 40 серебра при себе дают +1 к урону, но не больше +4."},
	{"id": "wolf_frame", "found": true, "name": "Волчий клык", "desc": "+4 урона по врагам, у которых осталась половина ОЗ или меньше."},
	{"id": "hollow_needle", "found": true, "name": "Полая игла", "desc": "Химеры стоят 0 Воли, но сгорают до конца боя, как только сыграны."},
	{"id": "two_faced_case", "name": "Двуликий киот", "desc": "Первая карта каждого хода делает сразу и Лик, и Изнанку, но стоит на 1 Волю больше (не выше 3) и даёт ещё +8 Морока."},
	{"id": "stopped_pendulum", "found": true, "name": "Мёртвый маятник", "desc": "Карты в руке остаются на следующий ход, зато добор 3 карты вместо 5."},
	{"id": "blood_candle", "found": true, "name": "Кровавая свеча", "desc": "Не хватает Воли? Каждую недостающую можно заплатить 4 ОЗ."},
	{"id": "iron_tongue", "name": "Чугунный язык", "desc": "Оберег не спадает в начале хода, но сохраняется не больше 15."},
	{"id": "torn_purse", "name": "Дырявый кошель", "desc": "За бой берёте две карты награды вместо одной, но серебра вдвое меньше."},
	{"id": "rot_flame", "name": "Горючий мох", "desc": "Опала на врагах больше не слабеет, но ваши прямые удары слабее на 2."},
	{"id": "toothed_frame", "name": "Зубастый оклад", "desc": "Лишний урон добивающего удара достаётся следующему врагу."}
]

const LANDS := [
	{"id": "woods_ambush", "kind": "battle", "tag": "dark", "art_foe": Vector2i(0, 0), "name": "Чёрная засека", "short": "Бой",
		"desc": "Схватка с нечистью в буреломе. Награда: карта, серебро и +4 ОЗ.",
		"comboTag": "sacred", "comboText": "После Святыни: +15 серебра и бесплатная Позолота карты!"},
	{"id": "red_stitchery", "kind": "stitch", "tag": "blood", "art_single": "stitch", "name": "Красная Швейня", "short": "Швейня",
		"desc": "Сшейте две карты колоды в Химеру с Тайным Швом: оба эффекта сразу, но обычно на 1 Волю дороже.",
		"comboTag": "blood", "comboText": "После Крови: новая Химера получит печать «Кровавая роса»!"},
	{"id": "icon_cell", "kind": "seal", "tag": "sacred", "art_card": [1, 3, 0], "name": "Иконописная келья", "short": "Келья",
		"desc": "Наложите Позолоту, Воск, Чёрное стекло или Мох на карту, либо смойте Фобию.",
		"comboTag": "dark", "comboText": "После Тьмы: +10 ОЗ и +10 серебра при входе."},
	{"id": "ice_hole_elite", "kind": "elite", "tag": "dark", "art_foe": Vector2i(3, 0), "name": "Чёрная полынья", "short": "Страж",
		"desc": "Опасный страж. Награда: Чёрный Оклад, карта с лучшей закалкой или шов и серебро.",
		"comboTag": "dark", "comboText": "Двойная Тьма: дополнительная редкая печать на карту!"},
	{"id": "antiquarian", "kind": "shop", "tag": "sacred", "art_single": "shop", "name": "Лавка Старьёвщика", "short": "Лавка",
		"desc": "Редкие карты с печатями, Чёрные Оклады для киота и отчитка Фобий.",
		"comboTag": "sacred", "comboText": "Благой путь: скидка 25% и +18 серебра!"},
	{"id": "burned_skete", "kind": "rest", "tag": "sacred", "art_card": [1, 3, 2], "name": "Погорелый скит", "short": "Привал",
		"desc": "Отдых у тёплой золы: исцелите 35% ОЗ или закалите две карты на выбор (+3 к силе).",
		"comboTag": "blood", "comboText": "После Крови: смывает Фобию и даёт +6 макс. ОЗ!"},
	{"id": "dark_font_event", "kind": "event", "tag": "blood", "art_card": [1, 0, 3], "name": "Купель Морока", "short": "Встреча",
		"desc": "Тайная встреча у чёрной воды: гадание в проруби, окладчик или Эхо павших.",
		"comboTag": "dark", "comboText": "Глубокий морок: +20 серебра."},

	# Each act has lands of its own; "event" is the story they always tell
	{"id": "boundary_stone", "kind": "event", "event": "boundary_stone", "tag": "blood", "art_event": [5, 0, 0], "name": "Межевой камень", "short": "Камень",
		"desc": "Старый межевой идол берёт дары и закаляет всю колоду разом. Такой один на весь бор."},
	{"id": "sunken_bell", "kind": "event", "event": "sunken_bell", "tag": "dark", "art_event": [5, 1, 0], "name": "Утонувший колокол", "short": "Колокол",
		"desc": "Он стоит только на нижнем берегу. Здесь можно добыть Чёрный Оклад, но плата высока."},
	{"id": "river_ferry", "kind": "event", "event": "river_ferry", "tag": "sacred", "art_event": [5, 2, 0], "name": "Переправа", "short": "Переправа",
		"desc": "Здесь сходятся оба берега. Последняя остановка перед боссом: подлечиться, заработать или сшить карты."},
	{"id": "royal_gate", "kind": "elite", "tag": "sacred", "art_event": [5, 0, 1], "name": "Царские врата", "short": "Страж врат",
		"desc": "Пройти к алтарю силой. Награда: Чёрный Оклад, карта с лучшей закалкой или шов и серебро."},
	{"id": "ice_confession", "kind": "event", "event": "ice_confession", "tag": "sacred", "art_event": [5, 1, 1], "name": "Ледяная исповедь", "short": "Исповедь",
		"desc": "Пройти к алтарю без боя. Стража не будет, но не будет и его награды, а исповедь берёт свою плату."},
	{"id": "unpainted_room", "kind": "event", "event": "unpainted_room", "tag": "sacred", "art_event": [5, 2, 1], "name": "Недописанная комната", "short": "Комната",
		"desc": "Единственное тихое место за иконой. Тут можно дописать себя самого."}
]

# "moves" go round in a circle. "react" replaces the next one while its condition holds, but never twice in a row:
# the player sees the change at once and can bring it about or prevent it.
const ENEMIES := {
	"birch_wolf": {"id": "birch_wolf", "name": "Берестяной волк", "cell": Vector2i(0, 0), "hp": 26,
		"react": {"if": "alone", "need": 1, "move": {"type": "atk", "val": 10, "label": "Отчаянный бросок"}, "text": "Оставшись один, волк бросается отчаянно: 10 урона вместо обычного приёма."},
		"moves": [{"type": "atk", "val": 7, "label": "Рваный укус"}, {"type": "atk_mad", "val": 5, "mad": 10, "label": "Вой в буран"}]},
	"swamp_ikotka": {"id": "swamp_ikotka", "name": "Болотная икотка", "cell": Vector2i(1, 0), "hp": 22,
		"react": {"if": "light_low", "need": 1, "move": {"type": "atk_mad", "val": 7, "mad": 8, "label": "Голос из горла"}, "text": "Когда Света 1 или меньше, икотка говорит вашим голосом: бьёт сильнее и копит Морок."},
		"moves": [{"type": "atk_dark", "val": 5, "light": -1, "label": "Сырой плевок"}, {"type": "ward_mad", "ward": 6, "mad": 12, "label": "Шёпот"}]},
	"poludnitsa": {"id": "poludnitsa", "name": "Полудница", "cell": Vector2i(2, 0), "hp": 31,
		"react": {"if": "ward", "need": 10, "move": {"type": "ward", "ward": 8, "label": "Ждёт полудня"}, "text": "Если у вас 10 Оберега, Полудница не бьёт, а выжидает и прикрывается сама."},
		"moves": [{"type": "atk", "val": 9, "label": "Удар серпом"}, {"type": "atk_ward", "val": 6, "ward": 6, "label": "Кружение"}]},
	"window_zherdyai": {"id": "window_zherdyai", "name": "Оконный жердяй", "cell": Vector2i(3, 0), "hp": 44, "elite": true,
		"moves": [{"type": "atk_curse", "val": 8, "phobia": "phobia_chill", "label": "Стук в ставню"}, {"type": "atk", "val": 12, "label": "Когти"}]},
	"drowned_deacon": {"id": "drowned_deacon", "name": "Водяной дьяк", "cell": Vector2i(0, 1), "hp": 38,
		"react": {"if": "madness", "need": 50, "move": {"type": "atk_mad", "val": 6, "mad": -15, "label": "Отпевание"}, "text": "На Изнанке дьяк отпевает вас: слабый удар, но снимает 15 Морока."},
		"moves": [{"type": "atk_mad", "val": 8, "mad": 12, "label": "Мокрая псалтырь"}, {"type": "atk_ward", "val": 9, "ward": 8, "label": "Ледяная ряса"}]},
	"self_burner": {"id": "self_burner", "name": "Чернец-пепельник", "cell": Vector2i(1, 1), "hp": 35,
		"react": {"if": "wounded", "need": 1, "move": {"type": "atk_mad", "val": 14, "light": 1, "label": "Вспышка"}, "text": "Раненный до половины, пепельник вспыхивает: 14 урона, но свеча получит 1 Свет."},
		"moves": [{"type": "atk", "val": 11, "label": "Головня"}, {"type": "atk_mad", "val": 8, "mad": 10, "label": "Канон гари"}]},
	"mirror_bride": {"id": "mirror_bride", "name": "Зеркальная невеста", "cell": Vector2i(2, 1), "hp": 58, "elite": true,
		"moves": [{"type": "atk_curse", "val": 10, "phobia": "phobia_mimic", "label": "Венчание со стеклом"}, {"type": "atk", "val": 14, "label": "Осколки"}]},
	"oklad_worm": {"id": "oklad_worm", "name": "Окладный точильщик", "cell": Vector2i(3, 1), "hp": 48,
		"moves": [{"type": "atk_ward", "val": 11, "ward": 10, "label": "Хруст оклада"}, {"type": "atk", "val": 15, "label": "Пролом"}]},
	"bone_spinner": {"id": "bone_spinner", "name": "Костяная кудельница", "cell": Vector2i(0, 2), "hp": 72, "elite": true,
		"moves": [{"type": "atk_web", "val": 11, "label": "Красная пряжа"}, {"type": "atk", "val": 16, "label": "Веретено"}]},
	# Elites painted on foes2.jpg (3x2)
	"leshy": {"id": "leshy", "name": "Леший Пнеглав", "sheet": 2, "cell": Vector2i(0, 0), "hp": 46, "elite": true,
		"moves": [{"type": "atk_ward", "val": 8, "ward": 8, "label": "Бурелом"}, {"type": "atk", "val": 12, "label": "Удар комлем"}, {"type": "atk_mad", "val": 6, "mad": 12, "label": "Лесной хохот"}]},
	"kikimora": {"id": "kikimora", "name": "Кикимора-Узелница", "sheet": 2, "cell": Vector2i(1, 0), "hp": 40, "elite": true,
		"moves": [{"type": "atk_web", "val": 7, "label": "Спутанная пряжа"}, {"type": "atk_mad", "val": 10, "mad": 8, "label": "Ночной стрёкот"}]},
	"ice_vodyanoy": {"id": "ice_vodyanoy", "name": "Ледяной Водяной", "sheet": 2, "cell": Vector2i(2, 0), "hp": 62, "elite": true,
		"moves": [{"type": "atk_dark", "val": 11, "light": -1, "label": "Чёрная волна"}, {"type": "atk_ward", "val": 10, "ward": 10, "label": "Ледяная чешуя"}]},
	"bell_ghoul": {"id": "bell_ghoul", "name": "Колокольный Упырь", "sheet": 2, "cell": Vector2i(0, 1), "hp": 54, "elite": true,
		"moves": [{"type": "atk_mad", "val": 11, "mad": 12, "label": "Трещина в меди"}, {"type": "atk_curse", "val": 9, "phobia": "phobia_chill", "label": "Могильный звон"}, {"type": "atk", "val": 15, "label": "Когти из-под купола"}]},
	"faceless_scribe": {"id": "faceless_scribe", "name": "Безликий Писец", "sheet": 2, "cell": Vector2i(1, 1), "hp": 70, "elite": true,
		"moves": [{"type": "atk_curse", "val": 11, "phobia": "phobia_mimic", "label": "Стереть лик"}, {"type": "atk_mad", "val": 13, "mad": 12, "label": "Чёрный левкас"}]},
	"wax_hermit": {"id": "wax_hermit", "name": "Восковой Схимник", "sheet": 2, "cell": Vector2i(2, 1), "hp": 78, "elite": true,
		"moves": [{"type": "atk_ward", "val": 11, "ward": 12, "label": "Литой покров"}, {"type": "atk_dark", "val": 14, "light": -2, "label": "Задутый фитиль"}]},
	# Painted on foes3.jpg (3x2)
	"bannik": {"id": "bannik", "name": "Банник", "sheet": 3, "cell": Vector2i(0, 0), "hp": 29,
		"react": {"if": "light_high", "need": 4, "move": {"type": "atk_dark", "val": 4, "light": -2, "label": "Густой пар"}, "text": "При 4–5 Света Банник пускает густой пар: бьёт слабо, но гасит 2 Света."},
		"moves": [{"type": "atk", "val": 8, "label": "Кипяток"}, {"type": "atk_mad", "val": 5, "mad": 8, "label": "Угарный пар"}]},
	"net_drowner": {"id": "net_drowner", "name": "Мёртвый рыбак", "sheet": 3, "cell": Vector2i(1, 0), "hp": 37,
		"moves": [{"type": "atk_web", "val": 8, "label": "Рваная сеть"}, {"type": "atk", "val": 12, "label": "Ржавый крюк"}]},
	"white_silent": {"id": "white_silent", "name": "Белый Молчальник", "sheet": 3, "cell": Vector2i(2, 0), "hp": 45,
		"moves": [{"type": "atk", "val": 13, "label": "Немая стужа"}, {"type": "atk_ward", "val": 10, "ward": 10, "label": "Снежный саван"}]},
	"lamp_moth": {"id": "lamp_moth", "name": "Лампадная моль", "sheet": 3, "cell": Vector2i(0, 1), "hp": 34,
		"moves": [{"type": "atk_dark", "val": 9, "light": -1, "label": "Пьёт огонь"}, {"type": "atk", "val": 11, "label": "Пыльца очей"}]},
	"ice_chorister": {"id": "ice_chorister", "name": "Ледяной Певчий", "sheet": 3, "cell": Vector2i(1, 1), "hp": 42,
		"moves": [{"type": "atk_mad", "val": 10, "mad": 12, "label": "Мёрзлый псалом"}, {"type": "atk_ward", "val": 9, "ward": 8, "label": "Ледяной хор"}]},
	"raven_sexton": {"id": "raven_sexton", "name": "Пономарь-Ворон", "sheet": 3, "cell": Vector2i(2, 1), "hp": 45,
		"react": {"if": "light_high", "need": 4, "move": {"type": "atk_dark", "val": 8, "light": -2, "label": "Задувает свечи"}, "text": "При 4–5 Света Ворон задувает свечи: удар слабее, но Света меньше на 2."},
		"moves": [{"type": "atk_curse", "val": 10, "phobia": "phobia_nycto", "label": "Гасит свечи"}, {"type": "atk", "val": 14, "label": "Чёрный клюв"}]},
	# Painted on foes4.jpg (3x2)
	"straw_effigy": {"id": "straw_effigy", "name": "Жатвенное чучело", "sheet": 4, "cell": Vector2i(0, 0), "hp": 33,
		"moves": [{"type": "atk", "val": 8, "label": "Колючий обхват"}, {"type": "atk_ward", "val": 5, "ward": 7, "label": "Сноп на сноп"}]},
	"ice_weeper": {"id": "ice_weeper", "name": "Ледяная плакальщица", "sheet": 4, "cell": Vector2i(1, 0), "hp": 40,
		"react": {"if": "light_low", "need": 1, "move": {"type": "atk_curse", "val": 9, "phobia": "phobia_chill", "label": "Слёзы в темноте"}, "text": "Когда Света 1 или меньше, плакальщица подбрасывает Трупный озноб."},
		"moves": [{"type": "atk_mad", "val": 8, "mad": 8, "label": "Причет"}, {"type": "atk", "val": 12, "label": "Ледяные пальцы"}]},
	"censer_bat": {"id": "censer_bat", "name": "Кадильный нетопырь", "sheet": 4, "cell": Vector2i(2, 0), "hp": 35,
		"react": {"if": "light_high", "need": 4, "move": {"type": "ward", "ward": 12, "label": "Прячется в дыму"}, "text": "При 4–5 Света нетопырь не бьёт, а прячется в дыму: 12 Оберега."},
		"moves": [{"type": "atk_dark", "val": 9, "light": -1, "label": "Чёрный ладан"}, {"type": "atk", "val": 13, "label": "Удар цепью"}]},
	"forest_mother": {"id": "forest_mother", "name": "Лосиная Матерь", "sheet": 4, "cell": Vector2i(0, 1), "hp": 54, "elite": true,
		"react": {"if": "wounded", "need": 1, "move": {"type": "atk", "val": 15, "label": "Удар рогами"}, "text": "Раненная до половины, Матерь опускает рога: 15 урона вместо каждого второго приёма."},
		"moves": [{"type": "atk", "val": 11, "label": "Топот стада"}, {"type": "atk_ward", "val": 7, "ward": 9, "label": "Кора и мох"}]},
	"anchor_sailor": {"id": "anchor_sailor", "name": "Якорный утопленник", "sheet": 4, "cell": Vector2i(1, 1), "hp": 66, "elite": true,
		"moves": [{"type": "ward", "ward": 12, "label": "Поднимает якорь"}, {"type": "atk", "val": 23, "label": "Якорь падает"}]},
	"glass_abbot": {"id": "glass_abbot", "name": "Стеклянный Игумен", "sheet": 4, "cell": Vector2i(2, 1), "hp": 56, "elite": true,
		"moves": [{"type": "atk_mad", "val": 13, "mad": 10, "label": "Цветной луч"}, {"type": "atk_curse", "val": 12, "phobia": "phobia_mimic", "label": "Лик в осколке"}]},
	# The upturned Pomorye of act 4, painted on foes5.jpg (3x2)
	"mirror_pilgrim": {"id": "mirror_pilgrim", "name": "Встречный путник", "sheet": 5, "cell": Vector2i(0, 0), "hp": 42,
		"moves": [{"type": "atk", "val": 13, "label": "Ваш же удар"}, {"type": "atk_dark", "val": 9, "light": -1, "label": "Чёрная свеча"}]},
	"salt_widow": {"id": "salt_widow", "name": "Соляная вдова", "sheet": 5, "cell": Vector2i(1, 0), "hp": 48,
		"react": {"if": "ward", "need": 14, "move": {"type": "atk_curse", "val": 8, "phobia": "phobia_chill", "label": "Соль на раны"}, "text": "Если у вас 14 Оберега, вдова бьёт слабее, но подбрасывает Трупный озноб."},
		"moves": [{"type": "atk", "val": 14, "label": "Горсть соли"}, {"type": "atk_ward", "val": 10, "ward": 10, "label": "Соляной столп"}]},
	"choir_cluster": {"id": "choir_cluster", "name": "Сросшийся клирос", "sheet": 5, "cell": Vector2i(2, 0), "hp": 40,
		"moves": [{"type": "atk_mad", "val": 10, "mad": 10, "label": "Псалом задом наперёд"}, {"type": "atk", "val": 12, "label": "Общий крик"}]},
	"star_eater": {"id": "star_eater", "name": "Звездоед", "sheet": 5, "cell": Vector2i(0, 1), "hp": 41,
		"moves": [{"type": "atk_dark", "val": 11, "light": -2, "label": "Съедает огонь"}, {"type": "atk", "val": 14, "label": "Полный рот звёзд"}]},
	"gate_of_hands": {"id": "gate_of_hands", "name": "Врата из рук", "sheet": 5, "cell": Vector2i(1, 1), "hp": 82, "elite": true,
		"moves": [{"type": "atk_web", "val": 11, "label": "Хватают за полы"}, {"type": "atk_ward", "val": 10, "ward": 14, "label": "Смыкаются"}, {"type": "atk", "val": 18, "label": "Захлопываются"}]},
	"sun_thief": {"id": "sun_thief", "name": "Укравший солнце", "sheet": 5, "cell": Vector2i(2, 1), "hp": 66, "elite": true,
		"moves": [{"type": "atk_dark", "val": 11, "light": -2, "label": "Прячет за пазуху"}, {"type": "atk", "val": 15, "label": "Обжигает светом"}]},
	# Second masters of the acts and the last one; drawn from their lair paintings
	"boss_wolf_shepherd": {"id": "boss_wolf_shepherd", "name": "Волчий Пастух", "cell": Vector2i(0, 0), "hp": 56, "boss": true,
		"moves": [{"type": "atk", "val": 6, "label": "Удар посохом"}, {"type": "summon", "val": 5, "summon": "birch_wolf", "label": "Зов стаи"}, {"type": "atk_mad", "val": 6, "mad": 6, "label": "Звон бубенцов"}]},
	"boss_black_helmsman": {"id": "boss_black_helmsman", "name": "Чёрный Кормщик", "cell": Vector2i(2, 2), "hp": 88, "boss": true,
		"moves": [{"type": "atk_ward", "val": 4, "ward": 9, "label": "Доски скрипят"}, {"type": "atk_dark", "val": 6, "light": -1, "label": "Солёный ветер"}, {"type": "atk", "val": 11, "label": "ДЕВЯТЫЙ ВАЛ"}]},
	"boss_white_mother": {"id": "boss_white_mother", "name": "Метель-Матушка", "cell": Vector2i(3, 2), "hp": 132, "boss": true,
		"moves": [{"type": "atk_ward", "val": 11, "ward": 10, "label": "Белый лик · Стужа"}, {"type": "atk_dark", "val": 12, "light": -1, "label": "Чёрный лик · Пустота"}, {"type": "atk_curse", "val": 11, "phobia": "phobia_chill", "label": "Белый лик · Саван"}, {"type": "atk_mad", "val": 14, "mad": 12, "label": "Чёрный лик · Вьюга"}]},
	"boss_first_painter": {"id": "boss_first_painter", "name": "Тот, Кто Писал", "cell": Vector2i(3, 2), "hp": 176, "boss": true,
		"moves": [{"type": "atk_curse", "val": 13, "phobia": "phobia_mimic", "label": "Первый набросок"}, {"type": "atk_ward", "val": 14, "ward": 14, "label": "Слой левкаса"}, {"type": "atk_mad", "val": 19, "mad": 14, "label": "ПОСЛЕДНИЙ МАЗОК"}]},
	"boss_midnight_spinner": {"id": "boss_midnight_spinner", "name": "Пряха Полуночи", "cell": Vector2i(1, 2), "hp": 82, "boss": true,
		"moves": [{"type": "atk_web", "val": 9, "label": "Узел судьбы"}, {"type": "atk_curse", "val": 11, "phobia": "phobia_web", "label": "Прялка ночи"}, {"type": "atk_ward", "val": 13, "ward": 9, "label": "Покров"}]},
	"boss_drowned_bellringer": {"id": "boss_drowned_bellringer", "name": "Утоплый Звонарь", "cell": Vector2i(2, 2), "hp": 100, "boss": true,
		"moves": [{"type": "atk_dark", "val": 12, "light": -1, "label": "Волна проруби"}, {"type": "atk_ward", "val": 11, "ward": 12, "label": "Медная ряса"}, {"type": "bell_cataclysm", "val": 13, "light": -2, "mad": 20, "label": "ПОДВОДНЫЙ НАБАТ"}]},
	"boss_black_icon_tsar": {"id": "boss_black_icon_tsar", "name": "Шестикрыл Доски", "cell": Vector2i(3, 2), "hp": 144, "boss": true,
		"moves": [{"type": "atk_curse", "val": 13, "phobia": "phobia_mimic", "label": "Вписывание лика"}, {"type": "atk_dark", "val": 16, "light": -2, "label": "Затмение"}, {"type": "bell_cataclysm", "val": 18, "light": -1, "mad": 18, "label": "Глас шести крыл"}]}
}

# Masters of each act: a run meets one of them. "aide" stands beside the boss.
const BOSSES := {
	1: ["boss_midnight_spinner", "boss_wolf_shepherd"],
	2: ["boss_drowned_bellringer", "boss_black_helmsman"],
	3: ["boss_black_icon_tsar", "boss_white_mother"],
	4: ["boss_first_painter"]
}
const BOSS_LANDS := {
	"boss_midnight_spinner": {"short": "Пряха Полуночи", "aide": "swamp_ikotka", "desc": "Босс Акта I · Хозяйка красной кудели плетёт сеть в тёмной прядильне."},
	"boss_wolf_shepherd": {"short": "Волчий Пастух", "aide": "birch_wolf", "desc": "Босс Акта I · Пока жива стая, удары по Пастуху слабее на 30%."},
	"boss_drowned_bellringer": {"short": "Утоплый Звонарь", "aide": "drowned_deacon", "desc": "Босс Акта II · Затопленная колокольня поднимается из чёрной проруби."},
	"boss_black_helmsman": {"short": "Чёрный Кормщик", "aide": "net_drowner", "desc": "Босс Акта II · Бьёт сильнее за каждую карту, что осталась в вашей руке."},
	"boss_black_icon_tsar": {"short": "Шестикрыл", "name": "Шестикрыл Чёрной Доски", "desc": "Босс Акта III · Первообраз в чёрном киоте открыл все шесть очей."},
	"boss_white_mother": {"short": "Метель-Матушка", "desc": "Босс Акта III · Два лица сменяют друг друга, и каждое бьёт того, кто на чужой стороне."},
	"boss_first_painter": {"short": "Тот, Кто Писал", "desc": "Конец пути · Считает масти: повтор за ход делает его сильнее."}
}

# A sign over the whole pilgrimage: it gives something and takes something. The very first run has none.
const OMENS := {
	"long_night": {"name": "Долгая ночь", "desc": "свеча в начале боя на 1 слабее, серебра за победы в полтора раза больше"},
	"red_moon": {"name": "Красная луна", "desc": "Химеры сильнее на 3, у врагов +5% ОЗ"},
	"thaw": {"name": "Гнилая оттепель", "desc": "победа лечит ещё 3 ОЗ, враги бьют на 1 сильнее"},
	"relic_tide": {"name": "Явление окладов", "desc": "вы начали с Чёрным Окладом, но макс. ОЗ меньше на 8"},
	"mirror_frost": {"name": "Зеркальный мороз", "desc": "поход начался на Изнанке, и враги бьют там на 2 больнее вместо 3"},
	"fair_year": {"name": "Ярмарочный год", "desc": "карты и оклады в лавках дешевле на 30%, серебра за победы меньше на 20%"},
	"marked_road": {"name": "Меченая тропа", "desc": "каждая третья победа ставит печать на случайную карту, у врагов +4% ОЗ"}
}

# Ordinary encounters by act
const NORMAL_SETS := {
	1: [["birch_wolf", "swamp_ikotka"], ["poludnitsa", "swamp_ikotka"], ["birch_wolf", "poludnitsa"], ["bannik", "swamp_ikotka"], ["bannik", "birch_wolf"],
		["bannik", "poludnitsa"], ["birch_wolf", "birch_wolf"], ["poludnitsa", "poludnitsa"], ["swamp_ikotka", "swamp_ikotka", "swamp_ikotka"],
		["straw_effigy", "swamp_ikotka"], ["straw_effigy", "birch_wolf"], ["straw_effigy", "bannik"]],
	2: [["drowned_deacon", "self_burner"], ["self_burner", "birch_wolf", "swamp_ikotka"], ["drowned_deacon", "poludnitsa"], ["net_drowner", "drowned_deacon"], ["net_drowner", "self_burner"],
		["ice_weeper", "self_burner"], ["ice_weeper", "net_drowner"], ["censer_bat", "drowned_deacon"], ["censer_bat", "ice_weeper"]],
	3: [["oklad_worm", "self_burner"], ["oklad_worm", "swamp_ikotka", "swamp_ikotka"], ["white_silent", "raven_sexton"], ["ice_chorister", "raven_sexton"], ["lamp_moth", "raven_sexton"], ["white_silent", "ice_chorister"],
		["censer_bat", "oklad_worm"], ["ice_weeper", "raven_sexton"]],
	4: [["mirror_pilgrim", "star_eater"], ["salt_widow", "mirror_pilgrim"], ["choir_cluster", "salt_widow"], ["star_eater", "choir_cluster"], ["mirror_pilgrim", "mirror_pilgrim"], ["salt_widow", "star_eater"], ["choir_cluster", "mirror_pilgrim"]]
}

# Elite encounters by act; one is drawn at random
const ELITE_SETS := {
	1: [["window_zherdyai", "swamp_ikotka"], ["leshy", "birch_wolf"], ["kikimora", "poludnitsa"], ["forest_mother", "swamp_ikotka"]],
	2: [["mirror_bride", "self_burner"], ["ice_vodyanoy", "poludnitsa"], ["bell_ghoul", "drowned_deacon"], ["anchor_sailor", "net_drowner"]],
	3: [["bone_spinner", "oklad_worm"], ["faceless_scribe", "oklad_worm"], ["wax_hermit", "drowned_deacon"], ["glass_abbot", "ice_chorister"]],
	4: [["gate_of_hands", "mirror_pilgrim"], ["sun_thief", "mirror_pilgrim"], ["gate_of_hands", "choir_cluster"], ["sun_thief", "salt_widow"]]
}

# "art": [sheet, col, row] on events1.jpg (3x2) / events2.jpg, events3.jpg (2x2) / events4.jpg, events5.jpg, events6.jpg (3x2)
# "lantern": the event needs the small lantern to be carried (true) or not (false)
# "chance" fx rolls between "win" and "lose"; "need": "phobia" disables a choice without one
const EVENTS := [
	{
		"id": "stone_wolves", "land": "boundary_stone",
		"art": [6, 0, 0],
		"title": "Волчья межа",
		"text": "Вокруг камня сидят три волка. Не рычат и не двигаются, только провожают взглядом. Межу они стерегут не от вас, но пройти придётся мимо них.",
		"choices": [
			{"label": "Завыть вместе с ними · Все карты колоды +1 к силе, но +22 Морока", "fx": {"temper_all": 1, "madness": 22}},
			{"label": "Бросить мясо (12 серебра) · Исцелить 10 ОЗ и +4 макс. ОЗ", "cost": 12, "fx": {"max_hp": 4, "heal": 10}},
			{"label": "Пройти между ними · 60%: карта «Волчий капкан» (+3), иначе -10 ОЗ", "fx": {"chance": 60, "win": {"add_card": "wolf_jaw_trap", "bonus": 3}, "lose": {"hp": -10}}}
		]
	},
	{
		"id": "stone_bride", "land": "boundary_stone",
		"art": [6, 1, 0],
		"title": "Невеста на меже",
		"text": "Камень обрядили невестой: платок, бисерный венец, красный кушак. Угощение на снегу ещё тёплое. Свадьбу, видно, играли сегодня, а жениха всё ждут.",
		"choices": [
			{"label": "Назваться женихом · Все карты колоды +1 к силе, но Паучья кудель в колоду", "fx": {"temper_all": 1, "phobia": "phobia_web"}},
			{"label": "Снять венец (-8 ОЗ) · Позолотить случайную карту (×1.5)", "fx": {"hp": -8, "seal": "gold"}},
			{"label": "Сесть за угощение · Исцелить 14 ОЗ", "fx": {"heal": 14}}
		]
	},
	{
		"id": "bell_ringers", "land": "sunken_bell",
		"art": [6, 2, 0],
		"title": "Звонари подо льдом",
		"text": "Лёд здесь прозрачный. Под ним бледные звонари в старых рясах тянут одну верёвку, и колокол в глубине отвечает им светом вместо звона.",
		"choices": [
			{"label": "Взяться за верёвку (-12 ОЗ) · Чёрный Оклад", "fx": {"hp": -12, "oklad": true}},
			{"label": "Опустить к ним свечу · Свеча в начале боя +1 до конца похода, но +16 Морока", "fx": {"base_light": 1, "madness": 16}},
			{"label": "Собрать вмёрзшие монеты · +28 серебра", "fx": {"silver": 28}}
		]
	},
	{
		"id": "ferry_coffin", "land": "river_ferry",
		"art": [6, 0, 1],
		"title": "Попутчик",
		"text": "На плоту уже стоит гроб. На крышке свеча и две монеты: за него заплачено. Канат натянут, и кроме вас тянуть некому.",
		"choices": [
			{"label": "Разделить с ним путь (-7 ОЗ) · Сойти у Красной Швейни", "fx": {"hp": -7, "go_stitch": true}},
			{"label": "Взять его монеты · +42 серебра, но Трупный озноб в колоду", "fx": {"silver": 42, "phobia": "phobia_chill"}},
			{"label": "Прочесть отходную · Исцелить 12 ОЗ и снять 15 Морока", "fx": {"heal": 12, "madness": -15}}
		]
	},
	{
		"id": "ice_mirror", "land": "ice_confession",
		"art": [6, 1, 1],
		"title": "Исповедь отражению",
		"text": "Вместо аналоя стоит ледяное зеркало в золочёном окладе. Ваше отражение держит свечу, которой у вас нет, и начинает говорить первым.",
		"choices": [
			{"label": "Отречься от него (-14 ОЗ) · Все карты колоды +1 к силе", "fx": {"hp": -14, "temper_all": 1}},
			{"label": "Выкупить свечу (30 серебра) · Исцелить 14 ОЗ и свеча в начале боя +1 до конца похода", "cost": 30, "fx": {"heal": 14, "base_light": 1}},
			{"label": "Дослушать до конца · Исцелить 10 ОЗ, но +20 Морока", "fx": {"heal": 10, "madness": 20}}
		]
	},
	{
		"id": "captive_sun", "land": "unpainted_room",
		"art": [6, 2, 1],
		"title": "Окно с солнцем",
		"text": "На белой стене написано одно-единственное окно, и за решёткой в нём висит солнце. Маленькое, с ладонь, но настоящее. Левкас вокруг тёплый.",
		"choices": [
			{"label": "Просунуть руку сквозь решётку (-12 ОЗ) · Все карты колоды +2 к силе", "fx": {"hp": -12, "temper_all": 2}},
			{"label": "Снять решётку · Чёрный Оклад, но +25 Морока", "fx": {"oklad": true, "madness": 25}},
			{"label": "Погреться у окна · Исцелить 22 ОЗ и снять 20 Морока", "fx": {"heal": 22, "madness": -20}}
		]
	},
	{
		"id": "boundary_stone", "land": "boundary_stone",
		"art": [5, 0, 0],
		"title": "Межевой камень",
		"text": "Камень стоит на меже с тех пор, когда у бора ещё не было имени. Красные ленты на нём свежие, хотя следов на снегу нет.",
		"choices": [
			{"label": "Напоить камень кровью (-9 ОЗ) · Все карты колоды +1 к силе", "fx": {"hp": -9, "temper_all": 1}},
			{"label": "Положить монеты (15 серебра) · +7 макс. ОЗ", "cost": 15, "fx": {"max_hp": 7}},
			{"label": "Снять ленту · Карта «Обетный рушник» (+3) и Паучья кудель в колоду", "fx": {"add_card": "red_towel", "bonus": 3, "phobia": "phobia_web"}}
		]
	},
	{
		"id": "sunken_bell", "land": "sunken_bell",
		"art": [5, 1, 0],
		"title": "Утонувший колокол",
		"text": "Колокол лежит в чёрной воде по самые уши. Верёвка от его языка уходит вверх, в темноту, и кто-то её там легонько натягивает.",
		"choices": [
			{"label": "Ударить в колокол · Чёрный Оклад, но +20 Морока", "fx": {"oklad": true, "madness": 20}},
			{"label": "Срезать верёвку · 60%: карта «Большой колокол» (+3), иначе -12 ОЗ", "fx": {"chance": 60, "win": {"add_card": "great_bell", "bonus": 3}, "lose": {"hp": -12}}},
			{"label": "Прислушаться · Исцелить 8 ОЗ и снять 20 Морока", "fx": {"heal": 8, "madness": -20}}
		]
	},
	{
		"id": "river_ferry", "land": "river_ferry",
		"art": [5, 2, 0],
		"title": "Переправа",
		"text": "Плот ходит по канату от берега к берегу. Паромщика нет, но фонарь на столбе горит, а на досках мокрые следы. На том берегу уже ждут.",
		"choices": [
			{"label": "Заплатить 20 серебра · Исцелить 10 ОЗ и сойти у Красной Швейни", "cost": 20, "fx": {"heal": 10, "go_stitch": true}},
			{"label": "Тянуть канат самому (-6 ОЗ) · +30 серебра с плота", "fx": {"hp": -6, "silver": 30}},
			{"label": "Уснуть на плоту · Исцелить 18 ОЗ, но Трупный озноб в колоду", "fx": {"heal": 18, "phobia": "phobia_chill"}}
		]
	},
	{
		"id": "ice_confession", "land": "ice_confession",
		"art": [5, 1, 1],
		"title": "Ледяная исповедь",
		"text": "У аналоя ждёт кто-то в чёрном куколе. Лица под ним не видно, а книга открыта на странице с вашим именем. За его спиной приоткрыта боковая дверь к алтарю.",
		"choices": [
			{"label": "Сказать всё · Снять 40 Морока и одну Фобию, но -4 макс. ОЗ", "fx": {"max_hp": -4, "madness": -40, "purge_phobia": true}},
			{"label": "Откупиться (35 серебра) · Исцелить 24 ОЗ", "cost": 35, "fx": {"heal": 24}},
			{"label": "Промолчать (-8 ОЗ) · Чёрное стекло ×2 на случайную карту", "fx": {"hp": -8, "seal": "glass"}}
		]
	},
	{
		"id": "unpainted_room", "land": "unpainted_room",
		"art": [5, 2, 1],
		"title": "Недописанная комната",
		"text": "Стены, стол и окно едва намечены углём по белому левкасу. Настоящая здесь только свеча. Рядом лежит кисть, ещё мокрая.",
		"choices": [
			{"label": "Дописать себя · Все карты колоды +2 к силе, но +30 Морока", "fx": {"temper_all": 2, "madness": 30}},
			{"label": "Лечь на белую лавку · Исцелить 28 ОЗ", "fx": {"heal": 28}},
			{"label": "Взять свечу · Свеча в начале боя +1 до конца похода и +6 макс. ОЗ", "fx": {"base_light": 1, "max_hp": 6}}
		]
	},
	{
		"id": "mirror_ice_hole",
		"art": [1, 0, 0],
		"title": "Зеркало в чёрной проруби",
		"text": "Вода во льду стоит недвижно, как тёмное серебро. Из глубины глядит ваш собственный лик — но в золотом венце и с алой нитью в зубах.",
		"choices": [
			{"label": "Коснуться воды · Чёрное стекло ×2 на случайную карту, +18 Морока", "fx": {"seal": "glass", "madness": 18}},
			{"label": "Бросить 15 серебра · Получить Чёрный Оклад", "cost": 15, "fx": {"oklad": true}},
			{"label": "Перекрестить лёд · Исцелить 10 ОЗ и снять 15 Морока", "fx": {"heal": 10, "madness": -15}}
		]
	},
	{
		"id": "blind_gilder",
		"art": [1, 1, 0],
		"title": "Слепой окладчик",
		"text": "В промёрзшей часовне старик без зрачков чеканит латунный оклад прямо по живой бересте: «Дай каплю крови — покрою доску червонным золотом...»",
		"choices": [
			{"label": "Дать кровь (-5 ОЗ) · Позолотить случайную карту (×1.5)", "fx": {"hp": -5, "seal": "gold"}},
			{"label": "Принять венец · Чёрный Оклад + Трупный озноб в колоду", "fx": {"oklad": true, "phobia": "phobia_chill"}},
			{"label": "Согреться у жаровни · Исцелить 12 ОЗ", "fx": {"heal": 12}}
		]
	},
	{
		"id": "fallen_echo",
		"art": [1, 2, 0],
		"title": "Могила предшественника",
		"text": "Из-под снега торчит почерневший киот и обрывок алой нити. Здесь сгинул тот, кто шёл через Белое Безмолвие до вас.",
		"choices": [
			{"label": "Поднять реликвию павшего · Забрать Эхо Химеры (+3 к силе)", "fx": {"echo": true}},
			{"label": "Собрать монеты и воск · +30 серебра и +8 ОЗ", "fx": {"silver": 30, "heal": 8}}
		]
	},
	{
		"id": "forty_lamps",
		"art": [1, 0, 1],
		"title": "Сорок лампад",
		"text": "В брошенной моленной висят сорок лампад — по одной на каждую ночь без солнца. Горят только три, и масла хватит лишь на одно дело.",
		"choices": [
			{"label": "Затеплить от своей крови (-7 ОЗ) · Свеча в начале боя +1 до конца похода", "fx": {"hp": -7, "base_light": 1}},
			{"label": "Слить масло · +28 серебра, но +12 Морока", "fx": {"silver": 28, "madness": 12}},
			{"label": "Постоять в тепле · Снять 25 Морока", "fx": {"madness": -25}}
		]
	},
	{
		"id": "sleeping_bear",
		"art": [1, 1, 1],
		"title": "Спящий шатун",
		"text": "Под корнями выворотня спит медведь, весь в инее. Возле лапы лежит старый капкан, а в берлоге тепло, как в избе.",
		"choices": [
			{"label": "Вытащить капкан · 60%: карта «Волчий капкан» (+3), иначе -10 ОЗ", "fx": {"chance": 60, "win": {"add_card": "wolf_jaw_trap", "bonus": 3}, "lose": {"hp": -10}}},
			{"label": "Оставить мёд (12 серебра) · +6 макс. ОЗ", "cost": 12, "fx": {"max_hp": 6}},
			{"label": "Погреться у входа · Исцелить 9 ОЗ", "fx": {"heal": 9}}
		]
	},
	{
		"id": "black_ferryman",
		"art": [1, 2, 1],
		"title": "Перевозчик",
		"text": "На чёрной воде стоит лодка. Человек под капюшоном поднимает фонарь: «Серебро беру. Страхи тоже беру. Имён не спрашиваю».",
		"choices": [
			{"label": "Перейти по льду самому · 50%: +40 серебра, иначе -8 ОЗ", "fx": {"chance": 50, "win": {"silver": 40}, "lose": {"hp": -8}}},
			{"label": "Заплатить 18 серебра · Переправа прямо в Красную Швейню", "cost": 18, "fx": {"go_stitch": true}},
			{"label": "Отдать страх · Смыть одну Фобию и исцелить 5 ОЗ", "need": "phobia", "fx": {"purge_phobia": true, "heal": 5}}
		]
	},
	{
		"id": "wedding_sleigh",
		"art": [2, 0, 0],
		"title": "Свадебный поезд",
		"text": "Сквозь метель без единой лошади катятся расписные сани. Бубенцы звенят, место невесты пусто, а на сиденье лежит чьё-то приданое.",
		"choices": [
			{"label": "Взять приданое · +40 серебра и +20 Морока", "fx": {"silver": 40, "madness": 20}},
			{"label": "Сесть в сани · Карта «Сполохи зари» и Фобия «Двойник» в колоду", "fx": {"add_card": "northern_aurora", "phobia": "phobia_mimic"}},
			{"label": "Поклониться до земли · Исцелить 8 ОЗ и снять 8 Морока", "fx": {"heal": 8, "madness": -8}}
		]
	},
	{
		"id": "bone_dice",
		"art": [2, 1, 0],
		"title": "Кости у костра",
		"text": "Трое в надвинутых капюшонах мечут резные кости. Лиц не видно, но место в кругу для вас уже расчищено от снега.",
		"choices": [
			{"label": "Взять уголёк и уйти · Снять 10 Морока и исцелить 4 ОЗ", "fx": {"madness": -10, "heal": 4}},
			{"label": "Поставить 15 серебра · 50%: выиграть 45, иначе ничего", "cost": 15, "fx": {"chance": 50, "win": {"silver": 45}, "lose": {}}},
			{"label": "Поставить кровь · 50%: Чёрный Оклад, иначе -13 ОЗ", "fx": {"chance": 50, "win": {"oklad": true}, "lose": {"hp": -13}}}
		]
	},
	{
		"id": "snow_bell",
		"art": [2, 0, 1],
		"title": "Колокольчик в сугробе",
		"text": "Из сугроба торчит ручной колокольчик с красной лентой. Рядом начинаются маленькие следы и через десять шагов обрываются.",
		"choices": [
			{"label": "Позвонить · Карта «Дальний благовест» (+4 к силе), +10 Морока", "fx": {"add_card": "sunken_chime", "bonus": 4, "madness": 10}},
			{"label": "Закопать поглубже · +4 макс. ОЗ", "fx": {"max_hp": 4}},
			{"label": "Забрать на продажу · +22 серебра", "fx": {"silver": 22}}
		]
	},
	{
		"id": "drowned_library",
		"art": [2, 1, 1],
		"title": "Подмокшая книжница",
		"text": "Келья по колено в чёрной воде. Книги разбухли, буквы сползли со страниц и плавают у самых сапог, складываясь в ваше имя.",
		"choices": [
			{"label": "Дочитать до конца · «Кровавая роса» на случайную карту, +14 Морока", "fx": {"seal": "blood", "madness": 14}},
			{"label": "Вынуть закладку · Карта «Рябиновый крест» (+2 к силе)", "fx": {"add_card": "rowan_cross", "bonus": 2}},
			{"label": "Просушить у свечи · «Восковая печать» на случайную карту, -5 ОЗ", "fx": {"seal": "wax", "hp": -5}}
		]
	},
	{
		"id": "midnight_bath", "found": true,
		"art": [3, 0, 0],
		"title": "Баня в полночь",
		"text": "Дверь приоткрыта, из щели тянет паром и берёзовым листом. В третий пар люди не ходят: в нём моется хозяин.",
		"choices": [
			{"label": "Войти и поклониться · Исцелить 18 ОЗ, но +16 Морока", "fx": {"heal": 18, "madness": 16}},
			{"label": "Оставить мыло и 14 серебра · «Восковая печать» на случайную карту и +4 макс. ОЗ", "cost": 14, "fx": {"seal": "wax", "max_hp": 4}},
			{"label": "Подпереть дверь снаружи · 55%: +38 серебра, иначе -9 ОЗ", "fx": {"chance": 55, "win": {"silver": 38}, "lose": {"hp": -9}}}
		]
	},
	{
		"id": "ice_lace", "found": true,
		"art": [3, 1, 0],
		"title": "Ледяная кружевница",
		"text": "Старуха сидит посреди озера и плетёт кружево из инея. Коклюшки стучат ровно, как сердце. «Дай нитку подержать, — просит она. — Свою».",
		"choices": [
			{"label": "Дать нитку · Перейти прямо в Красную Швейню, но -6 ОЗ", "fx": {"go_stitch": true, "hp": -6}},
			{"label": "Купить кружево за 16 серебра · Карта «Мёрзлая слеза» (+3 к силе)", "cost": 16, "fx": {"add_card": "frozen_tear", "bonus": 3}},
			{"label": "Посидеть рядом молча · Снять 20 Морока", "fx": {"madness": -20}}
		]
	},
	{
		"id": "raven_market", "found": true,
		"art": [3, 0, 1],
		"title": "Воронья ярмарка",
		"text": "На поваленной сосне сидят вороны в платочках и меняются пуговицами. Одна косится на вашу свечу и сдвигается, уступая место.",
		"choices": [
			{"label": "Выменять блестящее за 20 серебра · Чёрный Оклад", "cost": 20, "fx": {"oklad": true}},
			{"label": "Продать страх · Смыть одну Фобию и +15 серебра", "need": "phobia", "fx": {"purge_phobia": true, "silver": 15}},
			{"label": "Стащить кошель · +32 серебра и Фобия «Паучья кудель» в колоду", "fx": {"silver": 32, "phobia": "phobia_web"}}
		]
	},
	{
		"id": "star_tower", "found": true,
		"art": [3, 1, 1],
		"title": "Вышка под звездой",
		"text": "Над заброшенной вышкой горит одна звезда, такая яркая, что от лестницы падает тень. Сорок ночей её здесь не было.",
		"choices": [
			{"label": "Подняться и зажечь от неё свечу (-6 ОЗ) · Свеча в начале боя +1 до конца похода", "fx": {"hp": -6, "base_light": 1}},
			{"label": "Поймать луч в оклад · Позолотить случайную карту, +10 Морока", "fx": {"seal": "gold", "madness": 10}},
			{"label": "Уснуть под звездой · Исцелить 12 ОЗ", "fx": {"heal": 12}}
		]
	},
	{
		"id": "self_painting",
		"art": [4, 0, 0],
		"title": "Сырая киноварь",
		"text": "В пустой избе за столом сама собой ходит по доске беличья кисть. Уже написаны изба, стол и вы у порога. Кисть обмакнулась в киноварь и замерла над тем местом, где у вас сердце.",
		"choices": [
			{"label": "Подставить ладонь (-6 ОЗ) · Позолотить случайную карту и +4 макс. ОЗ", "fx": {"hp": -6, "seal": "gold", "max_hp": 4}},
			{"label": "Снять доску со станка · Карта «Ненаписанный лик», +12 Морока", "fx": {"add_card": "blank_face", "madness": 12}},
			{"label": "Вымыть кисть · Снять 20 Морока", "fx": {"madness": -20}}
		]
	},
	{
		"id": "thread_well",
		"art": [4, 1, 0],
		"title": "Красный колодец",
		"text": "Колодец доверху полон красных нитей. Ворот крутится, наматывает их на вал, а из глубины доносится бабий голос. Просит придержать конец, пока она вденет нитку в иглу.",
		"choices": [
			{"label": "Тянуть нить · Перейти прямо в Красную Швейню, +12 Морока", "fx": {"go_stitch": true, "madness": 12}},
			{"label": "Смотать клубок · Карта «Живая катушка» и +15 серебра", "fx": {"add_card": "living_spool", "silver": 15}},
			{"label": "Напиться · 55%: исцелить 18 ОЗ, иначе +20 Морока", "fx": {"chance": 55, "win": {"heal": 18}, "lose": {"madness": 20}}}
		]
	},
	{
		"id": "black_candle_twin",
		"art": [4, 2, 0],
		"title": "Встречный огонёк",
		"text": "Сквозь пургу вам навстречу идёт человек с чёрной свечой. Смахнул с бровей снег, и вы узнали себя. Он заслонил огонёк ладонью и спросил, далеко ли ещё до того места, где вы разошлись.",
		"choices": [
			{"label": "Поменяться свечами · Чёрный Оклад, но свеча в начале боя -1 до конца похода", "fx": {"oklad": true, "base_light": -1}},
			{"label": "Обняться · «Чёрное стекло» на случайную карту и Двойник в колоду", "fx": {"seal": "glass", "phobia": "phobia_mimic"}},
			{"label": "Уступить дорогу · Исцелить 10 ОЗ", "fx": {"heal": 10}}
		]
	},
	{
		"id": "frozen_battle",
		"art": [4, 0, 1],
		"title": "Рать подо льдом",
		"text": "Под прозрачным льдом лежат шлемы и копья целой рати, ровно, как в оружейной. Под одним наносником ходит желвак. Прямо под вашим сапогом всплыл и расплющился о лёд пузырёк воздуха.",
		"choices": [
			{"label": "Вырубить копьё · 55%: карта «Фитиль-копьё» (+4 к силе), иначе -9 ОЗ", "fx": {"chance": 55, "win": {"add_card": "wick_spear", "bonus": 4}, "lose": {"hp": -9}}},
			{"label": "Собрать медь со льда · +30 серебра и Трупный озноб в колоду", "fx": {"silver": 30, "phobia": "phobia_chill"}},
			{"label": "Прочесть над ними молитву · Снять 15 Морока и исцелить 5 ОЗ", "fx": {"madness": -15, "heal": 5}}
		]
	},
	{
		"id": "road_lantern", "lantern": false,
		"art": [4, 1, 1],
		"title": "Фонарик на дороге",
		"text": "Посреди снежной дороги горит маленький слюдяной фонарик. Дужка обмотана овечьей шерстью, чтоб пальцы не мёрзли. От фонарика в ельник уходят следы маленьких валенок.",
		"choices": [
			{"label": "Поднять фонарь · Он осветит путь за Чёрную Икону, +10 Морока", "fx": {"lantern": true, "madness": 10}},
			{"label": "Идти по следам · Исцелить 10 ОЗ", "fx": {"heal": 10}},
			{"label": "Продать фонарь · +26 серебра", "fx": {"silver": 26}}
		]
	},
	{
		"id": "lantern_cabin", "lantern": true,
		"art": [4, 2, 1],
		"title": "Сторожка в ельнике",
		"text": "С фонариком в руке вы вышли по следам к сторожке. Дверь открыла девочка в одних чулках. «Ну вот, довёл», сказала она фонарику, а потом посмотрела на вас: отдадите или вам нужнее?",
		"choices": [
			{"label": "Вернуть фонарь · +10 макс. ОЗ и снять 30 Морока, но фонаря больше нет", "fx": {"lantern": false, "max_hp": 10, "madness": -30}},
			{"label": "Спросить дорогу и оставить фонарь себе · Исцелить 12 ОЗ", "fx": {"heal": 12}},
			{"label": "Попросить оберег в путь (-6 ОЗ) · Чёрный Оклад, фонарь остаётся", "fx": {"hp": -6, "oklad": true}}
		]
	}
]
