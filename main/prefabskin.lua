local unpack = GLOBAL.unpack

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
	local ret = { _lantern_init_fn(inst, ...) }
	if inst.components.inventoryitem then
		inst.components.inventoryitem:ChangeImageName(inst:GetSkinName())
	end
	return unpack(ret)
end

local _lantern_clear_fn = GLOBAL.lantern_clear_fn
GLOBAL.lantern_clear_fn = function(inst, ...)
	local ret = { _lantern_clear_fn(inst, ...) }
	if inst.components.inventoryitem then
		inst.components.inventoryitem:ChangeImageName()
	end
	return unpack(ret)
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
	GlassicAPI.BasicInitFn(inst)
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
	local ret = { _orangestaff_clear_fn(inst) }

	inst:RemoveEventCallback("percentusedchange", onpercentusedchange)

	return unpack(ret)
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

	local ret = { GlassicAPI.BasicInitFn(inst) }

	inst:ListenForEvent("equipped", dreadstonehat_onequip)
	return unpack(ret)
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
	GlassicAPI.BasicInitFn(inst)
end

local _dreadstonehat_clear_fn = GLOBAL.dreadstonehat_clear_fn
function GLOBAL.dreadstonehat_clear_fn(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	set_dreadstonehat_bank(inst, "dreadstonehat")
	local ret = { _dreadstonehat_clear_fn(inst) }

	inst:RemoveEventCallback("equipped", dreadstonehat_onequip)
	return unpack(ret)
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
	local ret = { _lunarplanthat_init_fn(inst, build, ...) }
	inst:ListenForEvent("equipped", lunarplanthat_onequip)
	return unpack(ret)
end

local _lunarplanthat_clear_fn = GLOBAL.lunarplanthat_clear_fn
function GLOBAL.lunarplanthat_clear_fn(inst)
	local ret = { _lunarplanthat_clear_fn(inst) }
	inst:RemoveEventCallback("equipped", lunarplanthat_onequip)
	return unpack(ret)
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
	local ret = { GLOBAL.dragonflychest_init_fn(inst, "dragonflychest_gingerbread") }
	inst:ListenForEvent("dragonflychest_upgraded", gingerbread_upgrade_visuals)
	inst.AnimState:SetBank(inst._chestupgrade_stacksize and "chest_upgraded" or "chest")
	inst.AnimState:SetScale(1.2, 1.2, 1.2)
	return unpack(ret)
end

------------------------------------------------------------------------------

GlassicAPI.SkinHandler.AddModSkins({
	-- Civi
	civi = {
		"civi_none",
	},
	armorskeleton = {
		{ name = "armorskeleton_none", exclusive_char = "civi" },
	},
	skeletonhat = {
		{ name = "skeletonhat_glass", exclusive_char = "civi" },
	},
	nightsword = {
		{ name = "nightsword_lotus", exclusive_char = "civi" },
	},
	-- Mio
	miotan = {
		"miotan_none",
		"miotan_classic",
	},
	lantern = {
		{ name = "lantern_mio", exclusive_char = "miotan" },
	},
	-- Dummy
	dummy = {
		"dummy_none",
	},
	raincoat = {
		{ name = "raincoat_peggy", exclusive_char = "dummy" },
	},
	eyebrellahat = {
		{ name = "eyebrellahat_peggy", exclusive_char = "dummy" },
	},
	-- Common
	dragonflychest = { "dragonflychest_gingerbread" },
	hivehat = { "hivehat_pigcrown", "hivehat_pigcrown_willow" },
	alterguardianhat = {
		"alterguardianhat_finger",
		{
			name = "alterguardianhat_celestial",
			test_fn = function()
				local world = GLOBAL.TheWorld
				return world ~= nil and world.IsCelestialScionDefeated ~= nil and world:IsCelestialScionDefeated()
			end,
		},
	},
	wx78 = {
		"wx78_potato",
	},
	krampus_sack = { "krampus_sack_invisible" },
	dreadstonehat = { "dreadstonehat_scrap", "dreadstonehat_trans" },
	-- Glassic items
	cane = { "cane_glass", "cane_mossling" },
	goldenaxe = { "goldenaxe_victorian" },
	moonglassaxe = { "moonglassaxe_northern", "moonglassaxe_victorian" },
	moonglasspickaxe = { "moonglasspickaxe_northern" },
	moonglasshammer = { "moonglasshammer_forge" },
	orangestaff = { "orangestaff_glass", "orangestaff_mossling" },
	-- Lunar items
	lunarplanthat = { "lunarplanthat_trans" },
	lunarshadow = { "lunarshadow_yoru" },
})
