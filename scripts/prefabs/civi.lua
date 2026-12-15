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
		inst.components.sanity:SetInducedLunacy("civi_crystals", enabled)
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
	c.playerspeedmult:SetSpeedMult("civi_crystals", s.speed / TUNING.WILSON_RUN_SPEED)
	c.combat.externaldamagemultipliers:SetModifier(inst, s.attack, "civi")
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

local function giveitem(inst, item)
	-- Vanilla components/inventory.lua:Inventory:GiveItem (765779): ignorefull returns false instead of dropping the item when no slot remains.
	local inv = inst.components.inventory
	local ignorefull = inv.ignorefull
	inv.ignorefull = true
	local given = inv:GiveItem(item, nil, inst:GetPosition())
	inv.ignorefull = ignorefull
	return given
end

local function finditem(inst, id, needslot)
	local inv = inst.components.inventory
	if needslot and inv:GetActiveItem() then
		return
	end
	local prefab = Crystals.items[id]
	return inv:FindItem(function(v)
		local ii = v.components.inventoryitem
		if v.prefab ~= prefab or ii.islockedinslot or ii:GetGrandOwner() ~= inst then
			return false
		end
		return not needslot or not v.components.stackable:IsStack()
	end)
end

local function exchange(inst, i, id, item, cursor)
	local inv = inst.components.inventory
	local old = inst.crystalitems[i]
	local restored = old and SpawnSaveRecord(old)
	if old and not restored then
		return
	end
	local splitcursor = cursor and item and item.components.stackable:IsStack()
	local tocursor = cursor and not splitcursor
	local needslot = restored and not tocursor and inv:CanAcceptCount(restored, 1) < 1
	if not cursor and not item and id ~= 1 then
		item = finditem(inst, id, needslot)
		if not item then
			if restored then
				restored:Remove()
			end
			return
		end
	elseif needslot or (restored and splitcursor and restored.components.stackable:CanStackWith(item)) then
		restored:Remove()
		return
	end
	local toinventory = restored and not tocursor
	local removefirst = needslot or (item and item.components.stackable:IsStack())
	if toinventory and not removefirst and not giveitem(inst, restored) then
		restored:Remove()
		return
	end
	local single = item and inv:RemoveItem(item)
	if toinventory and removefirst and not giveitem(inst, restored) then
		restored:Remove()
		if single ~= item then
			item.components.stackable:Put(single)
		elseif not giveitem(inst, single) then
			inv:GiveActiveItem(single)
		end
		return
	end
	inst.crystalitems[i] = single and single:GetSaveRecord() or nil
	if single then
		single:Remove()
	end
	local revision = inst.crystalrevisions[i]
	revision:set((revision:value() + 1) % 256)
	inst.crystals[i]:set(id)
	refresh(inst, false)
	if restored and tocursor then
		inv:GiveActiveItem(restored)
	end
end

local function deposit(inst, slot, id, source, item)
	local inv = inst.components.inventory
	local container = source == inst and inv or inv:GetOverflowContainer()
	if not container or container.inst ~= source or not container:IsOpenedBy(inst) then
		return
	end
	if not item or type(slot) ~= "number" or container:GetItemInSlot(slot) ~= item or not Crystals.items[id] or item.prefab ~= Crystals.items[id] then
		return
	end
	local ii = item.components.inventoryitem
	local i = Crystals.EmptySlot(inst, id)
	if i and ii.owner == source and not ii.islockedinslot then
		exchange(inst, i, id, item, false)
	end
end

local function withdraw(inst, i, id, revision)
	if not Crystals.items[id] or not inst.crystals[i] or inst.crystals[i]:value() ~= id or inst.crystalrevisions[i]:value() ~= revision then
		return
	end
	-- Vanilla components/inventory.lua:Inventory:GetSpecializedContainers (765779): ignorespoverflow skips specialized containers.
	-- Vanilla components/container.lua:Container:GiveItem (765779): a backpack also checks its own specialized containers first.
	local inv = inst.components.inventory
	local pack = inv:GetOverflowContainer()
	local ignoreinv, ignorepack = inv.ignorespoverflow, pack and pack.ignorespoverflow
	inv.ignorespoverflow = true
	if pack then
		pack.ignorespoverflow = true
	end
	exchange(inst, i, 1, nil, false)
	inv.ignorespoverflow = ignoreinv
	if pack then
		pack.ignorespoverflow = ignorepack
	end
end

local function click(inst, i, id)
	if not Crystals.Accepts(inst, i, id) then
		return
	end
	local item = inst.components.inventory:GetActiveItem()
	if item then
		local ii = item.components.inventoryitem
		if item.prefab ~= Crystals.items[id] or ii.owner ~= inst or ii.islockedinslot then
			return
		end
	elseif id ~= 1 or inst.crystals[i]:value() == 1 then
		return
	end
	exchange(inst, i, id, item, true)
end

local function change(inst, i, id)
	local slot = inst.crystals[i]
	if not Crystals.Accepts(inst, i, id) or slot:value() == id then
		return
	end
	exchange(inst, i, id, nil, false)
end

local function common_postinit(inst)
	inst:AddTag("nightstorychar")
	inst:AddTag(BUILDER_TAG)
	inst.MiniMapEntity:SetIcon("civi.tex")
	inst.crystals = {}
	inst.crystalrevisions = {}
	for i = 1, 5 do
		inst.crystals[i] = net_tinybyte(inst.GUID, "civi.slot" .. i, "crystalsdirty")
		inst.crystalrevisions[i] = net_byte(inst.GUID, "civi.revision" .. i)
	end
	inst.crystalactive = net_bool(inst.GUID, "civi.active", "crystalsdirty")
	inst.adjustingcrystals = net_bool(inst.GUID, "civi.adjusting", "crystalsdirty")
	inst.crystalsession = net_ushortint(inst.GUID, "civi.crystalsession")
end

local function master_postinit(inst)
	inst.starting_inventory = start_inv[TheNet:GetServerGameMode()] or start_inv.default
	inst.talker_path_override = "nightstories/characters/"
	inst.components.builder.magic_bonus = 1
	inst.crystalalignment = 0
	inst.crystalitems = {}
	inst.UnlockCrystals = unlock
	inst.ChangeCrystal = change
	inst.ClickCrystal = click
	inst.DepositCrystal = deposit
	inst.WithdrawCrystal = withdraw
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
		-- Vanilla prefabs/player_common_extensions.lua:OnMakePlayerGhost (765779): sets revival health before ms_becameghost even on load.
		refresh(inst, false)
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
