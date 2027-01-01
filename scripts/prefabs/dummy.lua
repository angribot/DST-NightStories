local MakePlayerCharacter = require("prefabs/player_common")
local Sanity = require("components/sanity")
local DummyBadge = require("widgets/dummybadge")
local BUILDER_TAG = "ns_builder_dummy"

local assets = {
	Asset("SCRIPT", "scripts/prefabs/player_common.lua"),
	Asset("SOUND", "sound/dummy.fsb"),

	Asset("ANIM", "anim/dummy.zip"),
	Asset("ANIM", "anim/ghost_dummy_build.zip"),
}

local prefabs = {
	"nightmarefuel",
	"horrorfuel",
}

local start_inv = {}

for k, v in pairs(TUNING.GAMEMODE_STARTING_ITEMS) do
	start_inv[string.lower(k)] = v.DUMMY
end
prefabs = FlattenTree({ prefabs, start_inv }, true)

local SHADOWCREATURE_MUST_TAGS = { "shadowcreature", "_combat", "locomotor" }
local SHADOWCREATURE_CANT_TAGS = { "INLIMBO", "notaunt" }
local function OnReadFn(inst, book)
	if inst.components.sanity:IsInsane() then
		local x, y, z = inst.Transform:GetWorldPosition()
		local ents = TheSim:FindEntities(x, y, z, 16, SHADOWCREATURE_MUST_TAGS, SHADOWCREATURE_CANT_TAGS)

		if #ents < TUNING.BOOK_MAX_SHADOWCREATURES then
			TheWorld.components.shadowcreaturespawner:SpawnShadowCreature(inst)
		end
	end
end

local function calc_sanity_aura(inst, observer)
	if observer.prefab == "dummy" then
		return 0
	elseif observer.prefab ~= "dummy" and observer:HasTag("nightstorychar") then
		return inst.components.sanityaura.aura
	else
		return -inst.components.sanityaura.aura
	end
end

local function get_equippable_dapperness(owner, equippable)
	local dapperness = equippable:GetDapperness(owner, owner.components.sanity.no_moisture_penalty)
	if equippable.inst:HasTag("shadow_item") then
		return 0
	end
	return dapperness
end

local function do_hunger_rate_change(inst)
	if inst:HasTag("playerghost") or inst.components.health:IsDead() then
		return
	end

	local percent = math.max(0, (inst.components.sanity.current - (inst.components.sanity.max * 0.15)) / (inst.components.sanity.max * 0.85))

	if inst.components.sanity and inst.components.sanity:IsSane() then
		inst.components.hunger:SetRate((1 + percent) * TUNING.WILSON_HUNGER_RATE)
		inst:AddTag("playermonster")
		inst:AddTag("monster")
		if not inst.components.sanityaura then
			inst:AddComponent("sanityaura")
			inst.components.sanityaura.aurafn = calc_sanity_aura
		end
		inst.components.sanityaura.aura = (TUNING.DUMMY_SANITY_AURA * (1 + percent) / 2)
	else
		inst.components.hunger:SetRate(TUNING.WILSON_HUNGER_RATE)
		if inst:HasTag("playermonster") then
			inst:RemoveTag("playermonster")
		end
		if inst:HasTag("monster") then
			inst:RemoveTag("monster")
		end
		if inst.components.sanityaura then
			inst:RemoveComponent("sanityaura")
		end
	end
end

local function on_health_sanity_change(inst)
	local sanity = inst.components.sanity
	local redirect, ignore = sanity.redirect, sanity.ignore
	sanity.redirect, sanity.ignore = nil, false
	sanity.current = inst.components.health.currenthealth
	Sanity.DoDelta(sanity, 0, true)
	sanity.redirect, sanity.ignore = redirect, ignore
	do_hunger_rate_change(inst)
end

local function redirect_to_health(inst, amount, overtime)
	local health = inst.components.health
	if not inst:HasTag("playerghost") and (amount < 0 or not health:IsDead()) then
		health:DoDelta(amount, overtime, "lose_sanity", true, nil, true)
	end
end

local MIN_REVIVE_HEALTH = 5

local function on_haunt(inst, doer)
	return doer.prefab == "dummy" and inst.components.sanity and inst.components.sanity.current >= MIN_REVIVE_HEALTH
end

local function get_reviver(data)
	local source = data.source
	if source:HasTag("reviver") then
		return data.user
	elseif source.prefab == "pocketwatch_revive" then
		return source.components.inventoryitem:GetGrandOwner()
	end
	return source
end

local function on_respawn_from_ghost(inst, data)
	if data and data.source then
		local reviver = get_reviver(data)
		local reviver_sanity = reviver and reviver.components.sanity
		if reviver_sanity then
			local given = math.min(reviver_sanity.current, inst.components.health:GetMaxWithPenalty())
			inst.components.health:SetCurrentHealth(math.max(given, MIN_REVIVE_HEALTH))
			on_health_sanity_change(inst)
			reviver_sanity:DoDelta(-given)
		end
	end
end

local function on_death(inst, data)
	if inst:HasTag("playerghost") then
		return
	end
	if inst.death_task == nil then
		inst.death_task = inst:DoTaskInTime(2, function(inst)
			local deathprefab = inst.components.builder:KnowsRecipe("dummy_soulsplit_2") and "horrorfuel" or "nightmarefuel"
			SpawnPrefab(deathprefab).Transform:SetPosition(inst:GetPosition():Get())
			inst.death_task = nil
		end)
	end
end

local function on_debuff_removed(inst, name, ...)
	if inst:HasTag("hasbuff_" .. name) then
		inst:RemoveTag("hasbuff_" .. name)
	end
end

local function on_debuff_added(inst, name, ...)
	if not inst:HasTag("hasbuff_" .. name) then
		inst:AddTag("hasbuff_" .. name)
	end
end

local common_postinit = function(inst)
	inst:AddTag(BUILDER_TAG)
	inst:AddTag("insomniac")
	inst:AddTag("reader")
	inst:AddTag("nightstorychar")
	inst:AddTag("nightmare_twins")
	inst:AddTag("player_shadow_aligned")
	-- Minimap icon
	inst.MiniMapEntity:SetIcon("dummy.tex")

	inst._resource_rate = net_float(inst.GUID, "dummy.resource_rate")
	inst._inducedinsanity = net_bool(inst.GUID, "dummy.inducedinsanity")

	if not (TheNet:GetServerGameMode() == "lavaarena" or TheNet:GetServerGameMode() == "quagmire" or TheNet:IsDedicated()) then
		inst.CreateHealthBadge = DummyBadge
	end
end

-- This initializes for the host only
local master_postinit = function(inst)
	inst.starting_inventory = start_inv[TheNet:GetServerGameMode()] or start_inv.default

	inst.talker_path_override = "nightstories/characters/"

	inst.customidleanim = "idle_wortox"

	inst:AddComponent("reader")
	inst.components.reader:SetOnReadFn(OnReadFn)

	inst:AddComponent("hauntable")
	inst.components.hauntable:SetOnHauntFn(on_haunt)
	inst.components.hauntable:SetHauntValue(TUNING.HAUNT_INSTANT_REZ)

	inst.components.health:SetMaxHealth(TUNING.DUMMY_HEALTH)
	inst.components.hunger:SetMax(TUNING.DUMMY_HUNGER)
	local sanity = inst.components.sanity
	sanity:SetMax(TUNING.DUMMY_HEALTH)
	sanity.dapperness = TUNING.DAPPERNESS_MED
	sanity.night_drain_mult = TUNING.DUMMY_NIGHT_SANITY_MULT
	sanity.neg_aura_modifiers:SetModifier(inst, TUNING.DUMMY_SANITY_MULT, "dummy")
	sanity.get_equippable_dappernessfn = get_equippable_dapperness
	sanity.GetPercent = sanity.GetRealPercent
	-- Vanilla components/sanity.lua:Sanity:OnUpdate (770015): ignore skips recalculation unless redirect is set.
	sanity.redirect = redirect_to_health
	-- Vanilla components/sanity.lua:Sanity:DoDelta (770015): sanitydelta listeners can change sanity again before the call returns.
	function sanity:DoDelta(amount, overtime)
		redirect_to_health(self.inst, amount, overtime)
	end

	inst.components.health.disable_penalty = true

	inst.components.combat.damagemultiplier = TUNING.DUMMY_DAMAGE_MULT

	if inst.components.eater then
		inst.components.eater:SetAbsorptionModifiers(0.5, 1, 0) -- Health, Hunger, Sanity
	end
	inst.components.foodaffinity:AddPrefabAffinity("nightmarepie", TUNING.AFFINITY_15_CALORIES_MED)

	if inst.components.debuffable then
		inst.components.debuffable.ondebuffremoved = on_debuff_removed
		inst.components.debuffable.ondebuffadded = on_debuff_added
	end

	inst:ListenForEvent("respawnfromghost", on_respawn_from_ghost)
	inst:ListenForEvent("healthdelta", on_health_sanity_change)
	inst:ListenForEvent("inducedinsanity", function(inst, induced)
		inst._inducedinsanity:set(induced == true)
	end)
	local gamemode = TheNet:GetServerGameMode()
	if gamemode ~= "lavaarena" and gamemode ~= "quagmire" then
		inst:AddComponent("dummyhealthrate")
	end

	inst.skeleton_prefab = nil
	inst:ListenForEvent("death", on_death)

	-- Hack Builder:RemoveIngredients so Dummy won't do anim when crafting costs Sanity-Health.
	if inst.components.builder then
		local remove_ingredients = inst.components.builder.RemoveIngredients
		inst.components.builder.RemoveIngredients = function(self, ingredients, recname, ...)
			local builder_tag = AllRecipes[recname] and AllRecipes[recname].builder_tag
			if builder_tag == BUILDER_TAG then
				local push_event = self.inst.PushEvent
				self.inst.PushEvent = function(inst, event, ...)
					if event ~= "consumehealthcost" then
						return push_event(inst, event, ...)
					end
				end
				local ret = remove_ingredients(self, ingredients, recname, ...)
				self.inst.PushEvent = push_event
				return ret
			else
				return remove_ingredients(self, ingredients, recname, ...)
			end
		end
	end
end

return MakePlayerCharacter("dummy", prefabs, assets, common_postinit, master_postinit)
