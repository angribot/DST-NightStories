local MakePlayerCharacter = require("prefabs/player_common")
local BUILDER_TAG = "ns_builder_civi"

local assets = {
	Asset("SCRIPT", "scripts/prefabs/player_common.lua"),
	Asset("SOUND", "sound/civi.fsb"),

	Asset("ANIM", "anim/civi.zip"),
	Asset("ANIM", "anim/ghost_civi_build.zip"),
}

local prefabs = {}
local start_inv = {}
for k, v in pairs(TUNING.GAMEMODE_STARTING_ITEMS) do
	start_inv[string.lower(k)] = v.CIVI
end
prefabs = FlattenTree({ prefabs, start_inv }, true)

local Crystals = require("nightstories/crystals")
local Buffs = require("nightstories/crystalbuffs")

local function active(inst, enabled)
	if inst.crystalalignment >= TUNING.CIVI_ACTIVE_THRESHOLD then
		inst.components.sanity:EnableLunacy(enabled, "civi_crystals")
	elseif inst.crystalalignment <= -TUNING.CIVI_ACTIVE_THRESHOLD then
		inst.components.sanity:SetInducedInsanity("civi_crystals", enabled)
	else
		return
	end
	inst.crystalactive:set(enabled)
end

local function dominance(inst)
	if inst:HasTag("inherentshadowdominance") and not inst._shadowdsubmissive_task then
		inst:AddTag("shadowdominance")
	end
end

local function align(inst, stats)
	local old = inst.crystalalignment
	local value = stats.alignment
	if old == value then
		return
	end
	if inst.crystalactive:value() then
		active(inst, false)
	end
	local c = inst.components
	if old ~= 0 then
		local same = old > 0 and "lunar_aligned" or "shadow_aligned"
		inst:RemoveTag("player_" .. same)
		c.damagetyperesist:RemoveResist(same, inst, "crystals")
		c.damagetypebonus:RemoveBonus(old > 0 and "shadow_aligned" or "lunar_aligned", inst, "crystals")
	end
	inst.crystalalignment = value
	if value ~= 0 then
		local same = value > 0 and "lunar_aligned" or "shadow_aligned"
		inst:AddTag("player_" .. same)
		c.damagetyperesist:AddResist(same, inst, 1 - stats.bonus, "crystals")
		c.damagetypebonus:AddBonus(value > 0 and "shadow_aligned" or "lunar_aligned", inst, 1 + stats.bonus, "crystals")
	end
	if value <= -TUNING.CIVI_PROTECTION_THRESHOLD then
		inst:AddTag("inherentshadowdominance")
		dominance(inst)
	elseif old <= -TUNING.CIVI_PROTECTION_THRESHOLD then
		inst:RemoveTag("inherentshadowdominance")
		if not c.inventory:EquipHasTag("shadowdominance") then
			inst:RemoveTag("shadowdominance")
		end
	end
end

local function refresh(inst, paused)
	local s = Crystals.Stats(inst, paused)
	local c = inst.components
	local hp, hunger, sanity = c.health:GetPercent(), c.hunger:GetPercent(), c.sanity:GetRealPercent()
	if c.health.maxhealth ~= s.max or c.sanity.max ~= s.max or c.hunger.max ~= s.max then
		c.health.maxhealth, c.hunger.max, c.sanity.max = s.max, s.max, s.max
		c.health:SetPercent(hp)
		c.hunger:SetPercent(hunger)
		c.sanity:SetCurrent(sanity * s.max)
	end
	local absorption = s.max / TUNING.CIVI_BASE_STATUS
	c.eater:SetAbsorptionModifiers(absorption, absorption, absorption)
	c.hunger:SetRate(s.hunger * TUNING.WILSON_HUNGER_RATE)
	for _, food in ipairs(TUNING.CIVI_FAVOURITES) do
		c.foodaffinity:RemovePrefabAffinity(food[1])
	end
	if not paused then
		c.foodaffinity:AddPrefabAffinity(unpack(s.favourite))
	end
	c.locomotor.runspeed = s.speed
	c.combat.damagemultiplier = s.attack
	c.sanity.night_drain_mult = paused and 1 or s.drain
	c.sanity.neg_aura_modifiers:SetModifier(inst, paused and 1 or s.drain, "civi")
	inst.buff_duration_mult = s.duration
	for _, v in pairs(c.debuffable.debuffs) do
		Buffs.Scale(v.inst, s.duration)
	end
	align(inst, s)
end

local function unlock(inst, moon, shadow)
	inst.moonunlocked = inst.moonunlocked or moon == true
	inst.shadowunlocked = inst.shadowunlocked or shadow == true
	local count = (inst.moonunlocked and 1 or 0) + (inst.shadowunlocked and 1 or 0)
	for i, slot in ipairs(inst.crystals) do
		if slot:value() == 0 and (i <= 2 + count or (i == 5 and count > 0)) then
			slot:set(1)
		end
	end
end

local function change(inst, i, id)
	local slot = inst.crystals[i]
	if not Crystals.Accepts(inst, i, id) or slot:value() == id then
		return
	end
	local inv = inst.components.inventory
	local old = inst.crystalitems[i]
	local record
	if id ~= 1 then
		local prefab = Crystals.items[id]
		local item = inv:FindItem(function(v)
			return v.prefab == prefab and v.components.inventoryitem:GetGrandOwner() == inst
		end)
		if not item then
			return
		end
		local single = inv:RemoveItem(item)
		if not single then
			return
		end
		record = single:GetSaveRecord()
		single:Remove()
	end
	inst.crystalitems[i] = record
	slot:set(id)
	refresh(inst, false)
	if old then
		inv:GiveItem(SpawnSaveRecord(old), nil, inst:GetPosition())
	end
end

local function common_postinit(inst)
	inst:AddTag("nightstorychar")
	inst:AddTag(BUILDER_TAG)
	inst.MiniMapEntity:SetIcon("civi.tex")
	inst.crystals = {}
	for i = 1, 5 do
		inst.crystals[i] = net_tinybyte(inst.GUID, "civi.slot" .. i, "crystalsdirty")
	end
	inst.crystalactive = net_bool(inst.GUID, "civi.active", "crystalsdirty")
	inst.adjustingcrystals = net_bool(inst.GUID, "civi.adjusting", "crystalsdirty")
end

local function master_postinit(inst)
	inst.starting_inventory = start_inv[TheNet:GetServerGameMode()] or start_inv.default
	inst.talker_path_override = "nightstories/characters/"
	inst.components.builder.magic_bonus = 1
	inst.crystalalignment = 0
	inst.crystalitems = {}
	inst.UnlockCrystals = unlock
	inst.ChangeCrystal = change
	inst.SetCrystalActive = active
	Buffs.Install(inst)
	unlock(inst, false, false)
	refresh(inst, false)
	inst.OnSave = function(inst, data)
		data.crystalitems = inst.crystalitems
		data.crystalactive = inst.crystalactive:value() and inst.crystalalignment or nil
		data.moonunlocked = inst.moonunlocked
		data.shadowunlocked = inst.shadowunlocked
	end
	inst.OnLoad = function(inst, data)
		if data and data.crystalactive == inst.crystalalignment then
			active(inst, true)
		end
	end
	inst.OnPreLoad = function(inst, data)
		if not data then
			return
		end
		unlock(inst, data.moonunlocked, data.shadowunlocked)
		for i, record in pairs(data.crystalitems or {}) do
			for id, name in pairs(Crystals.items) do
				if record.prefab == name then
					inst.crystalitems[i] = record
					inst.crystals[i]:set(id)
				end
			end
		end
		refresh(inst, data.is_ghost)
	end
	inst:ListenForEvent("ms_becameghost", function()
		refresh(inst, true)
	end)
	inst:ListenForEvent("ms_respawnedfromghost", function()
		refresh(inst, false)
	end)
	inst:ListenForEvent("unequip", function()
		if inst.crystalalignment <= -TUNING.CIVI_PROTECTION_THRESHOLD then
			inst:DoTaskInTime(0, dominance)
		end
	end)
	inst:ListenForEvent("ms_playerreroll", function()
		for i, record in pairs(inst.crystalitems) do
			local item = SpawnSaveRecord(record)
			item.Transform:SetPosition(inst.Transform:GetWorldPosition())
			item.components.inventoryitem:OnDropped(true)
			inst.crystals[i]:set(1)
		end
		inst.crystalitems = {}
		refresh(inst, false)
	end)
end

return MakePlayerCharacter("civi", prefabs, assets, common_postinit, master_postinit)
