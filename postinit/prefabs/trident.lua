local Attack = require("nightstories/attackcontext")

-- Vanilla prefabs/trident.lua:create_water_explosion (770015): the spell calls GetAttacked separately for each victim.
AddPrefabPostInit("trident", function(inst)
	if GLOBAL.TheWorld.ismastersim then
		local caster = inst.components.spellcaster
		caster:SetSpellFn(Attack.Batch(caster.spell))
	end
end)
