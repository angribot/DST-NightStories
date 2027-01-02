local Attack = require("nightstories/attackcontext")

-- Vanilla stategraphs/SGabigail.lua:dash_attack_onupdate (770015): start the hit cooldown before applying the area effect to a linked victim.
local function dash_hit(frame, member)
	local inst = frame.attacker
	local times = inst.sg.mem.aoe_attack_times
	if times == nil or member:HasTag("noauradamage") or member:HasTag("ghost") or member.components.minigame_participator ~= nil then
		return
	end
	times[member] = TUNING.WENDYSKILL_DASHATTACK_HITRATE
	inst:PushEvent("onareaattackother", { target = member })
	local combat = inst.components.combat
	local damage, spdamage = combat:CalcDamage(member, nil, combat.areahitdamagepercent)
	member.components.combat:GetAttacked(inst, damage, nil, nil, spdamage)
end

-- Vanilla stategraphs/SGabigail.lua:dash_attack_onupdate (770015): the loop decrements only nearby timers, even for peers hit earlier this update.
local function finish_update(inst, ...)
	local times = inst.sg.mem.aoe_attack_times
	if times ~= nil then
		for member in pairs(times) do
			if Attack.AlreadyHit(member) then
				times[member] = TUNING.WENDYSKILL_DASHATTACK_HITRATE
			end
		end
	end
	return ...
end

AddStategraphPostInit("abigail", function(sg)
	for _, name in ipairs({ "abigail_attack_start", "abigail_attack_loop" }) do
		local state = sg.states[name]
		local update = state.onupdate
		state.onupdate = Attack.Batch(function(inst, ...)
			return finish_update(inst, update(inst, ...))
		end, dash_hit)
	end
end)
