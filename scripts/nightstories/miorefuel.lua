local FUELMULT = {
	nightmarefuel = 1,
	horrorfuel = 2,
}
local FUELS_BY_STRENGTH = { "nightmarefuel", "horrorfuel" }

-- Island Adventures scripts/components/sailor.lua:Sailor:GetBoat (1.0.84): returns the boat the player sails
local function get_boat_container(inst)
	local boat = inst.components.sailor and inst.components.sailor:GetBoat()
	return boat and boat.components.container
end

local function get_stack_size(item)
	return item.components.stackable and item.components.stackable:StackSize() or 1
end

-- Island Adventures postinit/components/inventory.lua:Inventory:Has (1.0.84): counts the backpack twice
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

-- Island Adventures postinit/components/inventory.lua:Inventory:ConsumeByName (1.0.84): skips the boat's cargo until its container is open
local function consume_fuel(inst, item, amount)
	if amount <= 0 then
		return
	end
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

-- Island Adventures postinit/prefabs/inventory_classified.lua:Has (1.0.84): adds the boat's cargo to the replica count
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

-- Too Strong Fixed main/modules/blink_map.lua:GetExtraBlinkUses (3c8f5c8): reads this on clients and the server, and lets map blinks spend every use it reports
local function get_extra_blink_uses(inst, staff)
	if not can_shadowpoof(inst, staff) or staff.prefab ~= "orangestaff" then
		return 0
	end
	return count_blink_fuel(inst, "nightmarefuel") * FUELMULT.nightmarefuel + count_blink_fuel(inst, "horrorfuel") * FUELMULT.horrorfuel
end

local function pay_shadowpoof(inst, staff)
	if count_fuel(inst, "nightmarefuel") > 0 then
		consume_fuel(inst, "nightmarefuel", 1)
		return true
	end
	local spare = FUELMULT.horrorfuel - 1
	local finiteuses = staff.components.finiteuses
	if finiteuses:GetUses() + spare <= finiteuses.total and count_fuel(inst, "horrorfuel") > 0 then
		consume_fuel(inst, "horrorfuel", 1)
		finiteuses:Use(-spare)
		return true
	end
	return false
end

local function select_fuel(inst, cost, current, base_restored, capacity)
	for _, fuel in ipairs(FUELS_BY_STRENGTH) do
		local restored = base_restored * FUELMULT[fuel]
		if current + restored > capacity then
			return
		end
		if count_fuel(inst, fuel) >= cost then
			return fuel, restored
		end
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
	local horror_spent = 0
	if nightmare_owned < units_needed then
		horror_spent = math.min(count_fuel(inst, "horrorfuel"), math.ceil((units_needed - nightmare_owned) / FUELMULT.horrorfuel))
	end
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

local AUTO_REFUEL_TABLE = {
	FUELED = {
		player = {
			armorskeleton = { cost = 1 },
			lantern = { cost = 1 },
			lighter = { cost = 1 },
			minerhat = { cost = 1 },
			molehat = { cost = 2 },
			nightstick = { cost = 1 },
			thurible = { cost = 1 },
			yellowamulet = { cost = 1 },
			purpleamulet = { cost = 1 },
			blueamulet = { cost = 1 },
			tophat = { cost = 1 },
			nightpack = { cost = 1 },
			bottlelantern = { cost = 1 },
		},
		boat = {
			boat_lantern = { cost = 1 },
			ironwind = { cost = 2 },
		},
	},
	FINITEUSES = {
		player = {
			orangestaff = { uses = 1 },
			orangeamulet = { uses = 50 },
		},
	},
}

local function refill_fueled(inst, target, cost)
	local fueled = target.components.fueled
	if not fueled then
		return false
	end
	local fuel, restored = select_fuel(inst, cost, fueled.currentfuel, TUNING.LARGE_FUEL * cost * fueled.bonusmult, fueled.maxfuel)
	if not fuel then
		return false
	end
	fueled:DoDelta(restored)
	consume_fuel(inst, fuel, cost)
	if fueled.ontakefuelfn then
		fueled.ontakefuelfn(target)
	end
	return true
end

local function refill_finiteuses(inst, target, uses)
	local finiteuses = target.components.finiteuses
	if not finiteuses then
		return false
	end
	local fuel, restored = select_fuel(inst, 1, finiteuses:GetUses(), uses, finiteuses.total)
	if not fuel then
		return false
	end
	finiteuses:Use(-restored)
	consume_fuel(inst, fuel, 1)
	return true
end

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
				is_fx_true = refill_fueled(inst, target, fueled_table[source][target.prefab].cost) or is_fx_true
			elseif finiteuses_table[source] and finiteuses_table[source][target.prefab] then
				is_fx_true = refill_finiteuses(inst, target, finiteuses_table[source][target.prefab].uses) or is_fx_true
			end
		end
	end

	if is_fx_true then
		play_refuel_fx(inst)
	end
end

return {
	CanShadowpoof = can_shadowpoof,
	GetExtraBlinkUses = get_extra_blink_uses,
	PayShadowpoof = pay_shadowpoof,
	TryRechargeKingCane = try_recharge_king_cane,
	AutoRefuel = auto_refuel,
}
