local AddPrefabPostInit = AddPrefabPostInit
local devassert = devassert
local UpvalueUtil = GlassicAPI.UpvalueUtil
GLOBAL.setfenv(1, GLOBAL)

local patched = false

local function IsShadowSubmissiveTo(target, attacker)
	-- Vanilla prefabs/willow_flame_fx.lua:settarget (768736): mimics player attack targeting by skipping shadowsubmissive targets whose HostileToPlayerTest fails
	return target.HostileToPlayerTest ~= nil and target.components.shadowsubmissive ~= nil and not target:HostileToPlayerTest(attacker)
end

local function WrapTryBounce(trybounce)
	return function(inst, x, z, attacker, target)
		local combat = attacker.components.combat
		if combat == nil or not attacker:IsValid() or attacker.prefab ~= "civi" or not attacker:HasTag("inherentshadowdominance") then
			trybounce(inst, x, z, attacker, target)
			return
		end
		-- Vanilla prefabs/brilliance_projectile_fx.lua:TryBounce (768736): picks the next target only from those the attacker's combat:CanTarget accepts
		local instance_can_target = rawget(combat, "CanTarget")
		local can_target = combat.CanTarget
		combat.CanTarget = function(self, v)
			return can_target(self, v) and not IsShadowSubmissiveTo(v, attacker)
		end
		trybounce(inst, x, z, attacker, target)
		combat.CanTarget = instance_can_target
	end
end

AddPrefabPostInit("brilliance_projectile_fx", function(inst)
	if not TheWorld.ismastersim or patched then
		return
	end
	patched = true

	local onhit = inst.components.projectile.onhit
	local trybounce = devassert(UpvalueUtil.GetUpvalue(onhit, "TryBounce"), "Could not find TryBounce")
	if trybounce then
		UpvalueUtil.SetUpvalue(onhit, "TryBounce", WrapTryBounce(trybounce))
	end
end)
