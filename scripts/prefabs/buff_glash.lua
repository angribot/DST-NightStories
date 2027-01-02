local SpDamageUtil = require("components/spdamageutil")
local Utils = require("nightstories/utils")

-------------------------------------------------------------------------
-------------------------- moonlight functions --------------------------
-------------------------------------------------------------------------

local TARGET_NOT_TAGS = { "balloon", "smashable", "deck_of_cards" }

local function owner_testfn(owner)
	return owner ~= nil and (owner.components.health == nil or not owner.components.health:IsDead())
end

local function get_glash(attacker, glash_prefab, enhanced)
	local tick = GetTick()
	local cache = attacker._ns_glash_cache
	if cache == nil or cache.tick ~= tick then
		cache = { tick = tick, weapons = {} }
		attacker._ns_glash_cache = cache
	end
	local weapons = cache.weapons[glash_prefab]
	if weapons == nil then
		weapons = {}
		cache.weapons[glash_prefab] = weapons
	end
	local key = enhanced == true and "enhanced" or "normal"
	local cached = weapons[key]
	-- Never reuse a glash mid-attack, e.g. from nested damage callbacks.
	if cached ~= nil and cached:IsValid() and not cached._ns_in_attack then
		return cached
	end

	local glash = SpawnPrefab(glash_prefab)
	if glash.SetEnhanced ~= nil then
		glash:SetEnhanced(enhanced)
	end
	glash.entity:SetParent(attacker.entity)
	weapons[key] = glash
	return glash
end

local function get_damagemultiplier(attacker)
	local combat = attacker.components.combat
	local mult = math.max(1, combat.damagemultiplier or 1)
	local mightiness = attacker.components.mightiness
	if mightiness ~= nil and mightiness:IsWimpy() then
		-- Vanilla components/mightiness.lua:Mightiness:BecomeState (768999): stores the wimpy multiplier under its owner with the default key
		mult = mult / combat.externaldamagemultipliers:CalculateModifierFromSource(attacker, "key")
	end
	return mult
end

local function get_lunarseed_bonus(attacker)
	local inventory = attacker.components.inventory
	local hat = inventory and inventory:GetEquippedItem(EQUIPSLOTS.HEAD)
	-- Vanilla prefabs/hats.lua:alterguardianhat_updatelight (768999): sets the Gestalts' bonus damage from the slots holding Celestial Jewels
	return hat and hat.prefab == "alterguardianhat" and hat._is_active and hat.lunarseedbonusbasephysicaldamage or 0
end

local function hit_with_glash(attacker, target, glash)
	local combat = attacker.components.combat
	glash.components.planardamage:AddBonus(glash, get_lunarseed_bonus(attacker), "lunarseeds")
	combat.damagemultiplier = get_damagemultiplier(attacker)
	-- Vanilla components/combat.lua:Combat:DoAttack (770015): electric damage scales with wetness before CalcDamage.
	local stimuli = attacker.components.electricattacks ~= nil and "electric" or nil
	local mult = 1
	if stimuli ~= nil and not IsEntityElectricImmune(target) then
		mult = TUNING.ELECTRIC_DAMAGE_MULT + TUNING.ELECTRIC_WET_DAMAGE_MULT * target:GetWetMultiplier()
	end
	local damage, spdamage = combat:CalcDamage(target, glash, mult)
	target.components.combat:GetAttacked_Internal(attacker, damage, glash, stimuli, spdamage, true)
	glash.components.weapon:OnAttack(attacker, target, glash)
end

local function hit_with_shadowglash(attacker, target, glash)
	local combat = attacker.components.combat
	local weapon = glash.components.weapon
	local damage, spdamage = weapon:GetDamage(attacker, target)
	target.components.combat:GetAttacked(
		attacker,
		PlayerDamageMod(target, damage, combat.pvp_damagemod),
		glash,
		nil,
		SpDamageUtil.ApplyMult(spdamage, PlayerDamageMod(target, 1, combat.pvp_damagemod))
	)
	weapon:OnAttack(attacker, target, glash)
end

local HIT_FNS = {
	glash = hit_with_glash,
	shadowglash = hit_with_shadowglash,
}

local function do_glash_attack(attacker, target, glash_prefab, enhanced)
	local glash = get_glash(attacker, glash_prefab, enhanced)
	local combat = attacker.components.combat
	local targetcombat = target.components.combat
	local damagemultiplier = combat.damagemultiplier
	local lastattacktype, laststimuli = targetcombat.lastattacktype, targetcombat.laststimuli
	glash._ns_in_attack = true
	local ok, err = pcall(HIT_FNS[glash_prefab], attacker, target, glash)
	glash._ns_in_attack = nil
	combat.damagemultiplier = damagemultiplier
	-- Vanilla stategraphs/commonstates.lua:hit_recovery_delay (768999): picks the delay between hit reactions from the last hit
	targetcombat.lastattacktype, targetcombat.laststimuli = lastattacktype, laststimuli
	if not ok then
		error(err, 0)
	end
end

local function target_testfn(target)
	return Utils.TargetTestFn(target) and not target:HasAnyTag(TARGET_NOT_TAGS)
end

local function base_onhitother(owner, data, glash_prefab, enhanced)
	-- Vanilla components/combat.lua:Combat:DoAttack (762172): sends reflected damage as a from_doattack hit by the defender
	if not (data and data.from_doattack) or data.redirected or not Utils.IsAttackSource(owner) then
		return
	end
	local target = data.target
	local weapon = data.weapon
	if weapon and weapon:HasTag("glash") then
		return
	end
	-- Vanilla prefabs/archive_centipede.lua:OnHealthDelta (768999): removes the combat component when a hit leaves only a husk
	if
		owner_testfn(owner)
		and target
		and target ~= owner
		and target_testfn(target)
		and not target:IsInLimbo()
		and target.components.combat ~= nil
		and target.components.combat:CanBeAttacked(owner)
	then
		do_glash_attack(owner, target, glash_prefab, enhanced)
	end
end

local function onhitother(owner, data)
	base_onhitother(owner, data, "glash")
end

local function onhitother_shadow(owner, data)
	local buff = owner:GetDebuff("buff_shadowglash")
	base_onhitother(owner, data, "shadowglash", buff ~= nil and buff.enhanced)
end

local function attack_attach(inst, target)
	if target.components.combat then
		inst:ListenForEvent("onhitother", onhitother, target)
	end
end

local function attack_detach(inst, target)
	inst:RemoveEventCallback("onhitother", onhitother, target)
end

local function extend_shadow(inst, target, data)
	if data ~= nil then
		inst.enhanced = data.enhanced == true
	end
end

local function attack_attach_shadow(inst, target, data)
	extend_shadow(inst, target, data)
	if target.components.combat then
		inst:ListenForEvent("onhitother", onhitother_shadow, target)
	end
end

local function attack_detach_shadow(inst, target)
	inst:RemoveEventCallback("onhitother", onhitother_shadow, target)
end

-------------------------------------------------------------------------
----------------------- Prefab building functions -----------------------
-------------------------------------------------------------------------

local function OnTimerDone(inst, data)
	if data.name == "buffover" then
		inst.components.debuff:Stop()
	end
end

local function MakeBuff(name, onattachedfn, onextendedfn, ondetachedfn, duration, priority, prefabs, oninitfn)
	local function OnAttached(inst, target, followsymbol, followoffset, data)
		inst.entity:SetParent(target.entity)
		inst.Transform:SetPosition(0, 0, 0) --in case of loading
		inst:ListenForEvent("death", function()
			inst.components.debuff:Stop()
		end, target)

		target:PushEvent("foodbuffattached", { buff = "ANNOUNCE_ATTACH_BUFF_" .. string.upper(name), priority = priority })
		if onattachedfn ~= nil then
			onattachedfn(inst, target, data)
		end
	end

	local function OnExtended(inst, target, followsymbol, followoffset, data)
		inst.components.timer:StopTimer("buffover")
		inst.components.timer:StartTimer("buffover", duration)

		target:PushEvent("foodbuffattached", { buff = "ANNOUNCE_ATTACH_BUFF_" .. string.upper(name), priority = priority })
		if onextendedfn ~= nil then
			onextendedfn(inst, target, data)
		end
	end

	local function OnDetached(inst, target)
		if ondetachedfn ~= nil then
			ondetachedfn(inst, target)
		end

		target:PushEvent("foodbuffdetached", { buff = "ANNOUNCE_DETACH_BUFF_" .. string.upper(name), priority = priority })
		inst:Remove()
	end

	local function fn()
		local inst = CreateEntity()

		if not TheWorld.ismastersim then
			-- Not meant for client!
			inst:DoTaskInTime(0, inst.Remove)
			return inst
		end

		inst.entity:AddTransform()

		--[[Non-networked entity]]
		--inst.entity:SetCanSleep(false)
		inst.entity:Hide()
		inst.persists = false

		inst:AddTag("CLASSIFIED")

		inst:AddComponent("debuff")
		inst.components.debuff:SetAttachedFn(OnAttached)
		inst.components.debuff:SetDetachedFn(OnDetached)
		inst.components.debuff:SetExtendedFn(OnExtended)
		inst.components.debuff.keepondespawn = true

		inst:AddComponent("timer")
		inst.components.timer:StartTimer("buffover", duration)
		inst:ListenForEvent("timerdone", OnTimerDone)

		if oninitfn ~= nil then
			oninitfn(inst)
		end

		return inst
	end

	return Prefab("buff_" .. name, fn, nil, prefabs)
end

local function shadow_onsave(inst, data)
	data.enhanced = inst.enhanced
end

local function shadow_onload(inst, data)
	inst.enhanced = data ~= nil and data.enhanced == true
end

local function shadow_init(inst)
	inst.enhanced = false
	-- Vanilla components/debuffable.lua:Debuffable:OnSave (762172): saves every debuff, even non-persistent ones
	inst.OnSave = shadow_onsave
	inst.OnLoad = shadow_onload
end

return MakeBuff("glash", attack_attach, nil, attack_detach, TUNING.BUFF_GLASH_DURATION, 1),
	MakeBuff("shadowglash", attack_attach_shadow, extend_shadow, attack_detach_shadow, TUNING.BUFF_SHADOWGLASH_DURATION, 1, nil, shadow_init)
