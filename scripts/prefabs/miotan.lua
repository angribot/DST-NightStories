local MakePlayerCharacter = require("prefabs/player_common")
local MioRefuel = require("nightstories/miorefuel")

local assets = {
	Asset("SCRIPT", "scripts/prefabs/player_common.lua"),
	Asset("SOUND", "sound/miotan.fsb"),

	Asset("ANIM", "anim/miotan.zip"),
	Asset("ANIM", "anim/ghost_miotan_build.zip"),
}

local prefabs = {
	"horrorfuel",
	"nightmarefuel",
	"shadowheart",
	"pandorachest_reset",
	"shadow_puff_large_front",
	"shadow_puff_large_back",
	"statue_transition",
}

local start_inv = {}

for k, v in pairs(TUNING.GAMEMODE_STARTING_ITEMS) do
	start_inv[string.lower(k)] = v.MIOTAN
end
prefabs = FlattenTree({ prefabs, start_inv }, true)

local SHADOWCREATURE_MUST_TAGS = { "shadowcreature", "_combat", "locomotor" }
local SHADOWCREATURE_CANT_TAGS = { "INLIMBO", "notaunt" }
local function on_read_fn(inst, book)
	if inst.components.sanity:IsInsane() then
		local x, y, z = inst.Transform:GetWorldPosition()
		local ents = TheSim:FindEntities(x, y, z, 16, SHADOWCREATURE_MUST_TAGS, SHADOWCREATURE_CANT_TAGS)

		if #ents < TUNING.BOOK_MAX_SHADOWCREATURES then
			TheWorld.components.shadowcreaturespawner:SpawnShadowCreature(inst)
		end
	end
end

local function on_king_cane_discharged(inst, staff)
	-- Too Strong Fixed main/modules/blink_map.lua:BlinkKingCaneOnMap (f7e8269): scales the cooldown after discharge.
	-- Vanilla scheduler.lua:Scheduler:OnTick (765779): tasks due on the same tick run in pairs order, so a second task could precede passive drain.
	if inst._maintenance_task:NextTime() ~= GetTimeForTick(GetTick() + 1) then
		staff:DoTaskInTime(0, MioRefuel.TryRechargeKingCane, inst)
	end
end

local function on_boost(inst)
	if not inst:HasTag("mio_boosted_task") then
		inst:AddTag("mio_boosted_task")
		local moisture = inst.components.moisture
		moisture.baseDryingRate = moisture.baseDryingRate + TUNING.MIOTAN_BOOST_DRYING_RATE
	end
	local heart = inst:HasNightmareHeart()
	local speed = heart and TUNING.MIOTAN_HEART_RUN_SPEED or TUNING.MIOTAN_RUN_SPEED
	inst.components.playerspeedmult:SetSpeedMult("miotan_boost", speed / TUNING.WILSON_RUN_SPEED)
	local temperature = inst.components.temperature
	temperature.mintemp = TUNING.MIOTAN_BOOST_MINTEMP
	temperature.maxtemp = heart and TUNING.MIOTAN_HEART_MAXTEMP or TUNING.MAX_ENTITY_TEMP
	local current = temperature:GetCurrent()
	if current < temperature.mintemp or current > temperature.maxtemp then
		temperature:SetTemperature(current)
	end
	if inst.components.eater then
		inst.components.eater:SetAbsorptionModifiers(TUNING.MIOTAN_BOOST_ABSORPTION, TUNING.MIOTAN_BOOST_ABSORPTION, TUNING.MIOTAN_BOOST_ABSORPTION)
	end
end

local function end_boost(inst)
	inst:RemoveTag("mio_boosted_task")
	local moisture = inst.components.moisture
	moisture.baseDryingRate = moisture.baseDryingRate - TUNING.MIOTAN_BOOST_DRYING_RATE
	inst.components.playerspeedmult:RemoveSpeedMult("miotan_boost")
	inst.components.temperature.mintemp = TUNING.MIN_ENTITY_TEMP
	inst.components.temperature.maxtemp = TUNING.MAX_ENTITY_TEMP
	if inst.components.eater then
		inst.components.eater:SetAbsorptionModifiers(1, 1, 1)
	end
end

local function set_sanity_dapperness(inst)
	local daydrain = TheWorld.state.isday and not TheWorld:HasTag("cave")
	local sanity = inst.components.sanity
	if sanity.mode == 1 and not daydrain then -- LUNACY BUT NOT IN DAYTIME
		sanity.dapperness = 0
	else
		sanity.dapperness = TUNING.MIOTAN_SANITY_DAPPERNESS
	end
end

local function get_equippable_dapperness(owner, equippable)
	local dapperness = equippable:GetDapperness(owner, owner.components.sanity.no_moisture_penalty)
	if dapperness < 0 and owner:HasTag("mio_boosted_task") then
		return 0
	end
	return dapperness
end

local function get_nightmare(inst)
	return inst.player_classified and inst.player_classified.nightmare:value() or 0
end

local function has_nightmare_heart(inst)
	return inst.player_classified ~= nil and inst.player_classified.nightmareheart:value()
end

local function is_under_queen_torch(inst)
	return inst.player_classified ~= nil and inst.player_classified.underqueentorch:value()
end

local function get_nightmare_capacity(inst)
	return inst:HasNightmareHeart() and TUNING.MIOTAN_HEART_CAPACITY or TUNING.MIOTAN_NIGHTMARE_CAPACITY
end

local function push_nightmare_dirty(inst)
	local data = inst._nightmaredirty
	inst._nightmaredirty = nil
	inst:PushEvent("nightmaredirty", data)
end

local function update_nightmare_hud(inst, pulse, snapshot)
	if pulse then
		inst.player_classified:PulseNightmare(pulse)
	end
	if not TheNet:IsDedicated() then
		if snapshot then
			inst:PushEvent("nightmaredirty")
			return
		end
		if not inst._nightmaredirty then
			inst._nightmaredirty = {}
			inst:DoStaticTaskInTime(0, push_nightmare_dirty)
		end
		inst._nightmaredirty.pulse = pulse or inst._nightmaredirty.pulse
	end
end

local function set_nightmare(inst, value, covered, heart, feedback)
	local old = inst:GetNightmare()
	local tier_changed = heart ~= nil and heart ~= inst:HasNightmareHeart()
	local classified = inst.player_classified
	if tier_changed then
		classified.nightmareheart:set(heart)
	end
	value = math.clamp(value, 0, inst:GetNightmareCapacity())
	local boosted = value > 0 or covered
	if old == value and inst:IsUnderQueenTorch() == covered and not tier_changed then
		return boosted
	end
	classified.nightmare:set(value)
	classified.underqueentorch:set(covered)
	local was_boosted = inst:HasTag("mio_boosted_task")
	if boosted and (not was_boosted or tier_changed) then
		on_boost(inst)
	elseif not boosted and was_boosted then
		end_boost(inst)
	end
	local pulse = feedback == "pulse" and value ~= old and (value > old and 1 or 2) or nil
	update_nightmare_hud(inst, pulse, feedback == "snapshot")
	return boosted
end

local function update_nightmare(inst, value, heart, feedback)
	if IsEntityDeadOrGhost(inst) then
		return set_nightmare(inst, 0, false, heart, feedback)
	end
	return set_nightmare(inst, value, FindClosestQueenTorch(inst) ~= nil, heart, feedback)
end

local function acquire_nightmare_heart(inst)
	if IsEntityDeadOrGhost(inst) then
		return false
	end
	update_nightmare(inst, TUNING.MIOTAN_HEART_CAPACITY, true, "pulse")
	return true
end

local function change_nightmare(inst, delta)
	update_nightmare(inst, inst:GetNightmare() + delta, nil, "pulse")
end

local function refresh_coverage(inst)
	return update_nightmare(inst, inst:GetNightmare())
end

local function reset_coverage(inst)
	update_nightmare(inst, inst:GetNightmare(), nil, "snapshot")
end

local function drain_nightmare(inst, amount)
	if IsEntityDeadOrGhost(inst) then
		return set_nightmare(inst, 0, false)
	end
	local covered = FindClosestQueenTorch(inst) ~= nil
	return set_nightmare(inst, inst:GetNightmare() - (covered and 0 or amount), covered)
end

local function on_long_update(inst, dt)
	drain_nightmare(inst, math.floor(dt))
end

local function on_update(inst)
	local wet = inst.components.moisture:GetMoisture() >= TUNING.MOISTURE_WET_THRESHOLD
	if drain_nightmare(inst, wet and TUNING.MIOTAN_WET_NIGHTMARE_DRAIN or 1) then
		MioRefuel.AutoRefuel(inst)
	end
end

local function on_save(inst, data)
	data.nightmareheart = inst:HasNightmareHeart() or nil
	data.nightmare = inst:GetNightmare()
end

local function on_load(inst, data)
	update_nightmare(inst, data and data.nightmare or 0, data ~= nil and data.nightmareheart == true, "snapshot")
	set_sanity_dapperness(inst)
end

local function on_death(inst, data)
	-- Vanilla components/health.lua:Health:OnLoad (765779): restoring zero health can trigger death from SetVal
	if data and data.cause == "file_load" then
		return
	end
	set_nightmare(inst, 0, false)
	SpawnPrefab(inst:HasNightmareHeart() and "horrorfuel" or "nightmarefuel").Transform:SetPosition(inst.Transform:GetWorldPosition())
end

local function on_reroll(inst)
	local heart = inst:HasNightmareHeart()
	local swapper = inst.components.seamlessplayerswapper
	-- Vanilla components/seamlessplayerswapper.lua:SeamlessPlayerSwapper:_StartSwap (768736): records the main character only before swapping to Wonkey
	local cursed = swapper.main_data.prefab == inst.prefab
	swapper.swap_data.miotan = cursed and heart and { nightmareheart = true } or nil
	if heart then
		set_nightmare(inst, 0, false, false)
		if not cursed then
			inst.components.inventory:DropItem(SpawnPrefab("shadowheart"), true, true)
		end
	end
end

local function on_seamless_swapped(inst)
	local swap_data = inst.components.seamlessplayerswapper.swap_data
	if swap_data.miotan then
		swap_data.miotan = nil
		update_nightmare(inst, 0, true, "snapshot")
	end
end

local function on_haunt(inst, doer)
	return doer.prefab == "dummy" and inst.components.sanity and inst.components.sanity.current >= 5
end

local common_postinit = function(inst)
	inst:AddTag("reader")
	inst:AddTag("nightstorychar")
	inst:AddTag("nightmare_twins")
	inst:AddTag("player_shadow_aligned")
	inst:AddTag("nightfueleater")
	-- Minimap icon
	inst.MiniMapEntity:SetIcon("miotan.tex")

	inst.IsUnderQueenTorch = is_under_queen_torch
	inst.GetNightmare = get_nightmare
	inst.GetNightmareCapacity = get_nightmare_capacity
	inst.HasNightmareHeart = has_nightmare_heart
	inst.CanShadowpoof = MioRefuel.CanShadowpoof
	inst.GetExtraBlinkUses = MioRefuel.GetExtraBlinkUses
end

-- This initializes for the host only
local master_postinit = function(inst)
	inst.starting_inventory = start_inv[TheNet:GetServerGameMode()] or start_inv.default

	inst.talker_path_override = "nightstories/characters/"

	inst.IsNightmareBoosted = refresh_coverage
	inst.AcquireNightmareHeart = acquire_nightmare_heart
	inst.ChangeNightmare = change_nightmare
	inst.OnKingCaneDischarged = on_king_cane_discharged

	inst:AddComponent("reader")
	inst.components.reader:SetOnReadFn(on_read_fn)

	inst:AddComponent("hauntable")
	inst.components.hauntable:SetOnHauntFn(on_haunt)
	inst.components.hauntable:SetHauntValue(TUNING.HAUNT_INSTANT_REZ)

	inst.components.health:SetMaxHealth(TUNING.MIOTAN_STATUS)
	inst.components.hunger:SetMax(TUNING.MIOTAN_STATUS)
	inst.components.sanity:SetMax(TUNING.MIOTAN_STATUS)

	inst.components.sanity.dapperness = TUNING.MIOTAN_SANITY_DAPPERNESS
	inst.components.sanity.night_drain_mult = TUNING.MIOTAN_SANITY_NIGHT_MULT
	inst.components.sanity.neg_aura_modifiers:SetModifier(inst, TUNING.MIOTAN_SANITY_MULT, "miotan")
	inst.components.sanity.get_equippable_dappernessfn = get_equippable_dapperness

	inst:ListenForEvent("sanitydelta", set_sanity_dapperness)
	inst:ListenForEvent("isinsanitymodedirty", set_sanity_dapperness)

	local eater = inst.components.eater
	if eater then
		eater:SetDiet(eater.caneat, { FOODTYPE.NIGHTMAREFUEL, unpack(eater.preferseating) })
		eater.stale_hunger = TUNING.MIOTAN_STALE_HUNGER_RATE
		eater.stale_health = TUNING.MIOTAN_STALE_HEALTH_RATE
		eater.spoiled_hunger = TUNING.MIOTAN_SPOILED_HUNGER_RATE
		eater.spoiled_health = TUNING.MIOTAN_SPOILED_HEALTH_RATE
	end

	inst._maintenance_task = inst:DoPeriodicTask(1, on_update)
	inst:DoPeriodicTask(0.2, refresh_coverage)
	inst:DoTaskInTime(0, reset_coverage)
	inst:ListenForEvent("equip", refresh_coverage)
	inst:ListenForEvent("unequip", refresh_coverage)
	inst:ListenForEvent("death", on_death)
	inst:ListenForEvent("ms_becameghost", refresh_coverage)
	inst:ListenForEvent("ms_respawnedfromghost", reset_coverage)
	inst:ListenForEvent("ms_playerreroll", on_reroll)
	inst:ListenForEvent("ms_playerseamlessswaped", on_seamless_swapped)
	inst.OnLongUpdate = on_long_update
	inst.OnSave = on_save
	inst.OnLoad = on_load
	inst.skeleton_prefab = nil
	inst.PayShadowpoof = MioRefuel.PayShadowpoof
end

return MakePlayerCharacter("miotan", prefabs, assets, common_postinit, master_postinit)
