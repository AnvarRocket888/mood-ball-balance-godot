extends RefCounted


func run(t) -> void:
	t.eq(QuestCatalog.DEFINITIONS.size(), 4, "4 quests")
	t.eq(QuestCatalog.by_id("check_in").reward, 5, "check_in reward")
	t.eq(QuestCatalog.by_id("three_checkins").reward, 10, "three reward")
	t.eq(QuestCatalog.by_id("add_note").reward, 8, "note reward")
	t.eq(QuestCatalog.by_id("add_tag").reward, 8, "tag reward")
	t.eq(QuestCatalog.by_id("check_in").title, "First Light", "title")

	t.eq(ShopCatalog.ITEMS.size(), 12, "12 shop items")
	t.eq(ShopCatalog.by_id("aura_aurora").price, 120, "aura price")
	t.eq(ShopCatalog.by_id("aura_moonlight").price, 150, "moonlight price")
	t.eq(ShopCatalog.by_id("landscape_deepsea").price, 150, "deepsea price")
	t.eq(ShopCatalog.default_id("ballAura"), "aura_classic", "default aura")
	t.eq(ShopCatalog.default_id("backdrop"), "backdrop_soft", "default backdrop")
	t.eq(ShopCatalog.default_id("stringGlow"), "string_classic", "default string")
	t.eq(ShopCatalog.default_id("landscapePalette"), "landscape_classic", "default landscape")
	t.eq(ShopCatalog.items_for("ballAura").size(), 4, "4 auras")
	t.eq(ShopCatalog.by_id("aura_aurora").category, "ballAura", "category")

	t.eq(ConstellationCatalog.ITEMS.size(), 12, "12 constellations")
	t.eq(ConstellationCatalog.by_id("quiet_anchor").price, 40, "anchor price")
	t.eq(ConstellationCatalog.by_id("northbound").price, 400, "northbound price")
	t.eq(ConstellationCatalog.by_id("northbound").seed, 131, "seed")
	t.eq(ConstellationCatalog.by_id("hollow_tide").name, "Hollow Tide", "name")

	t.eq(Cosmetics.aura_tint("aura_classic"), null, "classic tint")
	t.eq(Cosmetics.aura_tint("aura_aurora"), Color("4fd1c5"), "aurora tint")
	t.eq(Cosmetics.string_color("string_gold"), Color("f5c93a"), "gold string")
	t.eq(Cosmetics.backdrop_asset("backdrop_horizon"), "res://game/assets/images/backgrounds/background_nebula_horizon.png", "backdrop")
	t.eq(Cosmetics.landscape_palette("landscape_classic").size(), 3, "palette")
	t.eq(Cosmetics.landscape_palette("landscape_sunrise").size(), 3, "sunrise palette")
