local AddPrefabPostInit = AddPrefabPostInit
GLOBAL.setfenv(1, GLOBAL)

local Feedback = require("nightstories/dummyhealthfeedback")
AddPrefabPostInit("player_classified", Feedback.InitializeClassified)

local PULSE_UP, PULSE_DOWN = 1, 2

local function pulse_nightmare(inst, pulse)
	local direction = pulse > 0 and PULSE_UP or PULSE_DOWN
	inst.nightmarepulse:set_local(direction)
	inst.nightmarepulse:set(direction)
end

local function on_nightmare_dirty(inst)
	local pulse = inst.nightmarepulse:value()
	inst.nightmarepulse:set_local(0)
	if inst._parent ~= nil then
		inst._parent:PushEvent("nightmaredirty", { pulse = pulse == PULSE_UP and 1 or pulse == PULSE_DOWN and -1 or nil })
	end
end

local function register_nightmare_listener(inst)
	inst.nightmarepulse:set_local(0)
	inst:ListenForEvent("nightmaredirty", on_nightmare_dirty)
	if inst._parent ~= nil and inst._parent.prefab == "miotan" then
		inst._parent:PushEvent("nightmaredirty")
	end
end

AddPrefabPostInit("player_classified", function(inst)
	inst.nightmare = net_ushortint(inst.GUID, "miotan.nightmare", "nightmaredirty")
	inst.underqueentorch = net_bool(inst.GUID, "miotan.underqueentorch", "nightmaredirty")
	inst.nightmareheart = net_bool(inst.GUID, "miotan.nightmareheart", "nightmaredirty")
	inst.nightmarepulse = net_tinybyte(inst.GUID, "miotan.nightmarepulse", "nightmaredirty")
	if TheWorld.ismastersim then
		inst.PulseNightmare = pulse_nightmare
	else
		inst:DoStaticTaskInTime(0, register_nightmare_listener)
	end
end)
