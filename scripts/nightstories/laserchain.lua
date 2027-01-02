local Attack = require("nightstories/attackcontext")
local UpvalueUtil = require("glassicapi/upvalue")

return function(devassert)
	local patched = false
	return function(inst)
		if not TheWorld.ismastersim or patched then
			return
		end
		patched = true
		local damage = devassert(UpvalueUtil.GetUpvalue(inst.Trigger, "DoDamage"), "Could not find laser damage")
		if damage then
			UpvalueUtil.SetUpvalue(inst.Trigger, "DoDamage", function(laser, targets, ...)
				return Attack.RunShared(targets, damage, laser, targets, ...)
			end)
		end
	end
end
