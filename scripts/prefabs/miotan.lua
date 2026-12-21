local MakePlayerCharacter = require("prefabs/player_common")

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

local FUELMULT = {
	nightmarefuel = 1,
	horrorfuel = 2,
}

local function get_boat_container(inst)
	local boat = inst.components.sailor and inst.components.sailor:GetBoat() -- Island Adventures
	return boat and boat.components.container
end

local function get_stack_size(item)
	return item.components.stackable and item.components.stackable:StackSize() or 1
end

-- Island Adventures postinit/components/inventory.lua:Inventory:Has (1.0.81): counts the backpack twice
local function count_fuel(inst, item)
	local inventory = inst.components.inventory
	local count = 0
	for _, v in pairs(inventory.itemslots) do
		if v.prefab == item then
			count = count + get_stack_size(v)
		end
	end
	local active_item = inventory:GetActiveItem()
	if active_item and active_item.prefab == item then
		count = count + get_stack_size(active_item)
	end
	for _, container in pairs({ inventory:GetOverflowContainer(), get_boat_container(inst) }) do
		local _, found = container:Has(item, 1)
		count = count + found
	end
	return count
end

-- Island Adventures postinit/components/inventory.lua:Inventory:ConsumeByName (1.0.81): skips the boat's cargo until its container is open
local function consume_fuel(inst, item, amount)
	amount = amount or 1
	local boat_container = get_boat_container(inst)
	if boat_container then
		local _, found = boat_container:Has(item, 1)
		local from_boat = math.min(amount, found)
		boat_container:ConsumeByName(item, from_boat)
		amount = amount - from_boat
	end
	inst.components.inventory:ConsumeByName(item, amount)
end

local function can_shadowpoof(inst, staff)
	if not (staff and (staff.prefab == "orangestaff" or staff.prefab == "king_cane") and staff.replica.inventoryitem and staff.replica.inventoryitem:IsHeldBy(inst)) then
		return false
	end
	if TheWorld.ismastersim then
		return inst:IsNightmareBoosted()
	end
	return inst:HasTag("mio_boosted_task")
end

-- Island Adventures postinit/prefabs/inventory_classified.lua:Has (1.0.81): adds the boat's cargo to the replica count
local function count_blink_fuel(inst, item)
	if inst.components.inventory ~= nil then
		return count_fuel(inst, item)
	end
	local inventory = inst.replica.inventory
	if inventory == nil then
		return 0
	end
	local _, found = inventory:Has(item, 1)
	return found
end

-- Too Strong Fixed main/modules/blink_map.lua:GetExtraBlinkUses (776a4fd): reads this on clients and the server
local function get_extra_blink_uses(inst, staff)
	if not can_shadowpoof(inst, staff) or staff.prefab ~= "orangestaff" then
		return 0
	end
	-- Count only the fuels pay_shadowpoof spends, or map blinks could pass with uses it cannot pay.
	return count_blink_fuel(inst, "nightmarefuel") * FUELMULT.nightmarefuel + count_blink_fuel(inst, "horrorfuel") * FUELMULT.horrorfuel
end

local function pay_shadowpoof(inst, staff)
	if count_fuel(inst, "nightmarefuel") > 0 then
		consume_fuel(inst, "nightmarefuel", 1)
		return true
	end
	local spare = FUELMULT.horrorfuel - 1
	local finiteuses = staff.components.finiteuses
	if count_fuel(inst, "horrorfuel") > 0 and finiteuses:GetUses() + spare <= finiteuses.total then
		consume_fuel(inst, "horrorfuel", 1)
		finiteuses:Use(-spare)
		return true
	end
	return false
end

local function set_moisture(table)
	for _, v in pairs(table) do
		if (v.components.equippable and v.components.equippable:IsEquipped()) and (v.components.inventoryitem and v.components.inventoryitem:IsWet()) then
			v.components.inventoryitemmoisture:SetMoisture(0)
		end
	end
end

local function dry_equipment(inst)
	local inv = inst.components.inventory
	if not inv then
		return
	end

	local eslots = inv.equipslots
	if eslots then
		set_moisture(eslots)
	end

	local boat_container = get_boat_container(inst)
	if boat_container then
		if boat_container.boatequipslots then
			set_moisture(boat_container.boatequipslots)
		end
		set_moisture(boat_container.slots)
	end
end

local function check_fuel(inst, data)
	local num = data.cost or 1
	local override_fuel = data.override_fuel
	if override_fuel then
		if count_fuel(inst, override_fuel) >= num then
			return override_fuel, 1
		end
		return
	elseif count_fuel(inst, "nightmarefuel") >= num then
		return "nightmarefuel", FUELMULT["nightmarefuel"]
	elseif count_fuel(inst, "horrorfuel") >= num then
		return "horrorfuel", FUELMULT["horrorfuel"]
	end
end

local KING_CANE_SECONDS_PER_FUEL = 10

local function recharge_king_cane(inst, staff)
	if not staff or staff.prefab ~= "king_cane" or not staff.components.corruption or not staff.components.corruption:IsCorrupted() then
		return false
	end

	local rechargeable = staff.components.rechargeable
	local remaining = rechargeable and rechargeable:GetTimeToCharge() or 0
	if remaining <= 0 then
		return false
	end

	if inst:HasNightmareHeart() then
		local spent = math.min(inst:GetNightmare(), math.ceil(remaining))
		if spent == 0 then
			return false
		end
		inst:ChangeNightmare(-spent)
		rechargeable:SetPercent(spent >= remaining and 1 or rechargeable:GetPercent() + spent / rechargeable:GetRechargeTime())
		return true
	end

	local units_needed = math.ceil(remaining / KING_CANE_SECONDS_PER_FUEL)
	local nightmare_owned = count_fuel(inst, "nightmarefuel")
	local horror_spent = math.max(0, math.min(count_fuel(inst, "horrorfuel"), math.ceil((units_needed - nightmare_owned) / FUELMULT.horrorfuel)))
	local nightmare_spent = math.max(0, math.min(nightmare_owned, units_needed - horror_spent * FUELMULT.horrorfuel))
	if horror_spent + nightmare_spent <= 0 then
		return false
	end

	consume_fuel(inst, "horrorfuel", horror_spent)
	consume_fuel(inst, "nightmarefuel", nightmare_spent)
	rechargeable:SetPercent(rechargeable:GetPercent() + (nightmare_spent + horror_spent * FUELMULT.horrorfuel) * KING_CANE_SECONDS_PER_FUEL / rechargeable:GetRechargeTime())
	return true
end

local function play_refuel_fx(inst)
	SpawnPrefab("pandorachest_reset").entity:SetParent(inst.entity)
end

local function try_recharge_king_cane(staff, inst)
	local inventory = inst.components.inventory
	if
		inst:IsValid()
		and staff.components.inventoryitem.owner == inst
		and (inventory:GetEquippedItem(EQUIPSLOTS.HANDS) == staff or inventory:GetActiveItem() == staff)
		and inst:IsNightmareBoosted()
		and recharge_king_cane(inst, staff)
	then
		play_refuel_fx(inst)
	end
end

local function on_king_cane_discharged(inst, staff)
	-- Too Strong Fixed main/modules/blink_map.lua:BlinkKingCaneOnMap (cd79101): scales the cooldown after discharge.
	-- Vanilla scheduler.lua:Scheduler:OnTick (765779): tasks due on the same tick run in pairs order, so a second task could precede passive drain.
	if inst._maintenance_task:NextTime() ~= GetTimeForTick(GetTick() + 1) then
		staff:DoTaskInTime(0, try_recharge_king_cane, inst)
	end
end

local AUTO_REFUEL_TABLE = {
	FUELED = {
		player = {
			armorskeleton = { trigger = 1 },
			lantern = { trigger = 1 },
			lighter = { trigger = 1 },
			minerhat = { trigger = 1 },
			molehat = { trigger = 2, bonus = 2, cost = 2 },
			nightstick = { trigger = 1 },
			thurible = { trigger = 1 },
			yellowamulet = { trigger = 1 },
			purpleamulet = { trigger = 1 },
			blueamulet = { trigger = 1 },
			tophat = { trigger = 1 },
			nightpack = { trigger = 1 },
			darkamulet = { trigger = 1 },
			lightamulet = { trigger = 1 },
			bottlelantern = { trigger = 1 },
		},
		boat = {
			boat_lantern = { trigger = 1 },
			ironwind = { trigger = 2, cost = 2 },
		},
	},
	FINITEUSES = {
		player = {
			orangestaff = { trigger = 1 },
			orangeamulet = { trigger = 50, bonus = 50 },
			horrorchain = { trigger = 100, bonus = 100, override_fuel = "horrorfuel" },
			voidcloth_scythe = { trigger = 100, bonus = 100, override_fuel = "horrorfuel" },
			sword_lunarplant = { trigger = 100, bonus = 100, override_fuel = "purebrilliance" },
			staff_lunarplant = { trigger = 25, bonus = 25, override_fuel = "purebrilliance" },
		},
	},
}

local function auto_refuel(inst)
	local inventory = inst.components.inventory
	local staff = inventory and inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
	local is_fx_true = recharge_king_cane(inst, staff)
	local active_item = inventory and inventory:GetActiveItem()
	if active_item ~= staff then
		is_fx_true = recharge_king_cane(inst, active_item) or is_fx_true
	end

	local player_eslots = inst.components.inventory and inst.components.inventory.equipslots
	local boat_container = get_boat_container(inst)
	local boatequipslots = boat_container and boat_container.boatequipslots

	local fueled_table = AUTO_REFUEL_TABLE.FUELED
	local finiteuses_table = AUTO_REFUEL_TABLE.FINITEUSES

	for source, eslots in pairs({ player = player_eslots, boat = boatequipslots }) do
		for _, target in pairs(eslots) do
			if fueled_table[source] and fueled_table[source][target.prefab] then
				local data = fueled_table[source][target.prefab]
				local bonus = data.bonus or 1
				local fueled = target.components.fueled
				local fuel, fuelmult = check_fuel(inst, data)
				if fuel and fuelmult then
					if fueled and fueled:GetPercent() + TUNING.LARGE_FUEL / fueled.maxfuel * fuelmult * data.trigger * fueled.bonusmult <= 1 then
						is_fx_true = true
						fueled:DoDelta(TUNING.LARGE_FUEL * bonus * fueled.bonusmult * fuelmult)
						consume_fuel(inst, fuel, data.cost)
						if fueled.ontakefuelfn then
							fueled.ontakefuelfn(target)
						end
					end
				end
			elseif finiteuses_table[source] and finiteuses_table[source][target.prefab] then
				local data = finiteuses_table[source][target.prefab]
				local bonus = data.bonus or 1
				local finiteuses = target.components.finiteuses
				local fuel, fuelmult = check_fuel(inst, data)
				if fuel and fuelmult then
					if finiteuses and finiteuses:GetUses() + data.trigger * fuelmult <= finiteuses.total then
						is_fx_true = true
						finiteuses:Use(-bonus * fuelmult)
						consume_fuel(inst, fuel, data.cost)
					end
				end
			end
		end
	end

	if is_fx_true then
		play_refuel_fx(inst)
	end
end

local function on_boost(inst)
	if not inst._dry_task then
		inst:AddTag("mio_boosted_task")
		inst._dry_task = inst:DoPeriodicTask(0, dry_equipment)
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
	inst._dry_task:Cancel()
	inst._dry_task = nil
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
	local alive = not IsEntityDeadOrGhost(inst)
	value = alive and math.clamp(value, 0, inst:GetNightmareCapacity()) or 0
	covered = alive and covered
	local boosted = value > 0 or covered
	if old == value and inst:IsUnderQueenTorch() == covered and not tier_changed then
		return boosted
	end
	classified.nightmare:set(value)
	classified.underqueentorch:set(covered)
	if boosted and (not inst._dry_task or tier_changed) then
		on_boost(inst)
	elseif not boosted and inst._dry_task then
		end_boost(inst)
	end
	local pulse = feedback == "pulse" and value ~= old and (value > old and 1 or -1) or nil
	update_nightmare_hud(inst, pulse, feedback == "snapshot")
	return boosted
end

local function acquire_nightmare_heart(inst)
	if inst:HasNightmareHeart() or IsEntityDeadOrGhost(inst) then
		return false
	end
	set_nightmare(inst, TUNING.MIOTAN_HEART_CAPACITY, FindClosestQueenTorch(inst) ~= nil, true, "pulse")
	return true
end

local function change_nightmare(inst, delta)
	set_nightmare(inst, inst:GetNightmare() + delta, FindClosestQueenTorch(inst) ~= nil, nil, "pulse")
end

local function refresh_coverage(inst)
	return set_nightmare(inst, inst:GetNightmare(), FindClosestQueenTorch(inst) ~= nil)
end

local function reset_coverage(inst)
	set_nightmare(inst, inst:GetNightmare(), FindClosestQueenTorch(inst) ~= nil, nil, "snapshot")
end

local function on_long_update(inst, dt)
	local covered = FindClosestQueenTorch(inst) ~= nil
	return set_nightmare(inst, inst:GetNightmare() - (covered and 0 or math.floor(dt)), covered)
end

local function on_update(inst)
	if on_long_update(inst, 1) then
		auto_refuel(inst)
	end
end

local function on_save(inst, data)
	data.nightmareheart = inst:HasNightmareHeart() or nil
	data.nightmare = inst:GetNightmare()
end

local function on_load(inst, data)
	set_nightmare(inst, data and data.nightmare or 0, FindClosestQueenTorch(inst) ~= nil, data ~= nil and data.nightmareheart == true, "snapshot")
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
		set_nightmare(inst, 0, FindClosestQueenTorch(inst) ~= nil, true, "snapshot")
	end
end

local function on_haunt(inst, doer)
	return doer.prefab == "dummy" and inst.components.sanity and inst.components.sanity.current >= 5
end

local common_postinit = function(inst)
	inst:AddTag("reader")
	inst:AddTag("nightstorychar")
	inst:AddTag("nightmare_twins")
	inst:AddTag("nightfueleater")
	-- Minimap icon
	inst.MiniMapEntity:SetIcon("miotan.tex")

	inst.IsUnderQueenTorch = is_under_queen_torch
	inst.GetNightmare = get_nightmare
	inst.GetNightmareCapacity = get_nightmare_capacity
	inst.HasNightmareHeart = has_nightmare_heart
	inst.CanShadowpoof = can_shadowpoof
	inst.GetExtraBlinkUses = get_extra_blink_uses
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

	if inst.components.eater then
		inst.components.eater.stale_hunger = TUNING.MIOTAN_STALE_HUNGER_RATE
		inst.components.eater.stale_health = TUNING.MIOTAN_STALE_HEALTH_RATE
		inst.components.eater.spoiled_hunger = TUNING.MIOTAN_SPOILED_HUNGER_RATE
		inst.components.eater.spoiled_health = TUNING.MIOTAN_SPOILED_HEALTH_RATE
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
	inst.PayShadowpoof = pay_shadowpoof
end

return MakePlayerCharacter("miotan", prefabs, assets, common_postinit, master_postinit)
