local Crystals = { items = { [2] = "darkcrystal", [3] = "lightcrystal", [4] = "horrorfuel", [5] = "purebrilliance" } }
Crystals.favourites = { { "bonesoup", 1.1 }, { "meatballs", 1.24 }, { "voltgoatjelly", TUNING.AFFINITY_15_CALORIES_LARGE } }

function Crystals.ItemId(item)
	for id, prefab in pairs(Crystals.items) do
		if item.prefab == prefab then
			return id
		end
	end
end

function Crystals.EmptySlot(inst, id)
	for i, slot in ipairs(inst.crystals) do
		if slot:value() == 1 and Crystals.Accepts(inst, i, id) then
			return i
		end
	end
end

function Crystals.Accepts(inst, i, id)
	local slot = inst.crystals[i]
	return slot ~= nil and slot:value() > 0 and (id == 1 or (Crystals.items[id] ~= nil and (id >= 4) == (i == 5)))
end

function Crystals.Stats(inst, paused)
	local light, dark, energy = 0, 0, 0
	if not paused then
		for i = 1, 5 do
			local id = inst.crystals[i]:value()
			if id == 2 then
				dark = dark + 1
			elseif id == 3 then
				light = light + 1
			elseif id >= 4 then
				energy = id == 5 and 1 or -1
			end
		end
	end
	local n = light + dark + math.abs(energy)
	local mult = energy == 0 and 1 or TUNING.CIVI_ENERGY_MULT
	local alignment = energy == 0 and 0 or light - dark + energy
	return {
		load = n,
		max = TUNING.CIVI_BASE_STATUS - n * TUNING.CIVI_LOAD_COST,
		hunger = 1 - n * TUNING.CIVI_HUNGER_DISCOUNT,
		favourite = Crystals.favourites[1 + math.floor(n / 2)],
		speed = TUNING.WILSON_RUN_SPEED + light * mult * TUNING.CIVI_SPEED,
		attack = 1 + dark * mult * TUNING.CIVI_ATTACK,
		duration = 1 + light * mult * TUNING.CIVI_DURATION,
		drain = TUNING.CIVI_BASE_SANITY_MULT + dark * mult * TUNING.CIVI_DRAIN,
		alignment = alignment,
		bonus = math.abs(alignment) * TUNING.CIVI_ALIGNMENT,
	}
end

function Crystals.TryFreeUse(inst, eslot)
	local c = inst.components
	if c.forgerepairable == nil or c.inventoryitem == nil then
		return false
	end
	local owner = c.inventoryitem.owner
	local value = owner and owner.crystalalignment or 0
	if math.abs(value) < TUNING.CIVI_FREE_USE_THRESHOLD then
		return false
	end
	if c.forgerepairable.repairmaterial ~= (value > 0 and FORGEMATERIALS.LUNARPLANT or FORGEMATERIALS.VOIDCLOTH) then
		return false
	end
	local inventory = owner.components.inventory
	-- Vanilla components/acidlevel.lua:DoAcidRainDamageOnEquipped (765779): calls Armor:TakeDamage outside Inventory:ApplyDamage
	if (eslot ~= nil and inventory:GetEquippedItem(eslot) ~= inst) or (eslot == nil and (not inventory.absorbingdamage or inventory:IsItemEquipped(inst) == nil)) then
		return false
	end
	return math.random() < TUNING.CIVI_FREE_USE
end

return Crystals
