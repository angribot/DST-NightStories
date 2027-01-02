local CHARACTER_INGREDIENT = GLOBAL.CHARACTER_INGREDIENT
local STRINGS = GLOBAL.STRINGS
local TECH = GLOBAL.TECH

local SortAfter = GA.Recipes.SortAfter
local SortBefore = GA.Recipes.SortBefore

local CIVITECH_ONE = { CIVITECH = 1 }
local CIVITECH_TWO = { CIVITECH = 2 }

GA.Tech.Register({ { name = "CIVITECH", bonus = true } })
GA.Tech.ExtendTree("MOONORB_LOW", CIVITECH_ONE)
GA.Tech.ExtendTree("MOONORB_UPGRADED", CIVITECH_TWO)
GA.Tech.ExtendTree("MOON_ALTAR_FULL", CIVITECH_TWO)
-- Glassic API scripts/glassicapi/internal/tech.lua:extend_tree (4c09dcc): rejects a missing tree, and Island Adventures adds this one after this mod loads
AddSimPostInit(function()
	if TUNING.PROTOTYPER_TREES.OBSIDIAN_BENCH then
		GA.Tech.ExtendTree("OBSIDIAN_BENCH", CIVITECH_TWO)
	end
end)
TECH.LOST.CIVITECH = 10

STRINGS.NAMES.CIVI_REDGEM = STRINGS.NAMES.REDGEM
STRINGS.NAMES.CIVI_BLUEGEM = STRINGS.NAMES.BLUEGEM
STRINGS.NAMES.CIVI_DARKCRYSTAL = STRINGS.NAMES.DARKCRYSTAL
STRINGS.NAMES.CIVI_LIGHTCRYSTAL = STRINGS.NAMES.LIGHTCRYSTAL

AddCharacterRecipe("civi_redgem", { Ingredient("bluegem", 1), Ingredient("nightmarefuel", 1) }, TECH.NONE, {
	builder_tag = "ns_builder_civi",
	product = "redgem",
}, { "MAGIC", "REFINE" })
SortBefore("civi_redgem", "purplegem", "MAGIC")
SortBefore("civi_redgem", "purplegem", "REFINE")

AddCharacterRecipe("civi_bluegem", { Ingredient("redgem", 1), Ingredient("nightmarefuel", 1) }, TECH.NONE, {
	builder_tag = "ns_builder_civi",
	product = "bluegem",
}, { "MAGIC", "REFINE" })
SortAfter("civi_bluegem", "civi_redgem", "MAGIC")
SortAfter("civi_bluegem", "civi_redgem", "REFINE")

AddCharacterRecipe(
	"darkcrystal",
	{ Ingredient("purplegem", 1), Ingredient("nightmarefuel", 4) },
	TECH.NONE,
	{ builder_tag = "ns_builder_civi", no_deconstruction = true },
	{ "MAGIC", "REFINE" }
)
SortAfter("darkcrystal", "purplegem", "MAGIC")
SortAfter("darkcrystal", "purplegem", "REFINE")

AddCharacterRecipe(
	"lightcrystal",
	{ Ingredient("purplegem", 1), Ingredient("moonglass", 4) },
	TECH.NONE,
	{ builder_tag = "ns_builder_civi", no_deconstruction = true },
	{ "MAGIC", "REFINE" }
)
SortAfter("lightcrystal", "darkcrystal", "MAGIC")
SortAfter("lightcrystal", "darkcrystal", "REFINE")

AddRecipe2("civi_purebrilliance", { Ingredient("horrorfuel", 1), Ingredient("moonglass", 1) }, TECH.LUNARFORGING_TWO, {
	nounlock = true,
	builder_tag = "ns_builder_civi",
	product = "purebrilliance",
	description = "civi_purebrilliance",
})
SortAfter("civi_purebrilliance", "lunarplant_kit", "CRAFTING_STATION")

AddRecipe2("civi_lunarplant_husk", { Ingredient("voidcloth", 1), Ingredient("purebrilliance", 1) }, TECH.LUNARFORGING_TWO, {
	nounlock = true,
	builder_tag = "ns_builder_civi",
	product = "lunarplant_husk",
	description = "civi_lunarplant_husk",
})
SortAfter("civi_lunarplant_husk", "civi_purebrilliance", "CRAFTING_STATION")

AddRecipe2("civi_horrorfuel", { Ingredient("purebrilliance", 1), Ingredient("nightmarefuel", 1) }, TECH.SHADOWFORGING_TWO, {
	nounlock = true,
	builder_tag = "ns_builder_civi",
	product = "horrorfuel",
	description = "civi_horrorfuel",
})
SortAfter("civi_horrorfuel", "voidcloth_kit", "CRAFTING_STATION")

AddRecipe2("civi_voidcloth", { Ingredient("lunarplant_husk", 1), Ingredient("horrorfuel", 1) }, TECH.SHADOWFORGING_TWO, {
	nounlock = true,
	builder_tag = "ns_builder_civi",
	product = "voidcloth",
	description = "civi_voidcloth",
})
SortAfter("civi_voidcloth", "civi_horrorfuel", "CRAFTING_STATION")

AddRecipe2("nightpack", { Ingredient("darkcrystal", 1), Ingredient("lightcrystal", 1), Ingredient("nightmarefuel", 5) }, CIVITECH_ONE, {
	nounlock = true,
	builder_tag = "ns_builder_civi",
	no_deconstruction = function(inst)
		return inst:HasTag("nightpack_blighted")
	end,
})

AddRecipe2(
	"friendshipring",
	{ Ingredient("moonrocknugget", 4), Ingredient("moonglass", 4), Ingredient("nightmarefuel", 4) },
	CIVITECH_TWO,
	{ nounlock = true, builder_tag = "ns_builder_civi" }
)
SortAfter("friendshipring", "nightpack", "CRAFTING_STATION")

AddDeconstructRecipe("friendshiptotem_dark", { Ingredient("moonrocknugget", 4), Ingredient("moonglass", 4), Ingredient("nightmarefuel", 4), Ingredient("darkcrystal", 1) })
AddDeconstructRecipe("friendshiptotem_light", { Ingredient("moonrocknugget", 4), Ingredient("moonglass", 4), Ingredient("nightmarefuel", 4), Ingredient("lightcrystal", 1) })

AddCharacterRecipe("dummy_soulsplit_1", { Ingredient(CHARACTER_INGREDIENT.SANITY, 20) }, TECH.NONE, {
	builder_tag = "ns_builder_dummy",
	product = "nightmarefuel",
	nameoverride = "dummy_soulsplit_1",
	description = "dummy_soulsplit_1",
	actionstr = "SOULSPLIT",
})

AddCharacterRecipe("dummy_soulsplit_2", { Ingredient(CHARACTER_INGREDIENT.SANITY, 60) }, TECH.SHADOWFORGING_TWO, {
	builder_tag = "ns_builder_dummy",
	station_tag = "shadow_forge",
	force_hint = true,
	product = "horrorfuel",
	nameoverride = "dummy_soulsplit_2",
	description = "dummy_soulsplit_2",
	actionstr = "SOULSPLIT",
}, { "CRAFTING_STATION" })
SortAfter("dummy_soulsplit_2", "dummy_soulsplit_1", "CHARACTER")
SortAfter("dummy_soulsplit_2", "slingshot_handle_voidcloth", "CRAFTING_STATION")

local shadowglash = AddCharacterRecipe(
	"shadowglash_builder",
	{ Ingredient("nightmarefuel", 1) },
	TECH.NONE,
	{ builder_tag = "ns_builder_dummy", no_deconstruction = true, sg_state = "domediumaction" }
)

local SHADOWGLASH_INGREDIENTS = {
	nightmarefuel = { Ingredient("nightmarefuel", 1) },
	horrorfuel = { Ingredient("horrorfuel", 1) },
}

function shadowglash.GetFuel(inventory)
	return inventory:Has("horrorfuel", 1, true) and "horrorfuel" or "nightmarefuel"
end

-- Vanilla recipe.lua:GetValidRecipe (770015): returns the shared AllRecipes entry, so a player-specific fuel choice must not mutate it.
function shadowglash.ForInventory(inventory)
	return GLOBAL.setmetatable({ ingredients = SHADOWGLASH_INGREDIENTS[shadowglash.GetFuel(inventory)] }, { __index = shadowglash })
end

AddCharacterRecipe("book_harvest", { Ingredient("papyrus", 2), Ingredient(CHARACTER_INGREDIENT.SANITY, 15) }, TECH.SCIENCE_TWO, { builder_tag = "ns_builder_dummy" })

AddCharacterRecipe("book_toggledownfall", { Ingredient("papyrus", 2), Ingredient(CHARACTER_INGREDIENT.SANITY, 30) }, TECH.MAGIC_THREE, { builder_tag = "ns_builder_dummy" })

AddRecipe2(
	"blackholestaff",
	{ Ingredient("horrorfuel", 4), Ingredient("orangegem", 2), Ingredient("voidcloth", 2) },
	TECH.SHADOWFORGING_TWO,
	{ nounlock = true, station_tag = "shadow_forge", builder_tag = "ns_builder_dummy" }
)
SortAfter("blackholestaff", "voidcloth_boomerang", "CRAFTING_STATION")

AddCharacterRecipe("skilltree_respec_tool", { Ingredient("moonglass", 1), Ingredient("nightmarefuel", 1) }, TECH.NONE, { builder_tag = "skilltree_characters" })
SortBefore("skilltree_respec_tool", "transmute_log", "CHARACTER")

AddRecipe2("lunarshadow", { Ingredient("coolant", 3), Ingredient("sword_lunarplant", 1), Ingredient("voidcloth_scythe", 1) }, TECH.WAGPUNK_WORKSTATION_TWO, {
	nounlock = true,
	no_deconstruction = function(inst)
		return inst.buffed ~= nil and inst.buffed:value()
	end,
})
SortAfter("lunarshadow", "wagpunk_workstation_security_pulse_cage", "CRAFTING_STATION")

AddRecipe2("horrorchain", { Ingredient("horrorfuel", 4), Ingredient("voidcloth", 2) }, TECH.SHADOWFORGING_TWO, { nounlock = true, station_tag = "shadow_forge" })
SortAfter("horrorchain", "voidcloth_scythe", "CRAFTING_STATION")

AddCharacterRecipe(
	"cookpackagewrap",
	{ Ingredient("portablecookpot_item", 1), Ingredient("bundlewrap", 4) },
	TECH.NONE,
	{ builder_tag = "masterchef", numtogive = 4 },
	{ "COOKING" }
)
SortAfter("cookpackagewrap", "portablespicer_item", "CHARACTER")
SortAfter("cookpackagewrap", "portablespicer_item", "COOKING")
AddCharacterRecipe("cookgiftwrap", { Ingredient("portablecookpot_item", 1), Ingredient("giftwrap", 4) }, TECH.NONE, { builder_tag = "masterchef", numtogive = 4 }, { "COOKING" })
SortAfter("cookgiftwrap", "cookpackagewrap", "CHARACTER")
SortAfter("cookgiftwrap", "cookpackagewrap", "COOKING")

AddRecipe2(
	"spice_cactus",
	{ Ingredient("cactus_meat", 2), Ingredient("cactus_flower", 1) },
	TECH.FOODPROCESSING_ONE,
	{ nounlock = true, numtogive = 2, builder_tag = "professionalchef", no_deconstruction = true }
)
SortAfter("spice_cactus", "spice_salt", "CRAFTING_STATION")

AddRecipe2(
	"spice_moonglass",
	{ Ingredient("purebrilliance", 3) },
	TECH.FOODPROCESSING_ONE,
	{ nounlock = true, numtogive = 2, builder_tag = "professionalchef", no_deconstruction = true }
)
SortAfter("spice_moonglass", "spice_cactus", "CRAFTING_STATION")

AddRecipe2("portable_wardrobe_wrap", { Ingredient("giftwrap", 1), Ingredient("nightmarefuel", 1) }, TECH.MAGIC_THREE, { no_deconstruction = true }, { "MAGIC", "DECOR" })
SortAfter("portable_wardrobe_wrap", "wardrobe", "DECOR")

AddRecipe2(
	"saltlick_dreadstone",
	{ Ingredient("boards", 2), Ingredient("dreadstone", TUNING.SALTLICK_DREADSTONE_RECIPE_COST) },
	TECH.SCIENCE_TWO,
	{ placer = "saltlick_dreadstone_placer", min_spacing = 2 },
	{ "STRUCTURES", "RIDING" }
)
SortAfter("saltlick_dreadstone", "saltlick_improved", "STRUCTURES")
SortAfter("saltlick_dreadstone", "saltlick_improved", "RIDING")

AddRecipe2(
	"chesspiece_headuck_builder",
	{ Ingredient(GLOBAL.TECH_INGREDIENT.SCULPTING, 2), Ingredient("rocks", 2) },
	TECH.LOST,
	{ nounlock = true, actionstr = "SCULPTING", image = "chesspiece_headuck.tex" }
)

AddRecipe2(
	"book_wetness",
	{ Ingredient("book_rain", 1), Ingredient("book_temperature", 1), Ingredient("malbatross_feather", 10) },
	TECH.BOOKCRAFT_ONE,
	{ nounlock = true, builder_tag = "reader" },
	{ "CHARACTER" }
)
SortAfter("book_wetness", "book_rain", "CHARACTER")

AddRecipe2(
	"moonglasspickaxe",
	{ Ingredient("twigs", 2), Ingredient("moonglass", 3) },
	TECH.CELESTIAL_THREE,
	{ description = "moonglassaxe", station_tag = "celestial_station" },
	{ "CRAFTING_STATION", "TOOLS" }
)
SortAfter("moonglasspickaxe", "moonglassaxe", "CRAFTING_STATION")
SortAfter("moonglasspickaxe", "moonglassaxe", "TOOLS")

AddRecipe2(
	"moonglasshammer",
	{ Ingredient("twigs", 3), Ingredient("cutgrass", 6), Ingredient("moonglass", 3) },
	TECH.CELESTIAL_THREE,
	{ description = "moonglassaxe", station_tag = "celestial_station" },
	{ "CRAFTING_STATION", "TOOLS" }
)
SortAfter("moonglasshammer", "moonglasspickaxe", "CRAFTING_STATION")
SortAfter("moonglasshammer", "moonglasspickaxe", "TOOLS")
