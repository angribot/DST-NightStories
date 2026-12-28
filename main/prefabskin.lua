-- Civi
local armor_skeleton_clear_fn = GLOBAL.armorskeleton_clear_fn
function GLOBAL.armorskeleton_clear_fn(inst)
	inst.foleysound = "dontstarve/movement/foley/bone"
	armor_skeleton_clear_fn(inst)
end

-- Mio
-- fix lantern reskin in inventory
local _lantern_init_fn = GLOBAL.lantern_init_fn
GLOBAL.lantern_init_fn = function(inst, ...)
	_lantern_init_fn(inst, ...)
	if inst.components.inventoryitem then
		inst.components.inventoryitem:ChangeImageName(inst:GetSkinName())
	end
end

local _lantern_clear_fn = GLOBAL.lantern_clear_fn
GLOBAL.lantern_clear_fn = function(inst, ...)
	_lantern_clear_fn(inst, ...)
	if inst.components.inventoryitem then
		inst.components.inventoryitem:ChangeImageName()
	end
end

-- [[ Glassic Item Skins ]] --
-- Moon Glass Axe
if not GLOBAL.rawget(GLOBAL, "moonglassaxe_clear_fn") then
	GLOBAL.moonglassaxe_clear_fn = function(inst)
		GLOBAL.basic_clear_fn(inst, "glassaxe")
	end
end

-- Moon Glass Hammer
GLOBAL.moonglasshammer_clear_fn = function(inst)
	GLOBAL.basic_clear_fn(inst, "glasshammer")
end

-- Moon Glass Pickaxe
local function set_moonglasspickaxe_bank(inst, bank)
	local floater = inst.components.floater
	floater:SetSwapData({ sym_build = "glasspickaxe", sym_name = "swap_glasspickaxe", bank = bank })
	if not floater:IsFloating() then
		inst.AnimState:SetBankAndPlayAnimation(bank, "idle")
	end
end

GLOBAL.moonglasspickaxe_northern_init_fn = function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	set_moonglasspickaxe_bank(inst, "glasspickaxe_northern")
	GA.Skins.BasicInitFn(inst)
end

GLOBAL.moonglasspickaxe_clear_fn = function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	set_moonglasspickaxe_bank(inst, "glasspickaxe")
	GLOBAL.basic_clear_fn(inst, "glasspickaxe")
end

local function onpercentusedchange(inst, data)
	if data.percent <= 0 and not inst:HasTag("usesdepleted") then
		local owner = inst.components.inventoryitem.owner
		if owner then
			owner.components.talker:Say(GLOBAL.STRINGS.ANNOUNCE_GLASSIC_BROKE, nil, true)
		end
	end
end

GLOBAL.glassic_orangestaff_init_fn = function(inst)
	local build_name = inst:GetSkinBuild()
	GLOBAL.orangestaff_init_fn(inst, build_name)

	inst:ListenForEvent("percentusedchange", onpercentusedchange)
end

local _orangestaff_clear_fn = GLOBAL.orangestaff_clear_fn
GLOBAL.orangestaff_clear_fn = function(inst)
	_orangestaff_clear_fn(inst)

	inst:RemoveEventCallback("percentusedchange", onpercentusedchange)
end

local function show_head(owner)
	owner.AnimState:Show("HEAD")
	if owner:HasTag("player") then
		owner.AnimState:Show("HAIR")
		owner.AnimState:ShowSymbol("face")
		owner.AnimState:ShowSymbol("swap_face")
		owner.AnimState:ShowSymbol("beard")
		owner.AnimState:ShowSymbol("cheeks")
	end
end

-- [[ Dreadstone Hat ]] --
local function dreadstonehat_onequip(inst, data)
	local owner = data and data.owner
	if owner == nil then
		return
	end
	local skin_build = inst:GetSkinBuild()
	if skin_build:find("_trans") then
		show_head(owner)
	end
end

-- local _dreadstonehat_init_fn = dreadstonehat_init_fn
function GLOBAL.ns_dreadstonehat_init_fn(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	GA.Skins.BasicInitFn(inst)

	inst:ListenForEvent("equipped", dreadstonehat_onequip)
end

local function set_dreadstonehat_bank(inst, bank)
	inst.components.floater:SetSwapData({ bank = bank, anim = "anim" })
	inst.AnimState:SetBankAndPlayAnimation(bank, "anim")
end

function GLOBAL.dreadstonehat_scrap_init_fn(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	set_dreadstonehat_bank(inst, "scraphat")
	GA.Skins.BasicInitFn(inst)
end

local _dreadstonehat_clear_fn = GLOBAL.dreadstonehat_clear_fn
function GLOBAL.dreadstonehat_clear_fn(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	set_dreadstonehat_bank(inst, "dreadstonehat")
	_dreadstonehat_clear_fn(inst)

	inst:RemoveEventCallback("equipped", dreadstonehat_onequip)
end

-- [[ Lunarplant Item Skins ]] --
-- Brightshade Helm
local function lunarplanthat_onequip(inst, data)
	local owner = data and data.owner
	if owner == nil then
		return
	end
	local skin_build = inst:GetSkinBuild()
	if skin_build:find("_trans") then
		show_head(owner)
	end
end

local _lunarplanthat_init_fn = GLOBAL.lunarplanthat_init_fn
function GLOBAL.lunarplanthat_init_fn(inst, build, ...)
	_lunarplanthat_init_fn(inst, build, ...)
	inst:ListenForEvent("equipped", lunarplanthat_onequip)
end

local _lunarplanthat_clear_fn = GLOBAL.lunarplanthat_clear_fn
function GLOBAL.lunarplanthat_clear_fn(inst)
	_lunarplanthat_clear_fn(inst)
	inst:RemoveEventCallback("equipped", lunarplanthat_onequip)
end

GLOBAL.lunarshadow_init_fn = function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	inst:SetSkinBuild(inst:GetSkinBuild())
end

GLOBAL.lunarshadow_clear_fn = function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	inst:SetSkinBuild()
end

-- Dragonfly Chest Gingerbread --
local function gingerbread_upgrade_visuals(inst)
	inst.AnimState:SetBank("chest_upgraded")
	inst.AnimState:SetBuild("chest_upgraded")
	inst.AnimState:SetSkin("dragonflychest_upgraded_gingerbread", "dragonfly_chest_upgraded")
end

local _dragonflychest_clear_fn = GLOBAL.dragonflychest_clear_fn
GLOBAL.dragonflychest_clear_fn = function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	inst:RemoveEventCallback("dragonflychest_upgraded", gingerbread_upgrade_visuals)
	inst.AnimState:SetBank(inst._chestupgrade_stacksize and "dragonfly_chest_upgraded" or "dragonfly_chest")
	inst.AnimState:SetScale(1, 1, 1)
	return _dragonflychest_clear_fn(inst)
end

GLOBAL.dragonflychest_gingerbread_init_fn = function(inst)
	if inst.components.placer == nil and not GLOBAL.TheWorld.ismastersim then
		return
	end
	GLOBAL.dragonflychest_init_fn(inst, "dragonflychest_gingerbread")
	inst:ListenForEvent("dragonflychest_upgraded", gingerbread_upgrade_visuals)
	inst.AnimState:SetBank(inst._chestupgrade_stacksize and "chest_upgraded" or "chest")
	inst.AnimState:SetScale(1.2, 1.2, 1.2)
end

------------------------------------------------------------------------------

local Register = GA.Skins.Register

Register("civi", { { name = "civi_none" } })
Register("armorskeleton", { { name = "armorskeleton_none", characters = { "civi" } } })
Register("skeletonhat", { { name = "skeletonhat_glass", characters = { "civi" } } })
Register("nightsword", { { name = "nightsword_lotus", characters = { "civi" } } })

Register("miotan", { { name = "miotan_none" }, { name = "miotan_classic" } })
Register("lantern", { { name = "lantern_mio", characters = { "miotan" } } })

Register("dummy", { { name = "dummy_none" } })
Register("raincoat", { { name = "raincoat_peggy", characters = { "dummy" } } })
Register("eyebrellahat", { { name = "eyebrellahat_peggy", characters = { "dummy" } } })

Register("dragonflychest", { { name = "dragonflychest_gingerbread" } })
Register("hivehat", { { name = "hivehat_pigcrown" }, { name = "hivehat_pigcrown_willow" } })
Register("alterguardianhat", {
	{ name = "alterguardianhat_finger" },
	{
		name = "alterguardianhat_celestial",
		owned = function()
			local world = GLOBAL.TheWorld
			return world ~= nil and world.IsCelestialScionDefeated ~= nil and world:IsCelestialScionDefeated()
		end,
	},
})
Register("wx78", { { name = "wx78_potato" } })
Register("krampus_sack", { { name = "krampus_sack_invisible" } })
Register("dreadstonehat", { { name = "dreadstonehat_scrap" }, { name = "dreadstonehat_trans" } })

Register("cane", { { name = "cane_glass" }, { name = "cane_mossling" } })
Register("goldenaxe", { { name = "goldenaxe_victorian" } })
Register("moonglassaxe", { { name = "moonglassaxe_northern" }, { name = "moonglassaxe_victorian" } })
Register("moonglasspickaxe", { { name = "moonglasspickaxe_northern" } })
Register("moonglasshammer", { { name = "moonglasshammer_forge" } })
Register("orangestaff", { { name = "orangestaff_glass" }, { name = "orangestaff_mossling" } })

Register("lunarplanthat", { { name = "lunarplanthat_trans" } })
Register("lunarshadow", { { name = "lunarshadow_yoru" } })
