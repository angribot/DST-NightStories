local AddPrefabPostInit = AddPrefabPostInit
local AddPlayerPostInit = AddPlayerPostInit
GLOBAL.setfenv(1, GLOBAL)

-- netvars --
AddPrefabPostInit("player_classified", function(inst)
	inst.inducedinsanity = net_bool(inst.GUID, "sanity.inducedinsanity")
end)
local Sanity = require("components/sanity")
local sanity_get_percent = Sanity.GetPercent
function Sanity:GetPercent()
	if self.inst.prefab == "dummy" then
		return self:GetRealPercent()
	end
	return sanity_get_percent(self)
end

-- Dummy's sanity mirrors her health.
local transfer_component = Sanity.TransferComponent
function Sanity:TransferComponent(newinst, ...)
	if newinst.prefab == "dummy" then
		return
	end
	return transfer_component(self, newinst, ...)
end

local set_induced_insanity = Sanity.SetInducedInsanity
function Sanity:SetInducedInsanity(src, val)
	set_induced_insanity(self, src, val)
	self.inst.replica.sanity:SetInducedInsanity(self.inducedinsanity == true)
end

-- Sanity Replica --
local SanityReplica = require("components/sanity_replica")
function SanityReplica:SetInducedInsanity(val)
	if self.classified then
		self.classified.inducedinsanity:set(val)
	end
end

function SanityReplica:GetIsInducedInsanity()
	if self.inst.components.sanity then
		return self.inst.components.sanity.inducedinsanity
	elseif self.classified then
		return self.classified.inducedinsanity:value()
	else
		return false
	end
end

-- Dummy restores sanity from others --
local function sanity_aura_post_init(inst)
	if not TheWorld.ismastersim then
		return
	end
	if inst.prefab == "dummy" then
		return
	end

	local sanityaura = inst.components.sanityaura or inst:AddComponent("sanityaura")
	local aurafn = sanityaura.aurafn
	sanityaura.aurafn = function(inst, observer, ...)
		local aura = aurafn ~= nil and aurafn(inst, observer, ...) or sanityaura.aura
		if observer.prefab == "dummy" and not inst:HasTag("playerghost") then
			return aura + TUNING.DUMMY_SANITY_AURA
		end
		return aura
	end
end

AddPlayerPostInit(sanity_aura_post_init)

local easing = require("easing")

-- Vanilla components/sanity.lua:Sanity:Recalc (765779): copied LIGHT_SANITY_DRAINS because wrappers can hide the upvalue.
local LIGHT_SANITY_DRAINS = {
	[SANITY_MODE_INSANITY] = {
		DAY = TUNING.SANITY_DAY_GAIN,
		NIGHT_LIGHT = TUNING.SANITY_NIGHT_LIGHT,
		NIGHT_DIM = TUNING.SANITY_NIGHT_MID,
		NIGHT_DARK = TUNING.SANITY_NIGHT_DARK,
	},
	[SANITY_MODE_LUNACY] = {
		DAY = TUNING.SANITY_LUNACY_DAY_GAIN,
		NIGHT_LIGHT = TUNING.SANITY_LUNACY_NIGHT_LIGHT,
		NIGHT_DIM = TUNING.SANITY_LUNACY_NIGHT_MID,
		NIGHT_DARK = TUNING.SANITY_LUNACY_NIGHT_DARK,
	},
}

-- Vanilla components/sanity.lua:Sanity:Recalc (765779): isolate light changes so the totem can scale them independently of other sanity sources.
local function GetLightRate(sanity)
	if sanity.light_drain_immune_sources:Get() then
		return 0
	end
	local rates = LIGHT_SANITY_DRAINS[sanity.mode]
	if TheWorld.state.isday and not TheWorld:HasTag("cave") then
		return rates.DAY
	end
	local inst = sanity.inst
	local light = CanEntitySeeInDark(inst) and 0.9 or inst.LightWatcher:GetLightValue()
	local rate = light > TUNING.SANITY_HIGH_LIGHT and rates.NIGHT_LIGHT or light < TUNING.SANITY_LOW_LIGHT and rates.NIGHT_DARK or rates.NIGHT_DIM
	return rate * sanity.night_drain_mult
end

local function GetTotemBonus(rate)
	local mult = rate > 0 and TUNING.TOTEM_SANITY_GAIN_MULT or TUNING.TOTEM_SANITY_LOSS_MULT
	return rate * (mult - 1)
end

-- Vanilla components/sanity.lua:Sanity:Recalc (765779): refreshes ghost drain immediately before adding external modifiers to the rate.
local recalc_ghost_drain = Sanity.RecalcGhostDrain
function Sanity:RecalcGhostDrain()
	recalc_ghost_drain(self)
	local buff = self.inst:GetDebuff("buff_friendshiptotem_light")
	if buff then
		local drain = TUNING.SANITY_GHOST_PLAYER_DRAIN * self.ghost_drain_mult
		local moisture = self.inst.components.moisture
		if moisture and not self.no_moisture_penalty then
			drain = drain + easing.inSine(moisture:GetMoisture(), 0, TUNING.MOISTURE_SANITY_PENALTY_MAX, moisture:GetMaxMoisture())
		end
		local bonus = GetTotemBonus(drain) + GetTotemBonus(GetLightRate(self))
		-- Vanilla components/bathingpool.lua:BathingPool:CheckOccupant (765779): the occupant's state holds the pool that supplies the sanity modifier.
		local pool = self.inst.sg and self.inst.sg.statemem.occupying_bathingpool
		if pool then
			bonus = bonus + GetTotemBonus(self.externalmodifiers:CalculateModifierFromSource(pool))
		end
		self.externalmodifiers:SetModifier(buff, bonus)
	end
end
