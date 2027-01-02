local Attack = require("nightstories/attackcontext")

-- Vanilla stategraphs/SGabigail.lua:dash_attack_onupdate (770015): start the hit cooldown before applying the area effect to a linked victim.
local function dash_hit(frame, member)
	local inst = frame.attacker
	local times = inst.sg.mem.aoe_attack_times
	if member:HasTag("noauradamage") or member:HasTag("ghost") or (times and times[member] and times[member] > 0) then
		return
	end
	if times ~= nil then
		times[member] = TUNING.WENDYSKILL_DASHATTACK_HITRATE
	end
	inst:PushEvent("onareaattackother", { target = member })
	local combat = inst.components.combat
	local damage, spdamage = combat:CalcDamage(member, nil, combat.areahitdamagepercent)
	member.components.combat:GetAttacked(inst, damage, nil, nil, spdamage)
end

AddStategraphPostInit("abigail", function(sg)
	for _, name in ipairs({ "abigail_attack_start", "abigail_attack_loop" }) do
		local state = sg.states[name]
		state.onupdate = Attack.Batch(state.onupdate, dash_hit)
	end
end)
