Assets = {
	Asset("ATLAS", "images/crystalpanel.xml"),
	Asset("IMAGE", "images/crystalpanel.tex"),
	Asset("ATLAS", "images/hud/nightmarebadge.xml"),
	Asset("IMAGE", "images/hud/nightmarebadge.tex"),
	Asset("ATLAS", "images/names_gold_civi.xml"),
	Asset("ATLAS", "images/names_gold_cn_civi.xml"),
	Asset("ATLAS", "images/names_gold_cn_miotan.xml"),
	Asset("ATLAS", "images/names_gold_dummy.xml"),
	Asset("ATLAS", "images/names_gold_cn_dummy.xml"),
	Asset("SOUNDPACKAGE", "sound/nightstories.fev"),
	Asset("ANIM", "anim/glash_fx.zip"), -- GLASH FX FOR ROD OF GLASS AND RING OF FRIENDSHIP.
}

PrefabFiles = {
	"blackholestaff",
	"book_wetness",
	"buff_glash",
	"buff_nightfuel",
	"chesspiece_headuck",
	"civi_crystal",
	"civi",
	"cookpackage",
	"dummy_books",
	"dummy",
	"nightpack",
	"friendshipring",
	"friendshiptotem_buff",
	"glash",
	"horrorchain",
	"lantern_mio_fx",
	"lunarshadow",
	"miotan",
	"moonglasshammer",
	"moonglasspickaxe",
	"ns_skins",
	"ns_spices",
	"ns_queen_torch_projectile",
	"portable_wardrobe_wrap",
	"saltlick_dreadstone",
	"skilltree_respec_tool",
}

GA.Assets.RegisterCharacter("miotan", "FEMALE")
GA.Assets.RegisterCharacter("dummy", "FEMALE")
GA.Assets.RegisterCharacter("civi", "DUCK")

GA.Assets.RegisterMinimapAtlas("ns_minimap")

GA.Assets.RegisterItemAtlas("ns_inventoryimages")
GA.Assets.RegisterItemAtlas("hud/dummy_status_health")
