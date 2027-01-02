local Chain = require("nightstories/horrorchainutil")
local Impact = require("nightstories/chainimpact")
local PENDING, UNMARKED = {}, {}
local current

local function finish(previous, ok, ...)
	current = previous
	if not ok then
		error((...), 0)
	end
	return ...
end

local function run(frame, fn, ...)
	local previous = current
	current = frame
	return finish(previous, pcall(fn, ...))
end

local function new_batch(hits)
	return { batch = true, hits = hits or {} }
end

local function batch(fn, raw_effect)
	return function(...)
		local frame = new_batch()
		frame.raw_effect = raw_effect
		return run(frame, fn, ...)
	end
end

local function bind_effect(inst, raw_effect)
	if TheWorld.ismastersim then
		local looper = inst.components.updatelooper
		local frame = new_batch()
		frame.source = inst
		frame.raw_effect = raw_effect
		local update = looper.OnUpdate
		function looper:OnUpdate(...)
			return run(frame, update, self, ...)
		end
	end
end

local shared_hits = setmetatable({}, { __mode = "k" })

local function run_shared(key, fn, ...)
	local hits = key ~= nil and shared_hits[key] or nil
	if hits == nil then
		hits = {}
		if key ~= nil then
			shared_hits[key] = hits
		end
	end
	return run(new_batch(hits), fn, ...)
end

local function is_primary(attacker, target)
	return current ~= nil and current.primary == attacker and current.target == target
end

local function is_alive(inst)
	return inst:IsValid() and not inst:IsInLimbo() and not (inst.components.health ~= nil and inst.components.health:IsDead())
end

local function deliver(frame, member)
	local attacker = frame.attacker
	if not is_alive(member) or member.components.combat == nil or (attacker ~= nil and not attacker:IsValid()) then
		return
	end
	if frame.aura and member:HasTag("noauradamage") then
		return
	end
	if frame.blast then
		attacker = nil
	end
	if member.components.combat:CanBeAttacked(attacker) then
		local primary = frame.combat ~= nil and attacker or nil
		run({ replay = true, primary = primary, target = member, hits = frame.hits }, frame.deliver, frame, member)
	end
end

local function finish_hit(frame, group, ...)
	if group ~= nil then
		for _, member in ipairs(group) do
			if frame.hits[member] == PENDING then
				frame.hits[member] = true
				deliver(frame, member)
			end
		end
	end
	return ...
end

-- Vanilla stategraphs/SGbearger.lua:DoArcAttack (770015): repeated range-free DoAttack calls have no explicit batch argument.
local sweep_tick, sweeps
local function sweep_hits(key)
	local tick = GetTick()
	if sweep_tick ~= tick then
		sweep_tick, sweeps = tick, {}
	end
	sweeps[key] = sweeps[key] or {}
	return sweeps[key]
end

local function reserved(hits, target)
	return hits[target] ~= nil and hits[target] ~= UNMARKED
end

local function receive(original, victim, attacker, damage, weapon, stimuli, spdamage, from_doattack, ...)
	local frame = current
	local target = victim.inst
	if frame ~= nil and victim.redirected_from ~= nil and victim.redirected_from == frame.target then
		if frame.hits[target] == true then
			return false
		end
		frame.hits[target] = true
		return run({ target = target, hits = frame.hits }, original, victim, attacker, damage, weapon, stimuli, spdamage, from_doattack, ...)
	end
	if from_doattack then
		if frame == nil or frame.attacker ~= attacker or frame.deliver == nil or (frame.victim ~= nil and frame.victim ~= target) then
			return original(victim, attacker, damage, weapon, stimuli, spdamage, from_doattack, ...)
		end
	elseif frame == nil then
		-- Vanilla prefabs/mushroombomb.lua:Explode (770015): one non-combat source calls GetAttacked separately for every victim.
		local hits = attacker ~= nil and attacker.components.combat == nil and sweep_hits(attacker) or {}
		frame = { attacker = attacker, hits = hits }
	elseif frame.batch then
		frame = { attacker = attacker, hits = frame.hits, get_soul_damage = frame.get_soul_damage, source = frame.source, raw_effect = frame.raw_effect }
	else
		return original(victim, attacker, damage, weapon, stimuli, spdamage, from_doattack, ...)
	end
	local hits = frame.hits
	if reserved(hits, target) then
		return false
	end
	local group
	if not hits[target] and target.components.horrorchain ~= nil and is_alive(target) then
		hits[target] = true
		group = Chain.ReserveGroup(target, hits, PENDING)
	else
		hits[target] = UNMARKED
	end
	if group ~= nil then
		frame.weapon = weapon
		if frame.raw_effect ~= nil then
			frame.deliver = frame.raw_effect
			frame.damage, frame.spdamage = damage, shallowcopy(spdamage)
		elseif not from_doattack then
			Impact.CaptureRaw(frame, attacker, damage, stimuli, spdamage)
		end
	end
	local primary = from_doattack and attacker or nil
	local hit = { primary = primary, target = target, hits = hits }
	return finish_hit(frame, group, run(hit, original, victim, attacker, damage, weapon, stimuli, spdamage, from_doattack, ...))
end

local function do_attack(original, combat, target, weapon, projectile, stimuli, instancemult, ...)
	local attacker = combat.inst
	target = target or combat.target
	local parent = current
	local hits
	if parent ~= nil and parent.batch then
		hits = parent.hits
	elseif parent == nil and combat.ignorehitrange and projectile == nil then
		hits = sweep_hits(weapon or combat:GetWeapon() or attacker)
	else
		hits = {}
	end
	if target ~= nil and reserved(hits, target) then
		return
	end
	local frame = {
		combat = combat,
		attacker = attacker,
		victim = target,
		projectile = projectile,
		stimuli = stimuli,
		instancemult = instancemult,
		moose_smash = parent ~= nil and parent.moose == attacker,
		hits = hits,
	}
	if
		(parent == nil or parent.batch or parent.target == attacker)
		and attacker.prefab ~= "alterguardianhat_projectile"
		and not (weapon and weapon.prefab == "alterguardianhat")
	then
		frame.deliver = Impact.Strike
	end
	return run(frame, original, combat, target, weapon, projectile, stimuli, instancemult, ...)
end

local function finish_area(frame, count, ...)
	return count + frame.skipped, ...
end

local function do_area_attack(original, combat, target, range, weapon, validfn, stimuli, excludetags, onlyontarget, ...)
	local parent = current
	if parent ~= nil and parent.replay and parent.primary == combat.inst then
		return 0
	end
	if parent ~= nil and not parent.batch and not parent.aura and parent.combat ~= combat then
		parent = nil
	end
	-- Vanilla prefabs/voidcloth_scythe.lua:DoShadowAoE (770015): an empty splash grants a separate bonus hit on the original target.
	if onlyontarget and parent ~= nil and parent.victim == target then
		local bonus = { primary = combat.inst, target = target, hits = {} }
		return run(bonus, original, combat, target, range, weapon, validfn, stimuli, excludetags, onlyontarget, ...)
	end
	local hits = parent ~= nil and parent.hits or {}
	local frame = {
		combat = combat,
		attacker = combat.inst,
		hits = hits,
		stimuli = stimuli,
		aura = parent ~= nil and parent.aura,
		deliver = Impact.Area,
		skipped = 0,
	}
	local function select_member(member, attacker)
		if reserved(hits, member) then
			local test = weapon ~= nil and weapon.chainareatest or validfn
			if test == nil or test(member, attacker) then
				frame.skipped = frame.skipped + 1
			end
			return false
		end
		return validfn == nil or validfn(member, attacker)
	end
	return finish_area(frame, run(frame, original, combat, target, range, weapon, select_member, stimuli, excludetags, onlyontarget, ...))
end

local function run_aura(fn, ...)
	return run({ aura = true, hits = {} }, fn, ...)
end

local function run_moose(fn, inst, ...)
	local frame = new_batch()
	frame.moose = inst
	return run(frame, fn, inst, ...)
end

local function soul_batch(fn, get_damage)
	return function(inst, ...)
		local frame = new_batch()
		frame.get_soul_damage = get_damage
		frame.source = inst
		return run(frame, fn, inst, ...)
	end
end

local function already_hit(target)
	return current ~= nil and current.batch and current.hits[target] == true
end

return {
	Batch = batch,
	BindEffect = bind_effect,
	RunShared = run_shared,
	RunAura = run_aura,
	RunMoose = run_moose,
	SoulBatch = soul_batch,
	AlreadyHit = already_hit,
	IsPrimary = is_primary,
	DoAttack = do_attack,
	DoAreaAttack = do_area_attack,
	Receive = receive,
}
