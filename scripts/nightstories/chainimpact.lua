local SpDamageUtil = require("components/spdamageutil")

-- Vanilla components/tackler.lua:Tackler:CheckCollision (770015): applies the tackler multiplier only to the DoAttack on the struck target
local function adapt_to_member(frame, member)
	local attacker = frame.combat.inst
	local restores

	local multipliers = frame.combat.externaldamagemultipliers
	if multipliers:HasModifier(attacker, "tackler") then
		local tackle = multipliers:CalculateModifierFromSource(attacker, "tackler")
		multipliers:RemoveModifier(attacker, "tackler")
		restores = {}
		restores[1] = function()
			multipliers:SetModifier(attacker, tackle, "tackler")
		end
	end

	local planardamage = frame.moose_smash and attacker.components.planardamage or nil
	if planardamage ~= nil then
		local bonuses = planardamage.externalbonuses
		local bonus = bonuses:HasModifier(attacker, "weremoose_smash") and bonuses:CalculateModifierFromSource(attacker, "weremoose_smash") or nil
		if member.components.planarentity ~= nil then
			planardamage:AddBonus(attacker, TUNING.SKILLS.WOODIE.MOOSE_SMASH_PLANAR_DAMAGE, "weremoose_smash")
		else
			planardamage:RemoveBonus(attacker, "weremoose_smash")
		end
		restores = restores or {}
		restores[#restores + 1] = function()
			if bonus ~= nil then
				planardamage:AddBonus(attacker, bonus, "weremoose_smash")
			else
				planardamage:RemoveBonus(attacker, "weremoose_smash")
			end
		end
	end

	return restores
end

local function calculate_damage(frame, member, weapon, mult)
	local restores = adapt_to_member(frame, member)
	if restores == nil then
		return frame.combat:CalcDamage(member, weapon, mult)
	end
	local ok, damage, spdamage = pcall(frame.combat.CalcDamage, frame.combat, member, weapon, mult)
	for i = #restores, 1, -1 do
		restores[i]()
	end
	if not ok then
		error(damage, 0)
	end
	return damage, spdamage
end

-- Vanilla components/combat.lua:Combat:DoAttack (770015): resolve stimuli for each victim without launching or starting another attack.
local function get_stimuli(frame, attacker, target, weapon)
	if frame.stimuli ~= nil then
		return frame.stimuli
	end
	if weapon ~= nil then
		local item = weapon.components.weapon
		if item.overridestimulifn ~= nil then
			local stimuli = item.overridestimulifn(weapon, attacker, target)
			if stimuli ~= nil then
				return stimuli
			end
		end
		if item.stimuli == "electric" then
			return "electric"
		end
	end
	return attacker.components.electricattacks ~= nil and "electric" or nil
end

-- Vanilla components/weapon.lua:Weapon:OnAttack (770015): only the original hit should emit weapononattack and charge wear.
local function weapon_effect(weapon, attacker, target)
	local item = weapon.components.weapon
	if weapon.onchainhit ~= nil then
		weapon:onchainhit(attacker, target)
	elseif item.onattack ~= nil then
		-- Vanilla prefabs/staff_common.lua:onattack_red (770015): the fourth argument skips the casting cost on both elemental staves.
		if item.projectile == "fire_projectile" or item.projectile == "ice_projectile" then
			item.onattack(weapon, attacker, target, true)
		else
			item.onattack(weapon, attacker, target)
		end
	end
end

-- Vanilla components/combat.lua:Combat:DoAttack (770015): apply electric wetness per victim without the launch and swing events.
local function electric_multiplier(target, item, stimuli)
	if (stimuli == "electric" or (item ~= nil and item.stimuli == "electric")) and not IsEntityElectricImmune(target) then
		return (item and item.electric_damage_mult or TUNING.ELECTRIC_DAMAGE_MULT)
			+ (item and item.electric_wet_damage_mult or TUNING.ELECTRIC_WET_DAMAGE_MULT) * target:GetWetMultiplier()
	end
	return 1
end

-- Vanilla components/combat.lua:Combat:DoAttack (770015): repeat impact and reflection, not launch, wear, splash or attack-start events.
local function strike(frame, member)
	local combat, weapon = frame.combat, frame.weapon
	local attacker = combat.inst
	if weapon ~= nil and (not weapon:IsValid() or weapon.components.weapon == nil) then
		return
	end
	local stimuli = get_stimuli(frame, attacker, member, weapon)
	local item = weapon ~= nil and weapon.components.weapon or nil
	local mult = electric_multiplier(member, item, stimuli)
	local damage, spdamage = calculate_damage(frame, member, weapon, mult)
	damage = damage * (frame.instancemult or 1)
	local reflected, special, events
	if frame.projectile == nil then
		events = {}
		reflected, special = combat:CalcReflectedDamage(member, damage, weapon, stimuli, events, spdamage)
	end
	member.components.combat:GetAttacked_Internal(attacker, damage, weapon, stimuli, spdamage, true)
	if item ~= nil and weapon:IsValid() and weapon.components.weapon == item then
		weapon_effect(weapon, attacker, member)
	end
	if events ~= nil and (reflected > 0 or special ~= nil) and attacker.components.health ~= nil and not attacker.components.health:IsDead() then
		combat:GetAttacked_Internal(member, reflected, nil, nil, special, true)
		for _, data in ipairs(events) do
			if data.inst:IsValid() then
				data.inst:PushEvent("onreflectdamage", data)
			end
		end
	end
end

-- Vanilla components/combat.lua:Combat:DoAreaAttack (770015): run the per-victim event without repeating onlyontarget's selection checks.
local function area_hit(frame, member)
	frame.attacker:PushEvent("onareaattackother", { target = member, weapon = frame.weapon, stimuli = frame.stimuli })
	local damage, spdamage = frame.combat:CalcDamage(member, frame.weapon, frame.combat.areahitdamagepercent)
	member.components.combat:GetAttacked_Internal(frame.attacker, damage, frame.weapon, frame.stimuli, spdamage, true)
end

local function apply_resistance(member, damage, source)
	local resist = member.components.explosiveresist
	if resist ~= nil then
		damage = damage * (1 - resist:GetResistance())
		resist:OnExplosiveDamage(damage, source)
	end
	return damage
end

-- Vanilla components/explosive.lua:Explosive:OnBurnt (770015): apply only the combat portion outside the blast radius.
local function blast_hit(frame, member)
	local bomb = frame.attacker
	local explosive = bomb.components.explosive
	local mult = bomb.components.damagetypebonus ~= nil and bomb.components.damagetypebonus:GetBonus(member) or 1
	local damage = apply_resistance(member, frame.damage * mult, bomb)
	local spdamage = SpDamageUtil.ApplyMult(SpDamageUtil.CollectSpDamage(bomb), mult * frame.stacksize)
	member.components.combat:GetAttacked(bomb, damage, nil, nil, spdamage)
	local attacker = explosive.attacker or explosive.pvpattacker
	if attacker ~= nil and attacker:IsValid() and member:IsValid() and member.components.combat ~= nil and not (member.components.health and member.components.health:IsDead()) then
		member.components.combat:SuggestTarget(attacker)
	end
end

local function raw_hit(frame, member)
	local damage = frame.damage
	if frame.get_soul_damage then
		damage = apply_resistance(member, damage, frame.attacker)
	end
	member.components.combat:GetAttacked(frame.attacker, damage, frame.weapon, frame.stimuli, shallowcopy(frame.spdamage))
end

local function capture_raw(frame, attacker, damage, stimuli, spdamage)
	if attacker ~= nil and attacker.components.explosive ~= nil then
		frame.deliver = blast_hit
		frame.stacksize = attacker.components.stackable ~= nil and attacker.components.stackable:StackSize() or 1
		frame.damage = attacker.components.explosive.explosivedamage * frame.stacksize
		frame.blast = true
	else
		frame.deliver = raw_hit
		frame.stimuli = stimuli
		frame.damage = frame.get_soul_damage and frame.get_soul_damage(frame.source, attacker) or damage
		frame.spdamage = shallowcopy(spdamage)
	end
end

return {
	Strike = strike,
	Area = area_hit,
	CaptureRaw = capture_raw,
	ElectricMultiplier = electric_multiplier,
}
