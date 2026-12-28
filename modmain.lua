local is_dev = not modname:find("workshop-")

function devassert(value, message)
	if not value then
		if is_dev then
			GLOBAL.error(message, 2)
		end
		print(modname .. ": " .. message)
	end
	return value
end

local main = {
	-- high priority
	"glassicapi",
	"assets",
	"tuning",
	"strings",
	-- medium priority
	"actions",
	"crystals",
	"containerwidgets",
	"prefabskin",
	"recipes",
	"spices",
	-- low priority
}

for i = 1, #main do
	modimport("main/" .. main[i])
end

local postinit = {
	-- components
	"components/armor",
	"components/brightmarespawner",
	"components/builder",
	"components/bundler",
	"components/charliecutscene",
	"components/combat",
	"components/corruption",
	"components/dryingrack",
	"components/dryingracksaltcollector",
	"components/equippable",
	"components/finiteuses",
	"components/forgerepair",
	"components/inventory",
	"components/planarentity",
	"components/playercontroller",
	"components/sanity",
	"components/sanityaura",
	"components/shadowcreaturespawner",
	"components/skilltreeupdater",
	"components/spellcaster",
	"components/trader",
	"components/wagpunk_arena_manager",
	-- prefabs
	"prefabs/alterguardianhat",
	"prefabs/antlion",
	"prefabs/atrium_ritual_organs",
	"prefabs/beargerfur_sack",
	"prefabs/birdcage",
	"prefabs/brilliance_projectile_fx",
	"prefabs/charlie_boss",
	"prefabs/dragonflychest",
	"prefabs/dreadstone",
	"prefabs/flower",
	"prefabs/gems",
	"prefabs/gestalt_guard_evolved",
	"prefabs/king_cane",
	"prefabs/meatrack2",
	"prefabs/multiplayer_portal_moonrock",
	"prefabs/nightmarecreatures",
	"prefabs/nightmarefuel",
	"prefabs/pigking",
	"prefabs/player_classified",
	"prefabs/pocketwatch_recall",
	"prefabs/punchingbag",
	"prefabs/queen_torch",
	"prefabs/sculptingtable",
	"prefabs/shadow_container",
	"prefabs/shadowheart",
	"prefabs/staff_common",
	"prefabs/voidcloth_boomerang",
	"prefabs/wonkey",
	"prefabs/world",
	"screens/playerhud",
	"stategraphs/SGstalker",
	-- widgets
	"widgets/invslot",
	"widgets/itemtile",
	"widgets/controls",
	"widgets/redux/craftingmenu_hud",
	"widgets/statusdisplays",
	"widgets/templates",
	-- root
	"componentutil",
	"horrorchain",
	"only_dazui",
	"tools_mutable",
}
for i = 1, #postinit do
	modimport("postinit/" .. postinit[i])
end
