local AddPrefabPostInit = AddPrefabPostInit
GLOBAL.setfenv(1, GLOBAL)

-- Vanilla entityscript.lua:EntityScript:AddTag (762172): replicates tags through the engine without a client event
local function WrapCorruptionFn(fn, corrupted)
	return function(inst)
		inst._corrupted:set(corrupted)
		return fn(inst)
	end
end

local function CanMioPurify(inst)
	return inst:HasTag("corrupted") and not inst:HasTag("nomagiccast")
end

local function CanMioCorrupt(inst)
	return inst._gem:value() ~= "" and not inst:HasTag("corrupted") and not inst:HasTag("nomagiccast")
end

local function RefreshOverpurification(inst)
	local overpurified = inst.components.timer:TimerExists("overpurified")
	if overpurified then
		inst:RemoveComponent("shadowlevel")
	elseif inst.components.shadowlevel == nil then
		inst:AddComponent("shadowlevel")
		inst.components.shadowlevel:SetDefaultLevel(TUNING.KING_CANE_SHADOW_LEVEL)
	end
	inst._overpurified:set(overpurified)
end

local function AbsorbCorruption(inst, caster)
	local boosted = caster.IsNightmareBoosted ~= nil and caster:IsNightmareBoosted()
	if boosted and inst._overpurified:value() and caster:HasNightmareHeart() then
		caster:ChangeNightmare(TUNING.KING_CANE_CORRUPTION[inst.gem])
	end
	return boosted
end

local function OnCast(inst, data)
	AbsorbCorruption(inst, data.doer or data.attacker)
end

local function MioPurify(inst, doer)
	if not inst:CanMioPurify() then
		return false
	end
	local heart = doer:HasNightmareHeart()
	local overpurify = heart and doer:IsNightmareBoosted()
	inst.components.corruption:MakeUncorrupted()
	if overpurify then
		inst.components.timer:StartTimer("overpurified", TUNING.KING_CANE_OVERPURIFY_DURATION)
		RefreshOverpurification(inst)
	end
	if heart then
		doer:ChangeNightmare(TUNING.KING_CANE_PURIFY_NIGHTMARE)
	end
	return true
end

local function MioCorrupt(inst, doer)
	if not inst:CanMioCorrupt() then
		return false
	end
	inst.components.timer:StopTimer("overpurified")
	RefreshOverpurification(inst)
	inst.components.corruption:MakeCorrupted()
	return true
end

AddPrefabPostInit("king_cane", function(inst)
	inst.CanMioPurify = CanMioPurify
	inst.CanMioCorrupt = CanMioCorrupt
	inst._overpurified = net_bool(inst.GUID, "king_cane.overpurified", "king_cane.corrupteddirty")
	inst._corrupted = net_bool(inst.GUID, "king_cane.corrupted", "king_cane.corrupteddirty")

	if not TheWorld.ismastersim then
		return
	end

	inst:AddComponent("timer")
	inst:ListenForEvent("timerdone", function(inst, data)
		if data.name == "overpurified" then
			RefreshOverpurification(inst)
		end
	end)
	inst:ListenForEvent("onspellcast", OnCast)
	inst:ListenForEvent("weapononprojectilelaunched", OnCast)
	inst.OnLoad = RefreshOverpurification
	inst.AbsorbCorruption = AbsorbCorruption
	inst.MioPurify = MioPurify
	inst.MioCorrupt = MioCorrupt

	local rechargeable = inst.components.rechargeable
	local ondischarged = rechargeable.ondischargedfn
	rechargeable:SetOnDischargedFn(function(inst)
		ondischarged(inst)
		local owner = inst.components.inventoryitem.owner
		if inst.components.corruption:IsCorrupted() and owner and owner.OnKingCaneDischarged then
			owner:OnKingCaneDischarged(inst)
		end
	end)

	local corruption = inst.components.corruption
	corruption:SetOnCorruptedFn(WrapCorruptionFn(corruption.oncorruptedfn, true))
	corruption:SetOnUncorruptedFn(WrapCorruptionFn(corruption.onuncorruptedfn, false))
end)
