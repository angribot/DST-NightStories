local Attack = require("nightstories/attackcontext")
local AOE = require("aoeutil")

local function wrap(fn)
	return function(inst, params, tags, targets, repeatdelay, ...)
		local key = repeatdelay == nil and targets or nil
		return Attack.RunShared(key, fn, inst, params, tags, targets, repeatdelay, ...)
	end
end

AOE.Attack = wrap(AOE.Attack)
AOE.AttackAndDig = wrap(AOE.AttackAndDig)
