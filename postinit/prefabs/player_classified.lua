local Feedback = require("nightstories/dummyhealthfeedback")
AddPrefabPostInit("player_classified", Feedback.InitializeClassified)

local function pulse_nightmare(inst, pulse)
	inst.nightmarepulse:set_local(pulse)
	inst.nightmarepulse:set(pulse)
end

local function on_nightmare_dirty(inst)
	local pulse = inst.nightmarepulse:value()
	inst.nightmarepulse:set_local(0)
	if inst._parent ~= nil then
		inst._parent:PushEvent("nightmaredirty", { pulse = pulse })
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
	inst.nightmare = GLOBAL.net_ushortint(inst.GUID, "miotan.nightmare", "nightmaredirty")
	inst.underqueentorch = GLOBAL.net_bool(inst.GUID, "miotan.underqueentorch", "nightmaredirty")
	inst.nightmareheart = GLOBAL.net_bool(inst.GUID, "miotan.nightmareheart", "nightmaredirty")
	inst.nightmarepulse = GLOBAL.net_tinybyte(inst.GUID, "miotan.nightmarepulse", "nightmaredirty")
	if GLOBAL.TheWorld.ismastersim then
		inst.PulseNightmare = pulse_nightmare
	else
		inst:DoStaticTaskInTime(0, register_nightmare_listener)
	end
end)
