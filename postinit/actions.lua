local ACTIONS = GLOBAL.ACTIONS
local EQUIPSLOTS = GLOBAL.EQUIPSLOTS
local STRINGS = GLOBAL.STRINGS

local Utils = require("nightstories/utils")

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
		-- Too Strong Fixed main/modules/blink_map.lua:ACTIONS.BLINK_MAP.stroverridefn (3c8f5c8): shows one use for a corrupted King's Staff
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
	-- Vanilla actions.lua:ACTIONS.CHANGE_TACKLE.strfn (770015): labels any reloaditem_ammo item as ammo, whatever the hands hold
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

local haunt_fn = ACTIONS.HAUNT.fn
ACTIONS.HAUNT.fn = function(act, ...)
	if act.target ~= nil and Utils.IsTwinHauntBlocked(act.doer, act.target) then
		return
	end
	return haunt_fn(act, ...)
end
