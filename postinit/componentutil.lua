local is_entity_gestalt_protected = GLOBAL.IsEntityGestaltProtected
function GLOBAL.IsEntityGestaltProtected(inst, ...)
	return is_entity_gestalt_protected(inst, ...) or inst:HasDebuff("buff_glash") or (inst.crystalalignment or 0) >= TUNING.CIVI_PROTECTION_THRESHOLD
end
