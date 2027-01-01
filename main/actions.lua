local ACTIONS = GLOBAL.ACTIONS
local EQUIPSLOTS = GLOBAL.EQUIPSLOTS
local STRINGS = GLOBAL.STRINGS
local Action = GLOBAL.Action
local ActionHandler = GLOBAL.ActionHandler

local UpvalueUtil = require("glassicapi/upvalue")
local cooking = require("cooking")
local Utils = require("nightstories/utils")
local NightPack = require("nightstories/nightpack")
local MioCorruption = require("nightstories/miocorruption")

local function is_shadowpoof(act)
	local doer = act.doer
	return doer ~= nil and doer.CanShadowpoof ~= nil and doer:CanShadowpoof(act.invobject)
end

local blink_strfn = ACTIONS.BLINK.strfn
ACTIONS.BLINK.strfn = function(act)
	if is_shadowpoof(act) then
		return "FUEL"
	end
	return blink_strfn(act)
end

local blink_map_stroverridefn = ACTIONS.BLINK_MAP.stroverridefn
ACTIONS.BLINK_MAP.stroverridefn = function(act)
	if is_shadowpoof(act) then
		-- Too Strong Fixed main/modules/blink_map.lua:ACTIONS.BLINK_MAP.stroverridefn (f7e8269): shows one use for a corrupted King's Staff
		local uses = act.invobject:HasTag("corrupted") and 1 or act.distancecount
		return GLOBAL.subfmt(STRINGS.ACTIONS.BLINK_MAP.FUEL, { uses = uses })
	end
	return blink_map_stroverridefn(act)
end

local change_tackle_strfn = ACTIONS.CHANGE_TACKLE.strfn
ACTIONS.CHANGE_TACKLE.strfn = function(act)
	local item = act.invobject ~= nil and act.invobject:IsValid() and act.invobject or nil
	if item == nil then
		return change_tackle_strfn(act)
	end
	local inventory = act.doer.replica.inventory
	local equipped = inventory ~= nil and inventory:GetEquippedItem(EQUIPSLOTS.HANDS) or nil
	local container = equipped ~= nil and equipped.replica.container or nil
	-- Vanilla actions.lua:ACTIONS.CHANGE_TACKLE.strfn (765779): labels any reloaditem_ammo item as ammo, whatever the hands hold
	if equipped ~= nil and equipped.prefab == "lunarshadow" and item:HasTag("reloaditem_lunarshadow") and not (container ~= nil and container:IsHolding(item)) then
		return "BATTERY"
	end
	return change_tackle_strfn(act) or (item:HasTag("reloaditem_lunarshadow") and "BATTERY") or nil
end

local changein_fn = ACTIONS.CHANGEIN.fn
ACTIONS.CHANGEIN.fn = function(act, ...)
	if not act.target and act.invobject then
		act.target = act.invobject
	end
	return changein_fn(act, ...)
end

local function get_hack_cost(caster)
	local inventory = caster.components.inventory
	if inventory:Has("horrorfuel", 1) then
		return { fuel = "horrorfuel" }
	elseif inventory:Has("nightmarefuel", 1) then
		return { fuel = "nightmarefuel", health = TUNING.HEALTH_FUELPOCKETWATCH_COST }
	elseif caster.prefab == "dummy" then
		return { health = TUNING.HEALTH_FUELPOCKETWATCH_COST_MORE }
	end
end

local function FuelPocketWatch(act)
	local caster = act.doer
	local recallmark = act.invobject ~= nil and act.invobject.components.recallmark
	-- Vanilla prefabs/pocketwatch.lua:Recall_DoCastSpell (762172): only marks an unmarked watch, without the warpback data pocketwatch_warpback needs
	if not (recallmark and recallmark:IsMarked() and caster ~= nil and caster:HasTag("nightmare_twins")) then
		return
	end
	local cost = get_hack_cost(caster)
	if cost == nil then
		return
	end
	local success, reason = act.invobject.components.pocketwatch:CastSpell(caster)
	if not success then
		return false, reason
	end
	if cost.fuel ~= nil then
		caster.components.inventory:ConsumeByName(cost.fuel, 1)
	end
	if cost.health ~= nil then
		caster.components.health:DoDelta(cost.health, nil, "fuelpocketwatch", true, nil, true)
	end
	return true
end

-- Vanilla modutil.lua:AddAction (770015): action codes follow registration order within each mod.
GA.Actions.Register("FUELPOCKETWATCH", {
	str = ACTION_LABELS.FUELPOCKETWATCH,
	priority = 3,
	rmb = true,
	state = "pocketwatch_warpback_pre",
	fn = FuelPocketWatch,
})

local function GetGemTradeState(item, doer, target)
	if target == nil or target.prefab ~= "nightpack" or target:HasTag("nightpack_blighted") then
		return
	end
	local state = item and NightPack.bygem[item.prefab]
	if state and not (NightPack.forms[state].fuel and target:HasTag("nofuelsocket")) and not doer.replica.rider:IsRiding() then
		return state
	end
end

GA.Actions.Register("GEMTRADE", {
	str = STRINGS.ACTIONS.GIVE.SOCKET,
	priority = 3,
	mount_valid = true,
	state = "doshortaction",
	fn = function(act)
		local state = GetGemTradeState(act.invobject, act.doer, act.target)
		local inventory = act.doer.components.inventory
		if not state or not inventory then
			return false
		end
		local item = inventory:RemoveItem(act.invobject)
		act.target:OnGemTrade(state, act.doer.prefab == "dummy")
		item:Remove()
		return true
	end,
})

GA.Actions.Register("LUNARSHADOWCHARGE", {
	str = ACTION_LABELS.LUNARSHADOWCHARGE,
	mount_valid = true,
	state = "doshortaction",
	fn = function(act)
		return act.target:ChargeWithItem(act.invobject, act.doer)
	end,
})

GA.Actions.Register("LUNARSHADOWSTATE", {
	str = ACTION_LABELS.LUNARSHADOWSTATE,
	priority = 1,
	mount_valid = true,
	rmb = true,
	state = "dolongaction",
	fn = function(act)
		local current_state = act.invobject.state:value()
		act.invobject:SetLunarState(not current_state)
		act.doer.SoundEmitter:PlaySound("aqol/new_test/gem")
		return true
	end,
})

local function get_staff_action(item, doer, staff)
	if doer.prefab ~= "miotan" or staff.prefab ~= "king_cane" or not item.replica.inventoryitem:IsGrandOwner(doer) then
		return
	end
	if doer.replica.rider:IsRiding() and not staff.replica.inventoryitem:IsGrandOwner(doer) then
		return
	end
	if item.prefab == "purebrilliance" and staff:CanMioPurify() then
		return ACTIONS.MIOPURIFY
	elseif item.prefab == "horrorfuel" and staff:CanMioCorrupt() then
		return ACTIONS.MIOCORRUPT
	end
end

local function use_staff_material(act)
	local doer, item, staff = act.doer, act.invobject, act.target
	local inventory = doer.components.inventory
	if not inventory:CanAccessItem(item) or get_staff_action(item, doer, staff) ~= act.action then
		return false
	end
	if staff.replica.inventoryitem:IsHeld() then
		if not inventory:CanAccessItem(staff) then
			return false
		end
	elseif not ACTIONS.GIVE.rangecheckfn(doer, staff) then
		return false
	end
	local purify = act.action == ACTIONS.MIOPURIFY
	local apply = purify and staff.MioPurify or staff.MioCorrupt
	apply(staff, doer)
	item.components.stackable:Get():Remove()
	doer.SoundEmitter:PlaySound(purify and "aqol/new_test/gem" or "dontstarve/common/nightmareAddFuel")
	return true
end

GA.Actions.Register("MIOCORRUPT", {
	str = STRINGS.ACTIONS.CORRUPTNIGHTMARE,
	priority = 1,
	rmb = true,
	mount_valid = true,
	state = "dolongaction",
	fn = use_staff_material,
})

local function can_devour(item, doer)
	return item.prefab == "shadowheart_infused" and doer.prefab == "miotan" and not doer:HasNightmareHeart() and doer.replica.inventory:GetActiveItem() ~= item
end

GA.Actions.Register("MIODEVOUR", {
	str = ACTION_LABELS.MIODEVOUR,
	mount_valid = true,
	state = "eat",
	fn = function(act)
		local doer = act.doer
		if not doer.components.inventory:CanAccessItem(act.invobject) or not can_devour(act.invobject, doer) or not doer:AcquireNightmareHeart() then
			return false
		end
		act.invobject:Remove()
		local fx = GLOBAL.SpawnPrefab("statue_transition")
		fx.entity:SetParent(doer.entity)
		doer.SoundEmitter:PlaySound("dontstarve/common/nightmareAddFuel")
		return true
	end,
})

local fuel_action_prefabs = {
	torch = true,
	lighter = true,
	pumpkin_lantern = true,
	ironwind = true, -- Volcano Biome MOD
	purpleamulet = true,
	blueamulet = true,
	nightstick = true,
}

for i = 1, 8 do
	fuel_action_prefabs["winter_ornament_light" .. tostring(i)] = true
end

local book_fuel_uses = {
	book_harvest = { nightmarefuel = 1, horrorfuel = 2 },
	book_toggledownfall = { nightmarefuel = 1, horrorfuel = 2 },
	book_wetness = { horrorfuel = 1 },
}

local MIO_FUEL_ACTION_TAGS = { "CAVE_fueled", "BURNABLE_fueled", "WORMLIGHT_fueled", "TAR_fueled" }
local function fuel_action_testfn(target, item)
	local book_uses = book_fuel_uses[target.prefab]
	if book_uses then
		return book_uses[item.prefab] ~= nil and target:HasTag("finiteusesrepairable")
	end
	return target:HasAnyTag(MIO_FUEL_ACTION_TAGS) or fuel_action_prefabs[target.prefab]
end

-- Vanilla componentactions.lua:AddComponentAction (770015): every call assigns a new component ID, even for a repeated component.
AddComponentAction("USEITEM", "fuel", function(inst, doer, target, actions, right)
	if doer.prefab == "miotan" and (inst.prefab == "nightmarefuel" or inst.prefab == "horrorfuel") then
		if
			fuel_action_testfn(target, inst)
			and (not (doer.replica.rider and doer.replica.rider:IsRiding()) or (target.replica.inventoryitem and target.replica.inventoryitem:IsGrandOwner(doer)))
		then
			table.insert(actions, ACTIONS.MIOFUEL)
		end
	end
end)

GA.Actions.Register("MIOEATFUEL", {
	str = STRINGS.ACTIONS.EAT,
	priority = 4,
	mount_valid = true,
	state = "quickeat",
	collectors = {
		{
			type = "INVENTORY",
			component = "nightfuel",
			test = function(inst, doer, right)
				local controller = doer.components.playercontroller
				if doer.replica.inventory and not controller.isclientcontrollerattached and (right or controller:IsControlPressed(GLOBAL.CONTROL_FORCE_INSPECT)) then
					return
				end
				return doer:HasTag("nightfueleater")
			end,
		},
		{
			type = "USEITEM",
			component = "nightfuel",
			test = function(inst, doer, target)
				return doer == target and target:HasTag("nightfueleater")
			end,
		},
	},
	fn = function(act)
		local obj = act.target or act.invobject
		if obj ~= nil then
			if obj.components.nightfuel and act.doer:HasTag("nightfueleater") then
				return act.doer.components.eater:Eat(obj, act.doer)
			end
		end
	end,
})

local function use_fuel(item, target, doer)
	local book_uses = book_fuel_uses[target.prefab]
	if book_uses then
		local uses = book_uses[item.prefab]
		local finiteuses = target.components.finiteuses
		if uses and finiteuses and finiteuses:GetPercent() < 1 then
			finiteuses:Repair(uses)
			doer.SoundEmitter:PlaySound("dontstarve/common/nightmareAddFuel")
			return true
		end
		return false
	end

	local fueled = target.components.fueled
	local perishable = target.components.perishable
	if fueled then
		fueled:DoDelta(item.components.fuel.fuelvalue * fueled.bonusmult, doer)
		if fuel_action_prefabs[target.prefab] then
			doer.SoundEmitter:PlaySound("dontstarve/common/nightmareAddFuel")
		end
		if fueled.ontakefuelfn then
			fueled.ontakefuelfn(target)
		end
		return true
	elseif perishable and perishable:GetPercent() < 1 then
		perishable:SetPercent(perishable:GetPercent() + item.components.fuel.fuelvalue / TUNING.LANTERN_LIGHTTIME)
		return true
	end
end

GA.Actions.Register("MIOFUEL", {
	str = STRINGS.ACTIONS.ADDFUEL,
	priority = 3,
	mount_valid = true,
	state = "doshortaction",
	fn = function(act)
		local inventory = act.doer.components.inventory
		if inventory and use_fuel(act.invobject, act.target, act.doer) then
			inventory:RemoveItem(act.invobject):Remove()
			return true
		end
	end,
})

AddStategraphState("wilson", MioCorruption.Cast)
AddStategraphState("wilson_client", MioCorruption.Preview)
GA.Actions.Register("MIOHEARTCORRUPT", {
	str = STRINGS.ACTIONS.CORRUPTNIGHTMARE,
	priority = 2,
	distance = 20,
	mount_valid = true,
	invalid_hold_action = true,
	rmb = true,
	state = MioCorruption.Cast.name,
	condition = MioCorruption.CanCast,
	fn = MioCorruption.Perform,
})

GA.Actions.Register("MIOPURIFY", {
	str = ACTION_LABELS.MIOPURIFY,
	priority = 1,
	rmb = true,
	mount_valid = true,
	state = "dolongaction",
	fn = use_staff_material,
})

AddComponentAction("INVENTORY", "fuelpocketwatch", function(inst, doer, actions)
	if inst:HasTag("pocketwatch_inactive") and not inst:HasTag("recall_unmarked") and doer:HasTag("nightmare_twins") and inst:HasTag("pocketwatch_castfrominventory") then
		if doer.prefab == "dummy" or (doer.replica.inventory and doer.replica.inventory:HasItemWithTag("fuelpocketwatch_fuel", 1)) then
			table.insert(actions, ACTIONS.FUELPOCKETWATCH)
		end
	end
end)

local function GetSpicedProduct(spice, dish)
	if dish.prefab ~= "wetgoop" then
		local product = dish.prefab .. "_" .. spice.prefab
		return cooking.recipes.portablespicer[product] ~= nil and product or nil
	end
end

AddComponentAction("USEITEM", "inventoryitem", function(inst, doer, target, actions, right)
	local staff_action = right and get_staff_action(inst, doer, target)
	if staff_action then
		table.insert(actions, staff_action)
	elseif right and GetGemTradeState(inst, doer, target) then
		table.insert(actions, ACTIONS.GEMTRADE)
	elseif
		doer:HasTag("masterchef")
		and inst:HasTag("spice")
		and target.replica.inventoryitem ~= nil
		and target.replica.inventoryitem:IsHeld()
		and GetSpicedProduct(inst, target) ~= nil
	then
		table.insert(actions, ACTIONS.SPICE)
	end
end)

local TOTEM_TARGET = {
	darkcrystal = "friendshiptotem_dark",
	lightcrystal = "friendshiptotem_light",
}

local function MutateTotem(act)
	local item = act.invobject
	local totem_prefab = TOTEM_TARGET[item.prefab]
	if totem_prefab then
		if item.components.stackable then
			item.components.stackable:Get():Remove()
		else
			item:Remove()
		end
		local totem = GLOBAL.SpawnPrefab(totem_prefab)
		local target = act.target
		local container = target.components.inventoryitem and target.components.inventoryitem:GetContainer()
		local fx = GLOBAL.SpawnPrefab("halloween_moonpuff")
		local x, y, z = target.Transform:GetWorldPosition()
		target:Remove()
		if container then
			container:GiveItem(totem, nil, GLOBAL.Vector3(x, y, z))
			fx.Transform:SetPosition(container.inst.Transform:GetWorldPosition())
		else
			totem.Transform:SetPosition(x, y, z)
			if GLOBAL.ShouldEntitySink(totem, totem.components.inventoryitem.sinks) then
				GLOBAL.SinkEntity(totem)
			else
				totem:TurnOn()
			end
			fx.Transform:SetPosition(x, y, z)
		end
		return true
	end
end

GA.Actions.Register("MUTATETOTEM", {
	str = STRINGS.ACTIONS.GIVE.SOCKET,
	priority = 3,
	rmb = true,
	state = "doshortaction",
	collectors = {
		{
			type = "USEITEM",
			component = "nightcrystal",
			test = function(inst, doer, target, right)
				return right and target.prefab == "friendshipring" and not (target.replica.equippable and target.replica.equippable:IsEquipped())
			end,
		},
	},
	fn = MutateTotem,
})

-- Vanilla strings.lua:STRINGS.ACTIONS.SPICE (770015): COOK already uses this label.
local spice_action = Action({ mount_valid = true })
spice_action.id = "SPICE"
spice_action.str = STRINGS.ACTIONS.SPICE
spice_action.fn = function(act)
	local spice = act.invobject
	local dish = act.target
	local doer = act.doer
	local product = GetSpicedProduct(spice, dish)
	local dish_count = dish.components.stackable:StackSize()
	local count = math.min(spice.components.stackable:StackSize(), dish_count)
	local freshness = dish.components.perishable and 1 - (1 - dish.components.perishable:GetPercent()) * 0.5 or 1
	local container = dish.components.inventoryitem.owner.components.container
	local slot = count == dish_count and (container or doer.components.inventory):GetItemSlot(dish) or nil

	spice.components.stackable:Get(count):Remove()
	dish.components.stackable:Get(count):Remove()

	local spiced = GLOBAL.SpawnPrefab(product)
	spiced.components.stackable:SetStackSize(count)
	if spiced.components.perishable then
		spiced.components.perishable:SetPercent(freshness)
	end
	-- Vanilla components/container.lua:Container:GiveItem (765779): drops what it cannot take at the container, off the map for a container_proxy
	local pos = doer:GetPosition()
	if container == nil then
		doer.components.inventory:GiveItem(spiced, slot, pos)
	elseif not container:GiveItem(spiced, slot, pos, false) then
		doer.components.inventory:GiveItem(spiced, nil, pos)
	end
	return true
end
AddAction(spice_action)
for _, sg in ipairs({ "wilson", "wilson_client" }) do
	AddStategraphActionHandler(sg, ActionHandler(spice_action, "dolongaction"))
end

GA.Actions.Register("TOGGLETOTEM", {
	str = ACTION_LABELS.TOGGLETOTEM,
	mount_valid = true,
	state = "doshortaction",
	strfn = function(act)
		local totem = act.target or act.invobject
		if totem then
			return totem.toggled:value() and "OFF" or "ON"
		end
	end,
	collectors = {
		{
			type = "INVENTORY",
			component = "friendshiptotem",
			test = function(inst, doer)
				return doer.replica.inventory and not doer.replica.inventory:IsHeavyLifting()
			end,
		},
	},
	fn = function(act, ...)
		local totem = act.target or act.invobject
		if totem then
			if totem.toggled:value() then
				totem:TurnOff()
			else
				totem:TurnOn()
			end
			return true
		end
	end,
})

AddComponentAction("EQUIPPED", "spellcaster", function(inst, doer, target, actions, right)
	if right and inst.prefab == "blackholestaff" and Utils.CanCastBlackholeStaff(doer, target) then
		table.insert(actions, ACTIONS.CASTSPELL)
	end
end)

local DUMMY_NOT_HAUNTABLE_TAGS = { "playerghost", "reviving", "haunted", "catchable" }
local COMPONENT_ACTIONS = devassert(UpvalueUtil.GetUpvalue(GLOBAL.EntityScript.CollectActions, "COMPONENT_ACTIONS"), "Could not find COMPONENT_ACTIONS")
if COMPONENT_ACTIONS then
	local SCENE = COMPONENT_ACTIONS.SCENE
	local scene_hauntable = SCENE.hauntable
	function SCENE.hauntable(inst, doer, actions, ...)
		if inst:HasTag("nightmare_twins") then
			if doer.prefab == "dummy" and not inst:HasAnyTag(DUMMY_NOT_HAUNTABLE_TAGS) then
				table.insert(actions, ACTIONS.HAUNT)
			end
		else
			scene_hauntable(inst, doer, actions, ...)
		end
	end
end

-- Delay this so other mods can still use upvalue to hook GetPickupAction
GLOBAL.scheduler:ExecuteInTime(0, function()
	local PlayerController = require("components/playercontroller")

	local get_action_button_action = PlayerController.GetActionButtonAction
	function PlayerController:GetActionButtonAction(force_target, ...)
		local is_dummy = self.inst.prefab == "dummy"
		local HAUNT_TARGET_EXCLUDE_TAGS, fn_i, scope_fn = UpvalueUtil.GetUpvalue(get_action_button_action, "HAUNT_TARGET_EXCLUDE_TAGS")
		if HAUNT_TARGET_EXCLUDE_TAGS then
			local haunt_exclude_tags = GLOBAL.shallowcopy(HAUNT_TARGET_EXCLUDE_TAGS)
			if is_dummy then
				table.insert(haunt_exclude_tags, "playerghost")
				table.insert(haunt_exclude_tags, "reviving")
			else
				table.insert(haunt_exclude_tags, "nightmare_twins")
			end
			GLOBAL.debug.setupvalue(scope_fn, fn_i, haunt_exclude_tags)
		end
		local bufferedaction = get_action_button_action(self, force_target, ...)
		if HAUNT_TARGET_EXCLUDE_TAGS then
			GLOBAL.debug.setupvalue(scope_fn, fn_i, HAUNT_TARGET_EXCLUDE_TAGS)
		end
		if bufferedaction and bufferedaction.action == ACTIONS.HAUNT and bufferedaction.target:HasTag("nightmare_twins") and bufferedaction.doer.prefab ~= "dummy" then
			return
		end
		return bufferedaction
	end
end)

AddComponentAction("INVENTORY", "wardrobe", function(inst, doer, actions, right)
	if inst:HasTag("wardrobe") and not inst:HasTag("fire") and (right or not inst:HasTag("dressable")) then
		table.insert(actions, ACTIONS.CHANGEIN)
	end
end)

AddComponentAction("USEITEM", "reloaditem", function(inst, doer, target, actions)
	if target.prefab == "lunarshadow" and TUNING.LUNARSHADOW.BATTERIES[inst.prefab] ~= nil then
		table.insert(actions, ACTIONS.LUNARSHADOWCHARGE)
	end
end)

AddComponentAction("INVENTORY", "lunarshadowstate", function(inst, doer, actions, right)
	local equipped = inst.replica.equippable and inst.replica.equippable:IsEquipped()
	local controller = doer.components.playercontroller
	if equipped or not controller.isclientcontrollerattached and (right or controller:IsControlPressed(GLOBAL.CONTROL_FORCE_INSPECT)) then
		table.insert(actions, ACTIONS.LUNARSHADOWSTATE)
	end
end)

local function CollectCorruption(test)
	return function(inst, doer, actions, right)
		if right and test(inst) and MioCorruption.CanCast(doer) then
			table.insert(actions, ACTIONS.MIOHEARTCORRUPT)
		end
	end
end

AddComponentAction("SCENE", "lootdropper", CollectCorruption(MioCorruption.CanTarget))
AddComponentAction("SCENE", "inspectable", CollectCorruption(MioCorruption.CanTargetInspectable))

AddComponentAction("SCENE", "inventoryitem", function(inst, doer, actions, right)
	if not right and MioCorruption.ShouldOfferPickup(inst, doer) then
		table.insert(actions, ACTIONS.PICKUP)
	end
end)

-- Vanilla componentactions.lua:AddComponentAction (768513): a mod's second collector for the same action type and component replaces its first
AddComponentAction("INVENTORY", "inventoryitem", function(inst, doer, actions)
	if can_devour(inst, doer) then
		table.insert(actions, ACTIONS.MIODEVOUR)
	elseif MioCorruption.CanTransmuteInInventory(inst, doer) then
		table.insert(actions, ACTIONS.MIOHEARTCORRUPT)
	end
end)

local function set_reloaditem_battery(inst)
	inst:AddTag("reloaditem_lunarshadow")
	if GLOBAL.TheWorld.ismastersim then
		inst:AddComponent("reloaditem")
	end
end

for prefab in pairs(TUNING.LUNARSHADOW.BATTERIES) do
	AddPrefabPostInit(prefab, set_reloaditem_battery)
end
