local Attack = require("nightstories/attackcontext")
local UpvalueUtil = require("glassicapi/upvalue")

local function patch(state, path, wrap)
	for _, event in ipairs(state.timeline) do
		local fn = UpvalueUtil.GetUpvalue(event.fn, path)
		if fn ~= nil then
			UpvalueUtil.SetUpvalue(event.fn, path, wrap(fn))
			return
		end
	end
	devassert(false, "Could not find " .. path)
end

AddStategraphPostInit("deerclops", function(sg)
	-- Vanilla stategraphs/SGdeerclops.lua:SpawnIceFx (770015): delayed spikes share a target list across the attack.
	patch(sg.states.attack, "SpawnIceFx.DoSpawnIceSpike.DoIceSpikeAOE", function(hit)
		return function(inst, target, x, z, data)
			return Attack.RunShared(data.targets, hit, inst, target, x, z, data)
		end
	end)
	-- Vanilla stategraphs/SGdeerclops.lua:icelance (770015): three consecutive frames call the same area function.
	patch(sg.states.icelance, "DoIceLanceAOE", function(hit)
		return function(inst, pt, targets)
			return Attack.RunShared(targets, hit, inst, pt, targets)
		end
	end)
end)
