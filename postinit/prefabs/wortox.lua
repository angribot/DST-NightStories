local Attack = require("nightstories/attackcontext")

-- Vanilla prefabs/wortox.lua:DoExplosion_decoy (770015): defaultdamage holds the explosion damage before victim resistance.
local function explosion_damage(inst)
	return inst.components.combat.defaultdamage
end

-- Vanilla prefabs/wortox.lua:DoThorns_decoy (770015): only Covetous Collector writes the scaled thorns damage to combat.
local function thorns_damage(inst, owner)
	local damage = inst.components.combat.defaultdamage
	if owner.components.skilltreeupdater and owner.components.skilltreeupdater:IsActivated("wortox_souljar_3") then
		return damage
	end
	return damage * TUNING.SKILLS.WORTOX.SOULDECOY_THORNS_DAMAGE_MULT
end

AddPrefabPostInit("wortox_decoy", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		inst.DoThorns = Attack.SoulBatch(inst.DoThorns, thorns_damage)
		inst.DoExplosion = Attack.SoulBatch(inst.DoExplosion, explosion_damage)
	end
end)
