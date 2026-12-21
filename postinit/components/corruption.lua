local AddComponentAction = AddComponentAction
GLOBAL.setfenv(1, GLOBAL)

local CorruptionUtil = require("nightstories/corruptionutil")

local GEM_STATES = {
	redgem = "red",
	bluegem = "blue",
	purplegem = "purple",
	yellowgem = "yellow",
	orangegem = "orange",
	greengem = "green",
}

local function GetState(staff)
	return staff and staff.prefab == "king_cane" and staff._gem and GEM_STATES[staff._gem:value()] or nil
end

local function CanCorrupt(staff, target)
	local state = GetState(staff)
	return state ~= nil
		and staff:HasTag("corrupted")
		and not staff:HasTag("nomagiccast")
		and target ~= nil
		and target:IsValid()
		and target.prefab == "nightpack"
		and not target:IsInLimbo()
		and target.entity:IsVisible()
		and not target:HasTag("nomagic")
		and target.replica.inventoryitem ~= nil
		and not target.replica.inventoryitem:IsHeld()
		and not (target:HasTag("nightpack_blighted") and target:GetState() == state)
end

-- Vanilla componentactions.lua:corruption (762172): offers CORRUPTNIGHTMARE on every nightmarecorruptable target, same-colour packs included
AddComponentAction("EQUIPPED", "corruption", function(inst, doer, target, actions, right)
	if right and CanCorrupt(inst, target) then
		table.insert(actions, ACTIONS.CORRUPTNIGHTMARE)
	end
end)

local Corruption = require("components/corruption")

local DoDelta = Corruption.DoDelta
function Corruption:DoDelta(delta)
	if self.inst.prefab == "king_cane" and self.inst._overpurified:value() then
		return
	end
	return DoDelta(self, delta)
end

-- Vanilla components/corruption.lua:Corruption:OnTargetCorruptable (765779): sends another stun even when a different caster already controls the boss.
local OnTargetCorruptable = Corruption.OnTargetCorruptable
function Corruption:OnTargetCorruptable(target, doer)
	if NS_ACTIONS.MIOHEARTCORRUPT.IsControlling(target) then
		doer:ClearBufferedAction()
		return
	end
	return OnTargetCorruptable(self, target, doer)
end

-- Vanilla components/corruption.lua:Corruption:OnUntargetCorruptable (765779): interrupts the saved target even if the original stun ended.
local OnUntargetCorruptable = Corruption.OnUntargetCorruptable
function Corruption:OnUntargetCorruptable(target, doer)
	if self.corruptiontarget and (not target or target == self.corruptiontarget) and NS_ACTIONS.MIOHEARTCORRUPT.IsControlling(self.corruptiontarget) then
		self.corruptiontarget = nil
		return
	end
	return OnUntargetCorruptable(self, target, doer)
end

local CorruptEnt = Corruption.CorruptEnt
function Corruption:CorruptEnt(target, doer, ...)
	if target ~= nil and target.prefab == "nightpack" then
		if not self:IsCorrupted() or not CanCorrupt(self.inst, target) then
			return false
		end
		if not target:CorruptWithGem(GetState(self.inst)) then
			return false
		end
		self.inst.components.rechargeable:Discharge(TUNING.KING_CANE_CORRUPT_CHESSPIECE_COOLDOWN)
		return true
	elseif target ~= nil and target.prefab == "shadowheart" then
		CorruptionUtil.PossessShadowHeart(target)
		self.inst.components.rechargeable:Discharge(TUNING.KING_CANE_CORRUPT_FISSURE_COOLDOWN)
		return true
	end
	-- Vanilla components/corruption.lua:Corruption:CorruptEnt (765779): resolves the proxy again at execution, after OnTargetCorruptable.
	if NS_ACTIONS.MIOHEARTCORRUPT.IsControlling(target) then
		return false
	end
	return CorruptEnt(self, target, doer, ...)
end
