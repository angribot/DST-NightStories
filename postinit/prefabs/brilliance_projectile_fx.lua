local AddPrefabPostInit = AddPrefabPostInit
local devassert = devassert
local UpvalueUtil = GlassicAPI.UpvalueUtil
GLOBAL.setfenv(1, GLOBAL)

local patched = false

local function IsShadowSubmissiveTo(target, attacker)
	-- Vanilla components/playercontroller.lua:ValidateAttackTarget (768736): skips shadowsubmissive targets whose HostileToPlayerTest fails
	return target.HostileToPlayerTest ~= nil and target.components.shadowsubmissive ~= nil and not target:HostileToPlayerTest(attacker)
end

local function WrapTryBounce(trybounce)
	return function(inst, x, z, attacker, target, ...)
		local combat = attacker.components.combat
		if combat == nil or not attacker:IsValid() or attacker.prefab ~= "civi" or not attacker:HasTag("inherentshadowdominance") then
			return trybounce(inst, x, z, attacker, target, ...)
		end
		-- Vanilla prefabs/brilliance_projectile_fx.lua:TryBounce (768736): picks the next target only from those the attacker's combat:CanTarget accepts
		local own = rawget(combat, "CanTarget")
		local cantarget = combat.CanTarget
		combat.CanTarget = function(self, v, ...)
			return cantarget(self, v, ...) and not IsShadowSubmissiveTo(v, attacker)
		end
		trybounce(inst, x, z, attacker, target, ...)
		combat.CanTarget = own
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
