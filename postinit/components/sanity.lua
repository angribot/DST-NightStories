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
