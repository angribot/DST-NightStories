local Chain = require("nightstories/horrorchainutil")
local CHAIN_TAG = "horrorchain"

local function spawn_fx(inst)
	local fx = SpawnPrefab("shadow_trap_debuff_fx")
	fx.AnimState:SetMultColour(1, 1, 1, 1)
	fx.AnimState:SetAddColour(0.15, 0, 0, 0)
	fx.Transform:SetScale(1.1, 1.1, 1.1)
	fx.entity:SetParent(inst.entity)
	fx:OnSetTarget(inst)
	return fx
end

local function expire(inst)
	inst:RemoveComponent("horrorchain")
end

-- Vanilla prefabs/shadow_trap.lua:OnSetTarget (768999): already kills the effect when its target dies
local function on_death(inst)
	inst.components.horrorchain.fx = nil
	expire(inst)
end

-- Vanilla entityscript.lua:EntityScript:SetPersistData (762172): re-adds a saved add_component_if_missing component, which fails once this mod is disabled
local HorrorChain = Class(function(self, inst)
	self.inst = inst
	self.task = nil
	self.fx = spawn_fx(inst)

	Chain.Register(inst)
	inst:AddTag(CHAIN_TAG)
	inst:ListenForEvent("death", on_death)
end)

function HorrorChain:OnRemoveEntity()
	Chain.Unregister(self.inst)
end

function HorrorChain:OnRemoveFromEntity()
	Chain.Unregister(self.inst)
	self.inst:RemoveTag(CHAIN_TAG)
	self.inst:RemoveEventCallback("death", on_death)
	if self.fx ~= nil then
		self.fx:KillFX()
	end
	if self.task ~= nil then
		self.task:Cancel()
	end
end

function HorrorChain:SetMinDuration(duration)
	if self.task == nil or GetTaskRemaining(self.task) < duration then
		if self.task ~= nil then
			self.task:Cancel()
		end
		self.task = self.inst:DoTaskInTime(duration, expire)
	end
end

return HorrorChain
