local Attack = require("nightstories/attackcontext")

-- Vanilla prefabs/wortox_soul_spawn.lua:SoulSpearTick (770015): recover pre-resistance damage even when the first target resists the entire hit.
local function spear_damage(_, owner)
	local tuning = TUNING.SKILLS.WORTOX
	local damage = tuning.SOUL_SPEAR_DAMAGE
	if owner.components.skilltreeupdater and owner.components.skilltreeupdater:IsActivated("wortox_souljar_3") then
		local fraction = math.min(owner.soulcount or 0, tuning.SOUL_DAMAGE_MAX_SOULS) / tuning.SOUL_DAMAGE_MAX_SOULS
		damage = damage * (1 + (tuning.SOUL_DAMAGE_SOULS_BONUS_MULT - 1) * fraction)
	end
	return damage
end

AddPrefabPostInit("wortox_soul_spawn", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		inst.SoulSpearTick = Attack.SoulBatch(inst.SoulSpearTick, spear_damage)
	end
end)
