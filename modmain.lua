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
	"components/aoeweapon_leap",
	"components/aoeweapon_lunge",
	"components/armor",
	"components/aura",
	"components/brightmarespawner",
	"components/builder",
	"components/combat",
	"components/complexprojectile",
	"components/corruption",
	"components/dryingrack",
	"components/dryingracksaltcollector",
	"components/equippable",
	"components/explosive",
	"components/explosiveresist",
	"components/finiteuses",
	"components/forgerepair",
	"components/groundpounder",
	"components/inventory",
	"components/joustsource",
	"components/planarentity",
	"components/playercontroller",
	"components/projectile",
	"components/sanity",
	"components/sanityaura",
	"components/shadowcreaturespawner",
	"components/skilltreeupdater",
	"components/tackler",
	"components/wagpunk_arena_manager",
	-- prefabs
	"prefabs/alterguardian_laser",
	"prefabs/alterguardianhat",
	"prefabs/antlion",
	"prefabs/atrium_ritual_organs",
	"prefabs/beargerfur_sack",
	"prefabs/birdcage",
	"prefabs/bramblefx",
	"prefabs/brilliance_projectile_fx",
	"prefabs/charlie_boss",
	"prefabs/deerclops_laser",
	"prefabs/dragonflychest",
	"prefabs/dreadstone",
	"prefabs/flower",
	"prefabs/foodbuffs",
	"prefabs/gestalt_guard_evolved",
	"prefabs/king_cane",
	"prefabs/meatrack2",
	"prefabs/merm_fx",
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
	"prefabs/trident",
	"prefabs/voidcloth_boomerang",
	"prefabs/voidcloth_scythe",
	"prefabs/wonkey",
	"prefabs/world",
	"prefabs/wortox",
	"prefabs/wortox_soul_spawn",
	"prefabs/wx78_taser_projectile",
	"screens/playerhud",
	"stategraphs/SGabigail",
	"stategraphs/SGdeerclops",
	"stategraphs/SGmosquito",
	"stategraphs/SGstalker",
	"stategraphs/SGwilson",
	"stategraphs/SGwilson_client",
	"stategraphs/SGwx78_possessedbody",
	-- widgets
	"widgets/invslot",
	"widgets/itemtile",
	"widgets/controls",
	"widgets/redux/craftingmenu_hud",
	"widgets/statusdisplays",
	"widgets/templates",
	-- root
	"aoeutil",
	"componentactions",
	"componentutil",
	"only_dazui",
	"tools_mutable",
}
for i = 1, #postinit do
	modimport("postinit/" .. postinit[i])
end
