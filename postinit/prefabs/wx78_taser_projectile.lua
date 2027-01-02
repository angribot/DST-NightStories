local Attack = require("nightstories/attackcontext")
local Impact = require("nightstories/chainimpact")

-- Vanilla prefabs/wx78_taser_projectile.lua:OnUpdate (770015): recalculate wetness and reserve the shock event before the expanding field reaches this victim.
local function shock(frame, member)
	local inst = frame.source
	inst.targets[member] = true
	local damage = inst.damage * Impact.ElectricMultiplier(member, nil, "electric")
	member.components.combat:GetAttacked(frame.attacker, damage, nil, "electric", GLOBAL.shallowcopy(frame.spdamage))
	member:PushEventImmediate("electrocute", { attacker = inst.owner ~= nil and frame.attacker or nil, stimuli = "electric", noresist = true })
end

AddPrefabPostInit("wx78_taser_projectile_fx", function(inst)
	Attack.BindEffect(inst, shock)
end)
