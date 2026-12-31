local PRIORITY = 2

-- Vanilla prefabs/foodbuffs.lua:OnTimerDone (768999): local to its file, so the separate buff needs a copy
local function on_timer_done(inst, data)
	if data.name == "buffover" then
		inst.components.debuff:Stop()
	end
end

local function on_attached(inst, target, followsymbol, followoffset, duration)
	inst.entity:SetParent(target.entity)
	inst.Transform:SetPosition(0, 0, 0)
	inst:ListenForEvent("death", function()
		inst.components.debuff:Stop()
	end, target)

	-- Vanilla components/debuffable.lua:Debuffable:OnLoad (768999): attaches a saved buff without data, after its timer has loaded
	if duration ~= nil then
		inst.components.timer:StartTimer("buffover", duration)
	end

	if target.components.moistureimmunity == nil then
		target:AddComponent("moistureimmunity")
		if duration ~= nil then
			target:PushEvent("foodbuffattached", { buff = "ANNOUNCE_ATTACH_BUFF_MOISTUREIMMUNITY", priority = PRIORITY })
		end
	end
	target.components.moistureimmunity:AddSource(inst)
end

local function on_extended(inst, target, followsymbol, followoffset, duration)
	local timer = inst.components.timer
	if duration > timer:GetTimeLeft("buffover") then
		timer:StopTimer("buffover")
		timer:StartTimer("buffover", duration)
	end
end

local function on_detached(inst, target)
	target.components.moistureimmunity:RemoveSource(inst)
	if target.components.moistureimmunity == nil then
		target:PushEvent("foodbuffdetached", { buff = "ANNOUNCE_DETACH_BUFF_MOISTUREIMMUNITY", priority = PRIORITY })
	end
	inst:Remove()
end

-- Vanilla prefabs/foodbuffs.lua:MakeBuff (768999): copy with a duration per target and lines only when the immune state changes
local function fn()
	local inst = CreateEntity()

	if not TheWorld.ismastersim then
		inst:DoTaskInTime(0, inst.Remove)
		return inst
	end

	inst.entity:AddTransform()
	inst.entity:Hide()
	inst.persists = false

	inst:AddTag("CLASSIFIED")

	inst:AddComponent("debuff")
	inst.components.debuff:SetAttachedFn(on_attached)
	inst.components.debuff:SetDetachedFn(on_detached)
	inst.components.debuff:SetExtendedFn(on_extended)
	inst.components.debuff.keepondespawn = true

	inst:AddComponent("timer")
	inst:ListenForEvent("timerdone", on_timer_done)

	return inst
end

return Prefab("buff_nightfuel", fn)
