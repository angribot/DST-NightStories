local UpvalueUtil = require("glassicapi/upvalue")

-- Vanilla prefabs/voidcloth_scythe.lua:ShadowAoEValidFn (770015): counting an overlapping hit must not emit another spark.
local function has_splash_target(target, attacker)
	return not attacker.components.combat:IsAlly(target)
end

AddPrefabPostInit("voidcloth_scythe", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		local spark = devassert(UpvalueUtil.GetUpvalue(inst.components.weapon.onattack, "TryToSparkOn"), "Could not find Shadow Reaper sparks")
		inst.chainareatest = has_splash_target
		-- Vanilla prefabs/voidcloth_scythe.lua:OnAttack (770015): only the original hit should spend a Soul Hop and start a splash.
		inst.onchainhit = function(_, attacker, target)
			if spark then
				spark(target, attacker)
			end
		end
	end
end)
