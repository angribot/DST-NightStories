local AddPrefabPostInit = AddPrefabPostInit
GLOBAL.setfenv(1, GLOBAL)

local function DropGlashTarget(target, ...)
	if target ~= nil and target:HasDebuff("buff_glash") then
		return nil
	end
	return target, ...
end

-- Vanilla prefabs/gestalt_guard_evolved.lua:Retarget (765779): picks targets without IsEntityGestaltProtected
AddPrefabPostInit("gestalt_guard_evolved", function(inst)
	if not TheWorld.ismastersim then
		return
	end

	local combat = inst.components.combat
	local retarget = combat.targetfn
	combat:SetRetargetFunction(combat.retargetperiod, function(_inst)
		return DropGlashTarget(retarget(_inst))
	end)
end)
