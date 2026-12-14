GLOBAL.setfenv(1, GLOBAL)

local is_entity_gestalt_protected = IsEntityGestaltProtected
function IsEntityGestaltProtected(inst, ...)
	return is_entity_gestalt_protected(inst, ...) or inst:HasDebuff("buff_glash") or (inst.crystalalignment or 0) >= TUNING.CIVI_PROTECTION_THRESHOLD
end
