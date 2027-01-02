local function target_testfn(target)
	if not target then
		return
	end
	if (not TheNet:GetPVPEnabled()) and target:HasTag("player") then
		return
	end
	return target:IsValid()
		and (target.components.health == nil or not target.components.health:IsDead())
		and (target:HasTag("spiderden") or target:HasTag("wooden") or not target:HasTag("structure"))
		and not target:HasTag("wall")
end

local BLACKHOLE_EXCLUDE_TAGS = { "INLIMBO", "NOCLICK", "catchable", "fire", "minesprung", "mineactive", "smallcreature" }
local function CanCastBlackholeStaff(doer, target)
	return target == nil or target == doer or (target:HasTag("_inventoryitem") and not target:HasAnyTag(BLACKHOLE_EXCLUDE_TAGS))
end

local function IsTwinHauntBlocked(doer, target)
	return target:HasTag("nightmare_twins") and not (doer.prefab == "dummy" and doer:HasTag("playerghost") and not IsEntityDeadOrGhost(target) and not target:HasTag("reviving"))
end

local attack_source

local function restore_attack_source(previous, ...)
	attack_source = previous
	return ...
end

local function with_attack_source(source, fn, ...)
	local previous = attack_source
	attack_source = source
	return restore_attack_source(previous, fn(...))
end

local function is_attack_source(attacker)
	return attacker ~= nil and attack_source == attacker
end

return {
	TargetTestFn = target_testfn,
	CanCastBlackholeStaff = CanCastBlackholeStaff,
	IsTwinHauntBlocked = IsTwinHauntBlocked,
	WithAttackSource = with_attack_source,
	IsAttackSource = is_attack_source,
}
