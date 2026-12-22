local TRAIL_FLAGS = { "shadowtrail" }
local function totem_do_trail(target)
	if not target.entity:IsVisible() then
		return
	end

	local x, y, z = target.Transform:GetWorldPosition()
	if target.sg ~= nil and target.sg:HasStateTag("moving") then
		local theta = -target.Transform:GetRotation() * DEGREES
		local speed = target.components.locomotor:GetRunSpeed() * 0.1
		x = x + speed * math.cos(theta)
		z = z + speed * math.sin(theta)
	end
	local mounted = target.components.rider ~= nil and target.components.rider:IsRiding()
	local map = TheWorld.Map
	local offset = FindValidPositionByFan(math.random() * 2 * PI, (mounted and 1 or 0.5) + math.random() * 0.5, 4, function(offset)
		local pt = Vector3(x + offset.x, 0, z + offset.z)
		return map:IsPassableAtPoint(pt:Get()) and not map:IsPointNearHole(pt) and #TheSim:FindEntities(pt.x, 0, pt.z, 0.7, TRAIL_FLAGS) <= 0
	end)

	if offset ~= nil then
		SpawnPrefab("cane_ancient_fx").Transform:SetPosition(x + offset.x, 0, z + offset.z)
	end
end

-------------------------------------------------------------------------
-------------------------- dark totem functions -------------------------
-------------------------------------------------------------------------

local function attack_attach(inst, target)
	if target.components.combat then
		target.components.combat.externaldamagemultipliers:SetModifier(inst, TUNING.BUFF_ATTACK_MULTIPLIER, "friendshiptotem_dark")
	end
	if target.totem_trail_task == nil then
		target.totem_trail_task = target:DoPeriodicTask(6 * FRAMES, totem_do_trail, 2 * FRAMES)
	end
end

local function attack_detach(inst, target)
	if target.components.combat then
		target.components.combat.externaldamagemultipliers:RemoveModifier(inst, "friendshiptotem_dark")
	end
	if target.totem_trail_task then
		target.totem_trail_task:Cancel()
		target.totem_trail_task = nil
	end
end
-------------------------------------------------------------------------
----------------------- Prefab building functions -----------------------
-------------------------------------------------------------------------

local function OnTimerDone(inst, data)
	if data.name == "buffover" then
		inst.components.debuff:Stop()
	end
end

-- Vanilla prefabs/foodbuffs.lua:MakeBuff (768736): copy without food buff announcements for totem effects
local function MakeBuff(name, onattachedfn, ondetachedfn)
	local function OnAttached(inst, target)
		inst.entity:SetParent(target.entity)
		inst.Transform:SetPosition(0, 0, 0) --in case of loading
		inst:ListenForEvent("death", function()
			inst.components.debuff:Stop()
		end, target)

		if onattachedfn ~= nil then
			onattachedfn(inst, target)
		end
	end

	local function OnExtended(inst, target)
		inst.components.timer:StopTimer("buffover")
		inst.components.timer:StartTimer("buffover", TUNING.TOTEM_BUFF_DURATION)
	end

	local function OnDetached(inst, target)
		if ondetachedfn ~= nil then
			ondetachedfn(inst, target)
		end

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
		inst.components.timer:StartTimer("buffover", TUNING.TOTEM_BUFF_DURATION)
		inst:ListenForEvent("timerdone", OnTimerDone)

		return inst
	end

	return Prefab("buff_" .. name, fn)
end

return MakeBuff("friendshiptotem_dark", attack_attach, attack_detach), MakeBuff("friendshiptotem_light")
