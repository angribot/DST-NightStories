local ACTIONS = GLOBAL.ACTIONS
local EQUIPSLOTS = GLOBAL.EQUIPSLOTS
local STRINGS = GLOBAL.STRINGS
local Action = GLOBAL.Action
local ActionHandler = GLOBAL.ActionHandler
local FrameEvent = GLOBAL.FrameEvent
local State = GLOBAL.State

local UpvalueUtil = require("glassicapi/upvalue")
local cooking = require("cooking")
local CorruptionUtil = require("nightstories/corruptionutil")

local NS_ACTIONS = {
	GEMTRADE = Action({ priority = 3, mount_valid = true }),
	LUNARSHADOWCHARGE = Action({ mount_valid = true }),
	LUNARSHADOWSTATE = Action({ priority = 1, mount_valid = true, rmb = true }),
	MIOFUEL = Action({ priority = 3, mount_valid = true }),
	MIOCORRUPT = Action({ priority = 1, rmb = true, mount_valid = true }),
	MIOPURIFY = Action({ priority = 1, rmb = true, mount_valid = true }),
	MIODEVOUR = Action({ mount_valid = true }),
	MIOEATFUEL = Action({ priority = 4, mount_valid = true }),
	FUELPOCKETWATCH = Action({ priority = 3, rmb = true }),
	MUTATETOTEM = Action({ priority = 3, rmb = true }),
	TOGGLETOTEM = Action({ mount_valid = true }),
	MIOHEARTCORRUPT = Action({ priority = 2, distance = 20, mount_valid = true, invalid_hold_action = true, rmb = true }),
	SPICE = Action({ mount_valid = true }),
}
GLOBAL.NS_ACTIONS = NS_ACTIONS

NS_ACTIONS.GEMTRADE.str = STRINGS.ACTIONS.GIVE.SOCKET
NS_ACTIONS.MIOFUEL.str = STRINGS.ACTIONS.ADDFUEL
NS_ACTIONS.MIOCORRUPT.str = STRINGS.ACTIONS.CORRUPTNIGHTMARE
NS_ACTIONS.MIOPURIFY.str = STRINGS.ACTIONS.MIOPURIFY
NS_ACTIONS.MIODEVOUR.str = STRINGS.ACTIONS.MIODEVOUR
NS_ACTIONS.MIOEATFUEL.str = STRINGS.ACTIONS.EAT
NS_ACTIONS.MUTATETOTEM.str = STRINGS.ACTIONS.GIVE.SOCKET
NS_ACTIONS.TOGGLETOTEM.str = STRINGS.ACTIONS.TOGGLETOTEM
NS_ACTIONS.MIOHEARTCORRUPT.str = STRINGS.ACTIONS.CORRUPTNIGHTMARE
NS_ACTIONS.FUELPOCKETWATCH.str = STRINGS.ACTIONS.FUELPOCKETWATCH
NS_ACTIONS.LUNARSHADOWCHARGE.str = STRINGS.ACTIONS.LUNARSHADOWCHARGE
NS_ACTIONS.LUNARSHADOWSTATE.str = STRINGS.ACTIONS.LUNARSHADOWSTATE
NS_ACTIONS.SPICE.str = STRINGS.ACTIONS.SPICE

-- NS_ACTIONS.MIOFUEL.stroverridefn = function(act)
-- 	if act.invobject then
-- 		return act.invobject:GetIsWet() and STRINGS.ACTIONS.ADDWETFUEL or STRINGS.ACTIONS.ADDFUEL
-- 	end
-- end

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

NS_ACTIONS.TOGGLETOTEM.strfn = function(act)
	local totem = act.target or act.invobject
	if totem then
		return totem.toggled:value() and "OFF" or "ON"
	end
end

-- [[ Gem Trade ]] --

local GEM_MAP = {
	horrorfuel = "horror",
	nightmarefuel = "nightmare",
	redgem = "red",
	bluegem = "blue",
	purplegem = "purple",
	yellowgem = "yellow",
	orangegem = "orange",
	greengem = "green",
	opalpreciousgem = "opal",
}
NS_ACTIONS.GEMTRADE.fn = function(act)
	if act.target == nil or act.target:HasTag("nightpack_blighted") then
		return false
	end
	local doer = act.doer
	local target = act.target
	if doer.components.inventory then
		local item = doer.components.inventory:RemoveItem(act.invobject)
		if target.OnGemTrade then
			local gem_type = GEM_MAP[item.prefab]
			if gem_type then
				target:OnGemTrade(gem_type, doer.prefab == "dummy")
			end
		end
		item:Remove()
		return true
	end
end

-- [[ Mio: Add Fuel ]] --

local fuel_action_prefabs = {
	torch = true,
	lighter = true,
	pumpkin_lantern = true,
	ironwind = true, -- Volcano Biome MOD
	purpleamulet = true,
}

for i = 1, 8 do
	fuel_action_prefabs["winter_ornament_light" .. tostring(i)] = true
end

local book_fuel_uses = {
	book_harvest = { nightmarefuel = 1, horrorfuel = 2 },
	book_toggledownfall = { nightmarefuel = 1, horrorfuel = 2 },
	book_wetness = { horrorfuel = 1 },
}

local function use_fuel(item, target, doer)
	local book_uses = book_fuel_uses[target.prefab]
	if book_uses then
		local uses = book_uses[item.prefab]
		if uses and target.components.finiteuses then
			target.components.finiteuses:Repair(uses)
			doer.SoundEmitter:PlaySound("dontstarve/common/nightmareAddFuel")
			return true
		end
		return false
	end

	local wetmult = item:GetIsWet() and TUNING.WET_FUEL_PENALTY or 1
	local fueled = target.components.fueled
	if fueled then
		fueled:DoDelta(item.components.fuel.fuelvalue * fueled.bonusmult * wetmult, doer)
		if fuel_action_prefabs[target.prefab] then
			doer.SoundEmitter:PlaySound("dontstarve/common/nightmareAddFuel")
		end
		if fueled.ontakefuelfn then
			fueled.ontakefuelfn(target)
		end
		return true
	elseif target.components.perishable then
		target.components.perishable:SetPercent(target.components.perishable:GetPercent() + item.components.fuel.fuelvalue / TUNING.LANTERN_LIGHTTIME * wetmult)
		return true
	end
end

NS_ACTIONS.MIOFUEL.fn = function(act)
	if act.doer.components.inventory then
		local fuel = act.doer.components.inventory:RemoveItem(act.invobject)
		if fuel then
			if use_fuel(fuel, act.target, act.doer) then
				fuel:Remove()
				return true
			else
				act.doer.components.inventory:GiveItem(fuel)
			end
		end
	end
end

-- [[ Mio Eat Fuel ]] --
NS_ACTIONS.MIOEATFUEL.fn = function(act)
	local obj = act.target or act.invobject
	if obj ~= nil then
		if obj.components.nightfuel and act.doer:HasTag("nightfueleater") then
			return act.doer.components.eater:Eat(obj, act.doer)
		end
	end
end

local function can_devour(item, doer)
	return item.prefab == "shadowheart_infused" and doer.prefab == "miotan" and not doer:HasNightmareHeart() and doer.replica.inventory:GetActiveItem() ~= item
end

NS_ACTIONS.MIODEVOUR.fn = function(act)
	local doer = act.doer
	if not doer.components.inventory:CanAccessItem(act.invobject) or not can_devour(act.invobject, doer) or not doer:AcquireNightmareHeart() then
		return false
	end
	act.invobject:Remove()
	local fx = GLOBAL.SpawnPrefab("statue_transition")
	fx.entity:SetParent(doer.entity)
	doer.SoundEmitter:PlaySound("dontstarve/common/nightmareAddFuel")
	return true
end

local function get_staff_action(item, doer, staff)
	if doer.prefab ~= "miotan" or staff.prefab ~= "king_cane" or not item.replica.inventoryitem:IsGrandOwner(doer) then
		return
	end
	if doer.replica.rider:IsRiding() and not staff.replica.inventoryitem:IsGrandOwner(doer) then
		return
	end
	if item.prefab == "purebrilliance" and staff:CanMioPurify() then
		return NS_ACTIONS.MIOPURIFY
	elseif item.prefab == "horrorfuel" and staff:CanMioCorrupt() then
		return NS_ACTIONS.MIOCORRUPT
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
	local purify = act.action == NS_ACTIONS.MIOPURIFY
	local apply = purify and staff.MioPurify or staff.MioCorrupt
	apply(staff, doer)
	item.components.stackable:Get():Remove()
	doer.SoundEmitter:PlaySound(purify and "aqol/new_test/gem" or "dontstarve/common/nightmareAddFuel")
	return true
end

NS_ACTIONS.MIOPURIFY.fn = use_staff_material
NS_ACTIONS.MIOCORRUPT.fn = use_staff_material

-- [[ Totem: Mutate ]] --

local TOTEM_TARGET = {
	darkcrystal = "friendshiptotem_dark",
	lightcrystal = "friendshiptotem_light",
}
NS_ACTIONS.MUTATETOTEM.fn = function(act)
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
		-- fx.AnimState:SetScale(0.6, 0.6, 0.6)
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

-- [[ Totem: Inventory Toggle ]] --
NS_ACTIONS.TOGGLETOTEM.fn = function(act, ...)
	local totem = act.target or act.invobject
	if totem then
		if totem.toggled:value() then
			totem:TurnOff()
		else
			totem:TurnOn()
		end
		return true
	end
end

local function GetSpicedProduct(spice, dish)
	if dish.prefab ~= "wetgoop" then
		local product = dish.prefab .. "_" .. spice.prefab
		return cooking.recipes.portablespicer[product] ~= nil and product or nil
	end
end

NS_ACTIONS.SPICE.fn = function(act)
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

local changein_fn = ACTIONS.CHANGEIN.fn
ACTIONS.CHANGEIN.fn = function(act, ...)
	if not act.target and act.invobject then
		act.target = act.invobject
	end
	return changein_fn(act, ...)
end

for _, k, v in GLOBAL.sorted_pairs(NS_ACTIONS) do
	v.id = k
	AddAction(v)
end

-- [[ Hack Pocket Watch ]] --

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

NS_ACTIONS.FUELPOCKETWATCH.fn = function(act)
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

-- [[ Lunar Shadow ]] --

NS_ACTIONS.LUNARSHADOWCHARGE.fn = function(act)
	local doer = act.doer
	local target = act.target
	local item = act.invobject
	local charges = 1
	local sound = "aqol/new_test/gem"
	if item.components.stackable then
		local stacks = item.components.stackable:StackSize()
		local single_charge = math.abs(TUNING.LUNARSHADOW.BATTERIES[item.prefab])
		if TUNING.LUNARSHADOW.BATTERIES[item.prefab] < 0 then
			sound = "dontstarve/common/nightmareAddFuel"
		end
		-- total is max uses
		local max_change_needed = target.components.finiteuses.total - target.components.finiteuses:GetUses()
		charges = math.clamp(math.ceil(max_change_needed / single_charge), 1, stacks)
		item.components.stackable:Get(charges):Remove()
	else
		act.invobject:Remove()
	end
	target:ChargeWithItem(item, charges)
	doer.SoundEmitter:PlaySound(sound)
	return true
end

NS_ACTIONS.LUNARSHADOWSTATE.fn = function(act)
	local current_state = act.invobject.state:value()
	act.invobject:SetLunarState(not current_state)
	act.doer.SoundEmitter:PlaySound("aqol/new_test/gem")
	return true
end
---------------------------------------------------------------------
----------------------- COMPONENT ACTIONS ---------------------------
---------------------------------------------------------------------

local MIO_FUEL_ACTION_TAGS = { "CAVE_fueled", "BURNABLE_fueled", "WORMLIGHT_fueled", "TAR_fueled" }
local function fuel_action_testfn(target, item)
	local book_uses = book_fuel_uses[target.prefab]
	if book_uses then
		return book_uses[item.prefab] ~= nil
	end
	return target:HasAnyTag(MIO_FUEL_ACTION_TAGS) or fuel_action_prefabs[target.prefab]
end

AddComponentAction("USEITEM", "fuel", function(inst, doer, target, actions, right)
	if doer.prefab == "miotan" and (inst.prefab == "nightmarefuel" or inst.prefab == "horrorfuel") then
		if
			fuel_action_testfn(target, inst)
			and (not (doer.replica.rider and doer.replica.rider:IsRiding()) or (target.replica.inventoryitem and target.replica.inventoryitem:IsGrandOwner(doer)))
		then
			table.insert(actions, NS_ACTIONS.MIOFUEL)
		end
	end
end)

AddComponentAction("INVENTORY", "nightfuel", function(inst, doer, actions, right)
	if
		doer.replica.inventory
		and not doer.components.playercontroller.isclientcontrollerattached
		and (right or doer.components.playercontroller:IsControlPressed(GLOBAL.CONTROL_FORCE_INSPECT))
	then
		local hand_item = doer.replica.inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
		if hand_item and hand_item.replica.container and hand_item.replica.container:IsOpenedBy(doer) and hand_item.replica.container:CanTakeItemInSlot(inst) then
			table.insert(actions, ACTIONS.CHANGE_TACKLE)
		end
	elseif doer:HasTag("nightfueleater") then
		table.insert(actions, NS_ACTIONS.MIOEATFUEL)
	end
end)

AddComponentAction("USEITEM", "nightfuel", function(inst, doer, target, actions)
	if doer == target and target:HasTag("nightfueleater") then
		table.insert(actions, NS_ACTIONS.MIOEATFUEL)
	end
end)

AddComponentAction("INVENTORY", "fuelpocketwatch", function(inst, doer, actions)
	if inst:HasTag("pocketwatch_inactive") and not inst:HasTag("recall_unmarked") and doer:HasTag("nightmare_twins") and inst:HasTag("pocketwatch_castfrominventory") then
		if doer.prefab == "dummy" or (doer.replica.inventory and doer.replica.inventory:HasItemWithTag("fuelpocketwatch_fuel", 1)) then
			table.insert(actions, NS_ACTIONS.FUELPOCKETWATCH)
		end
	end
end)

AddComponentAction("USEITEM", "inventoryitem", function(inst, doer, target, actions, right)
	local staff_action = right and get_staff_action(inst, doer, target)
	if staff_action then
		table.insert(actions, staff_action)
	elseif
		right
		and target.prefab == "nightpack"
		and not target:HasTag("nightpack_blighted")
		and inst:HasTag("nightpackgem")
		and not doer.replica.rider:IsRiding()
		and not (target:HasTag("nofuelsocket") and (inst.prefab == "nightmarefuel" or inst.prefab == "horrorfuel"))
	then
		table.insert(actions, NS_ACTIONS.GEMTRADE)
	elseif
		doer:HasTag("masterchef")
		and inst:HasTag("spice")
		and target.replica.inventoryitem ~= nil
		and target.replica.inventoryitem:IsHeld()
		and GetSpicedProduct(inst, target) ~= nil
	then
		table.insert(actions, NS_ACTIONS.SPICE)
	end
end)

AddComponentAction("USEITEM", "nightcrystal", function(inst, doer, target, actions, right)
	if right and target.prefab == "friendshipring" and not (target.replica.equippable and target.replica.equippable:IsEquipped()) then
		table.insert(actions, NS_ACTIONS.MUTATETOTEM)
	end
	-- 这里写新的那部分
end)

AddComponentAction("INVENTORY", "friendshiptotem", function(inst, doer, actions, right)
	if doer.replica.inventory and not doer.replica.inventory:IsHeavyLifting() then
		table.insert(actions, NS_ACTIONS.TOGGLETOTEM)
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

AddComponentAction("USEITEM", "lunarshadowbattery", function(inst, doer, target, actions, right)
	if target.prefab == "lunarshadow" then
		table.insert(actions, ACTIONS.LUNARSHADOWCHARGE)
	end
end)

AddComponentAction("INVENTORY", "lunarshadowstate", function(inst, doer, actions, right)
	local force_state
	local hat = doer.replica.inventory:GetEquippedItem(EQUIPSLOTS.HEAD)
	if hat and (hat.prefab == "lunarplanthat" or hat.prefab == "voidclothhat") then
		force_state = true
	end
	local equipped = inst.replica.equippable and inst.replica.equippable:IsEquipped()
	if not doer.components.playercontroller.isclientcontrollerattached and (right or doer.components.playercontroller:IsControlPressed(GLOBAL.CONTROL_FORCE_INSPECT)) then
		if equipped then
			if not force_state then
				table.insert(actions, NS_ACTIONS.LUNARSHADOWSTATE)
			end
		else
			table.insert(actions, NS_ACTIONS.LUNARSHADOWSTATE)
		end
	else
		if equipped and not force_state then
			table.insert(actions, NS_ACTIONS.LUNARSHADOWSTATE)
		end
	end
end)

do
	local action = NS_ACTIONS.MIOHEARTCORRUPT
	local bosses = { rocky_boss = true, bat_boss = true, worm_boss_head = true }
	local redirects = { batbosscave = true, worm_boss_dirt = true }

	local OCCUPY_FRAME = 8
	local PERFORM_FRAME = 53

	local corruptions, transmutations

	local function IsReady(doer)
		return doer.prefab == "miotan" and not GLOBAL.IsEntityDeadOrGhost(doer) and doer:HasNightmareHeart()
	end

	local function GetCheapestCost()
		local cheapest = math.huge
		for _, corruption in ipairs(corruptions) do
			cheapest = math.min(cheapest, TUNING[corruption.cost])
		end
		for _, transmutation in pairs(transmutations) do
			cheapest = math.min(cheapest, TUNING[transmutation.cost])
		end
		return cheapest
	end

	local function CanCast(doer)
		return IsReady(doer) and doer:GetNightmare() >= GetCheapestCost()
	end

	-- Vanilla components/corruption.lua:Corruption:CorruptEnt (768999): never checks whether the target is dead or in limbo
	local function CanTarget(target)
		return target:HasTag("nightmarecorruptable") and not target:HasTag("nomagic")
	end

	local organ_names = { "rocky", "bat", "worm" }
	local organs = {}
	for i, name in ipairs(organ_names) do
		organs["atrium_ritual_organ_" .. name] = { name = name, next = "atrium_ritual_organ_" .. organ_names[i % #organ_names + 1] }
	end

	-- Vanilla prefabs/atrium_ritual_organs.lua:SetInRitual (768513): keeps the ritual in the server-only marking field; clients see only the animations
	local ritual_anims = { "_rise", "_rise_idle", "_consume" }

	local function IsInRitual(organ)
		local name = organs[organ.prefab].name
		for _, anim in ipairs(ritual_anims) do
			if organ.AnimState:IsCurrentAnimation(name .. anim) then
				return true
			end
		end
		return false
	end

	local function CanTransmuteOrgan(organ)
		return not IsInRitual(organ)
	end

	local function CanTransmute(item)
		local transmutation = transmutations[item.prefab]
		return transmutation ~= nil and transmutation.test(item)
	end

	local function Collect(test)
		return function(inst, doer, actions, right)
			if right and test(inst) and CanCast(doer) then
				table.insert(actions, action)
			end
		end
	end

	AddComponentAction("SCENE", "lootdropper", Collect(CanTarget))
	AddComponentAction(
		"SCENE",
		"inspectable",
		Collect(function(inst)
			return redirects[inst.prefab] and CanTarget(inst) or CanTransmute(inst)
		end)
	)

	local function HandItemTakesRightClick(doer, target)
		local item = doer.replica.inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
		return item ~= nil and item:IsValid() and #doer.components.playeractionpicker:GetEquippedItemActions(target, item, true) > 0
	end

	-- Vanilla componentactions.lua:inventoryitem (768736): offers carrying a heavy item only on right click unless it has heavylift_lmb
	AddComponentAction("SCENE", "inventoryitem", function(inst, doer, actions, right)
		if not right and inst:HasTag("heavy") and CanTarget(inst) and CanCast(doer) and not HandItemTakesRightClick(doer, inst) then
			table.insert(actions, ACTIONS.PICKUP)
		end
	end)

	-- Vanilla componentactions.lua:AddComponentAction (768513): a mod's second collector for the same action type and component replaces its first
	AddComponentAction("INVENTORY", "inventoryitem", function(inst, doer, actions)
		if can_devour(inst, doer) then
			table.insert(actions, NS_ACTIONS.MIODEVOUR)
		elseif CanTransmute(inst) and CanCast(doer) and doer.replica.inventory:GetActiveItem() ~= inst then
			table.insert(actions, action)
		end
	end)

	-- Vanilla stategraph.lua:StateGraphInstance:GoToState (765779): every transition creates fresh statemem, even when re-entering the same stun.
	local function OwnsStun(mem)
		local boss = mem.boss
		return boss and boss:IsValid() and boss.sg.statemem == mem.stun and not mem.stun.exitstate
	end

	-- Vanilla prefabs/worm_boss.lua:OnRemoveEntity (768999): a dead worm leaves its head behind when its corruption removes it
	local function IsLeftoverHead(boss)
		return boss.worm ~= nil and not boss.worm:IsValid()
	end

	local function IsControlledBoss(boss)
		return boss and boss.sg and boss.sg.statemem.mioheartcorrupt and not IsLeftoverHead(boss)
	end

	function action.IsControlling(target)
		if not target or not target:IsValid() then
			return false
		end
		-- Vanilla prefabs/batbosscave.lua:RedirectStalkerCorruption (765779): resolving a cave spawns a child, unlike the worm's read-only redirect.
		if target.prefab == "batbosscave" then
			return target.components.childspawner:CountChildrenOutside(IsControlledBoss) > 0
		elseif target.prefab == "worm_boss_dirt" and target.RedirectStalkerCorruption then
			return IsControlledBoss(target:RedirectStalkerCorruption())
		end
		return IsControlledBoss(target)
	end

	local function Release(mem)
		if OwnsStun(mem) then
			mem.boss:PushEventImmediate("interruptcorruption")
		end
		mem.boss = nil
		if mem.figure and mem.figure:IsValid() then
			mem.figure:PushEvent("forcechessstruggle", false)
		end
		mem.figure = nil
	end

	local function OwnsBoss(target, boss)
		if target.prefab == "worm_boss_dirt" then
			return target.worm == boss.worm
		end
		return target.components.childspawner.childrenoutside[boss] ~= nil
	end

	local function ResolveBoss(target, inst)
		if not target or not CanTarget(target) or not GLOBAL.IsStalkerCorruptable(target, inst) then
			return
		end
		if redirects[target.prefab] then
			local boss = target:RedirectStalkerCorruption(inst)
			if boss and boss:IsValid() and CanTarget(boss) and GLOBAL.IsStalkerCorruptable(boss, inst) then
				return boss
			end
		elseif bosses[target.prefab] then
			return target
		end
	end

	local function StunBoss(target, inst, mem)
		local boss = ResolveBoss(target, inst)
		if not boss or (boss.sg:HasAnyStateTag("stalkercorruptingstun", "stalkercorrupting") and not IsLeftoverHead(boss)) then
			return false
		end
		boss:PushEventImmediate("stalker_corruption_stun")
		if not boss.sg:HasStateTag("stalkercorruptingstun") then
			return false
		end
		mem.boss = boss
		mem.stun = boss.sg.statemem
		mem.stun.mioheartcorrupt = true
		return true
	end

	-- Vanilla components/corruption.lua:Corruption:OnTargetCorruptable (768513): makes a moon-event figure struggle while the King's Staff casts
	local function Struggle(figure, inst, mem)
		figure:PushEvent("forcechessstruggle", true)
		mem.figure = figure
		return true
	end

	local function StillTargets(target, boss, inst)
		if target == boss then
			return true
		elseif not OwnsBoss(target, boss) then
			return false
		end
		-- Vanilla prefabs/batbosscave.lua:OnSpawnChild (765779): spawning the boss removes nightmarecorruptable from the cave.
		if target.prefab == "batbosscave" then
			return not target:HasTag("nomagic")
		end
		return CanTarget(target) and GLOBAL.IsStalkerCorruptable(target, inst) and target:RedirectStalkerCorruption() == boss
	end

	local function TransmuteOrgan(organ, inst)
		-- Vanilla prefabs/atrium_ritual_organs.lua:Consume (768513): clears marking but keeps the organ until its consume animation ends
		if organ.marking ~= nil or not organ.persists then
			return false
		end
		local replacement = CorruptionUtil.CorruptInto(organ, organs[organ.prefab].next)
		replacement:PushEvent("on_loot_dropped", { dropper = inst })
		return true
	end

	local function Transmutation(cost, test, apply)
		return {
			cost = cost,
			test = test,
			fn = function(act)
				local inst, item = act.doer, act.target or act.invobject
				local inventory = inst.components.inventory
				if not test(item) then
					return false
				end
				if act.invobject then
					if not inventory:CanAccessItem(item) or inventory:GetActiveItem() == item then
						return false
					end
				elseif item.components.inventoryitem:IsHeld() then
					return false
				end
				return apply(item, inst)
			end,
		}
	end

	local function CorruptBoss(act)
		local inst = act.doer
		local mem = inst.sg.statemem
		local boss = mem.boss
		if not OwnsStun(mem) or not CanTarget(boss) or not GLOBAL.IsStalkerCorruptable(boss, inst) or not StillTargets(act.target, boss, inst) then
			return false
		end
		boss:PushEventImmediate("startcorruption")
		if not boss.sg:HasStateTag("stalkercorrupting") then
			return false
		end
		mem.boss = nil
		boss.sg.statemem.mioheartcorrupt = true
		return true
	end

	-- Vanilla components/corruption.lua:Corruption:CorruptEnt (768736): forces the nightmare state for 99999 seconds instead of math.huge
	local NIGHTMARE_DURATION = 99999

	local function Corruption(cost, test, effect, occupy)
		return {
			cost = cost,
			test = test,
			occupy = occupy,
			fn = function(act)
				local target = act.target
				local match = CanTarget(target) and test(target, act.doer)
				return match and effect(target, match)
			end,
		}
	end

	-- Vanilla components/corruption.lua:Corruption:CorruptEnt (768513): picks its effect in this order but never reports which one applies, which Mio's cost needs
	corruptions = {
		{ cost = "KING_CANE_CORRUPT_BLIGHTED_COOLDOWN", test = GLOBAL.IsStalkerCorruptable, occupy = StunBoss, fn = CorruptBoss },
		Corruption("KING_CANE_CORRUPT_NIGHTMARE_COOLDOWN", function(target)
			return target.has_nightmare_state
		end, function(target)
			target:PushEvent("ms_forcenightmarestate", { duration = NIGHTMARE_DURATION })
			return true
		end),
		Corruption("KING_CANE_CORRUPT_FISSURE_COOLDOWN", function(target)
			local manager = GLOBAL.TheWorld.components.shadowthrallmanager
			return manager and manager:IsRegisteredFissure(target) and manager
		end, function(target, manager)
			if not manager:ControlFissure(target) then
				return false
			end
			manager:OnDreadstoneMineCooldown()
			return true
		end),
		Corruption("KING_CANE_CORRUPT_CHESSPIECE_COOLDOWN", function(target)
			return target:HasTag("chess_moonevent")
		end, function(target)
			target:PushEvent("shadowchessroar")
			return true
		end, Struggle),
		Corruption("KING_CANE_CORRUPT_CHESSPIECE_COOLDOWN", function(target)
			return target:HasTag("chess")
		end, function(target)
			target:PushEvent("ms_becomeshadowchess")
			return true
		end),
	}

	transmutations = {
		shadowheart = Transmutation("KING_CANE_CORRUPT_SHADOWHEART_COOLDOWN", function()
			return true
		end, CorruptionUtil.PossessShadowHeart),
	}
	local organ_transmutation = Transmutation("KING_CANE_CORRUPT_BLIGHTED_COOLDOWN", CanTransmuteOrgan, TransmuteOrgan)
	for prefab in pairs(organs) do
		transmutations[prefab] = organ_transmutation
	end

	local function FindCorruption(target, inst)
		local transmutation = transmutations[target.prefab]
		if transmutation then
			return transmutation
		end
		if CanTarget(target) then
			for _, corruption in ipairs(corruptions) do
				if corruption.test(target, inst) then
					return corruption
				end
			end
		end
	end

	local function CanAfford(inst, corruption)
		return IsReady(inst) and inst:GetNightmare() >= TUNING[corruption.cost]
	end

	local function Occupy(inst)
		local mem = inst.sg.statemem
		local act = mem.cast
		if inst.bufferedaction ~= act or not act:IsValid() then
			return
		end
		local target = act.target or act.invobject
		local corruption = FindCorruption(target, inst)
		if not corruption or not CanAfford(inst, corruption) or (corruption.occupy and not corruption.occupy(target, inst, mem)) then
			inst:PushEvent("actionfailed", { action = act })
			inst.sg:GoToState("idle")
			return
		end
		mem.corruption = corruption
		if corruption.occupy then
			mem.release = function()
				Release(mem)
			end
			act:AddFailAction(mem.release)
			inst:ListenForEvent("onremove", mem.release)
			inst:ListenForEvent("enterlimbo", mem.release)
		end
	end

	function action.fn(act)
		local inst = act.doer
		local mem = inst.sg.statemem
		local corruption = mem.corruption
		if mem.cast ~= act or not corruption or not IsReady(inst) or not corruption.fn(act) then
			return false
		end
		inst:ChangeNightmare(-TUNING[corruption.cost])
		return true
	end

	local function EnableControl(inst)
		if inst.components.playercontroller then
			inst.components.playercontroller:Enable(true)
		end
	end

	-- Vanilla stategraphs/SGwilson.lua:mermbuffcastspell (768513): use shadow FX without an item and the King's Staff's 8/53/69 frame timing.
	local cast = State({
		name = "mioheartcorrupt",
		tags = { "doing", "busy", "canrotate" },
		onenter = function(inst)
			inst.sg.statemem.cast = inst.bufferedaction
			if inst.components.playercontroller then
				inst.components.playercontroller:Enable(false)
			end
			inst.components.locomotor:Stop()
			inst.AnimState:PlayAnimation("cointoss_pre")
			inst.AnimState:PushAnimation("cointoss", false)
			inst.SoundEmitter:KillSound("mermcastspellsound")
			inst.SoundEmitter:PlaySound("meta4/casting/shadow", "mermcastspellsound")
		end,
		timeline = {
			FrameEvent(7, function(inst)
				local fx = GLOBAL.SpawnPrefab(inst.components.rider:IsRiding() and "horrorfuel_castfx_mount" or "horrorfuel_castfx")
				fx.entity:SetParent(inst.entity)
				inst.sg.statemem.spellfx = fx
			end),
			FrameEvent(OCCUPY_FRAME, Occupy),
			FrameEvent(15, function(inst)
				local light = GLOBAL.SpawnPrefab("staff_castinglight")
				light.Transform:SetPosition(inst.Transform:GetWorldPosition())
				light:SetUp({ 102 / 255, 16 / 255, 16 / 255 }, 1.2, 0.33)
				inst.sg.statemem.spelllight = light
			end),
			FrameEvent(PERFORM_FRAME, function(inst)
				if inst.bufferedaction == inst.sg.statemem.cast then
					inst:PerformBufferedAction()
				end
			end),
			FrameEvent(69, function(inst)
				inst.sg:RemoveStateTag("busy")
				EnableControl(inst)
			end),
		},
		events = {
			GLOBAL.EventHandler("animqueueover", function(inst)
				if inst.AnimState:AnimDone() then
					inst.sg:GoToState("idle")
				end
			end),
		},
		onexit = function(inst)
			EnableControl(inst)
			local mem = inst.sg.statemem
			if mem.release then
				inst:RemoveEventCallback("onremove", mem.release)
				inst:RemoveEventCallback("enterlimbo", mem.release)
				Release(mem)
			end
			if mem.cast == inst.bufferedaction then
				inst:ClearBufferedAction()
			end
			if mem.spellfx and mem.spellfx:IsValid() then
				mem.spellfx:Remove()
			end
			if mem.spelllight and mem.spelllight:IsValid() then
				mem.spelllight:Remove()
			end
			if inst.sg:HasStateTag("busy") then
				inst.SoundEmitter:KillSound("mermcastspellsound")
			end
		end,
	})

	-- Vanilla stategraphs/SGwilson_client.lua:mermbuffcastspell (768513): match the dedicated server state for staffless corruption.
	local preview = State({
		name = cast.name,
		tags = { "doing", "busy", "canrotate" },
		server_states = { cast.name },
		onenter = function(inst)
			inst.components.locomotor:Stop()
			inst.AnimState:PlayAnimation("cointoss_pre")
			inst.AnimState:PushAnimation("cointoss_lag", false)
			inst:PerformPreviewBufferedAction()
			inst.sg:SetTimeout(2)
		end,
		onupdate = function(inst)
			if inst.sg:ServerStateMatches() then
				if inst.entity:FlattenMovementPrediction() then
					inst.sg:GoToState("idle", "noanim")
				end
			elseif inst.bufferedaction == nil then
				inst.sg:GoToState("idle")
			end
		end,
		ontimeout = function(inst)
			inst:ClearBufferedAction()
			inst.sg:GoToState("idle")
		end,
	})

	AddStategraphState("wilson", cast)
	AddStategraphState("wilson_client", preview)
	AddStategraphActionHandler("wilson", ActionHandler(action, cast.name, CanCast))
	AddStategraphActionHandler("wilson_client", ActionHandler(action, preview.name, CanCast))
end

local lunarshadow_state = State({
	name = "dostatebuild",

	onenter = function(inst)
		inst.sg:GoToState("dolongaction", 2)
	end,
})

for _, sg in ipairs({ "wilson", "wilson_client" }) do
	AddStategraphState(sg, lunarshadow_state)

	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.MIOFUEL, "doshortaction"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.MIOCORRUPT, "dolongaction"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.MIOPURIFY, "dolongaction"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.MIODEVOUR, "eat"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.MIOEATFUEL, "quickeat"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.GEMTRADE, "doshortaction"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.FUELPOCKETWATCH, "pocketwatch_warpback_pre"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.MUTATETOTEM, "doshortaction"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.TOGGLETOTEM, "doshortaction"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.LUNARSHADOWCHARGE, "doshortaction"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.LUNARSHADOWSTATE, "dostatebuild"))
	AddStategraphActionHandler(sg, ActionHandler(NS_ACTIONS.SPICE, "dolongaction"))
end

--------------------------------------------------------------------------------

-- right click to set battery --
local function set_reloaditem_battery(inst)
	inst:AddTag("reloaditem_lunarshadow")
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	inst:AddComponent("reloaditem")
	inst:AddComponent("lunarshadowbattery")
end

for prefab in pairs(TUNING.LUNARSHADOW.BATTERIES) do
	AddPrefabPostInit(prefab, set_reloaditem_battery)
end
