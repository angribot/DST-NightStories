local AddStategraphState = AddStategraphState
local AddStategraphActionHandler = AddStategraphActionHandler
local AddComponentAction = AddComponentAction
GLOBAL.setfenv(1, GLOBAL)

local action = NS_ACTIONS.MIOBOSSCORRUPT
local bosses = { rocky_boss = true, bat_boss = true, worm_boss_head = true }
local redirects = { batbosscave = "bat_boss", worm_boss_dirt = "worm_boss_head" }

local function CanCast(doer)
	return doer.prefab == "miotan" and not IsEntityDeadOrGhost(doer) and doer:HasNightmareHeart() and doer:GetNightmare() >= TUNING.MIOTAN_BOSS_CORRUPTION_COST
end

local function CanTarget(target)
	return target:HasTag("nightmarecorruptable") and not target:HasAnyTag("nomagic", "INLIMBO") and not IsEntityDead(target.worm or target)
end

local function Collect(targets)
	return function(inst, doer, actions, right)
		if right and targets[inst.prefab] and CanTarget(inst) and CanCast(doer) then
			table.insert(actions, action)
		end
	end
end

AddComponentAction("SCENE", "lootdropper", Collect(bosses))
AddComponentAction("SCENE", "inspectable", Collect(redirects))

-- Vanilla stategraph.lua:StateGraphInstance:GoToState (765779): every transition creates fresh statemem, even when re-entering the same stun.
local function OwnsStun(mem)
	local boss = mem.boss
	return boss and boss:IsValid() and boss.sg.statemem == mem.stun and not mem.stun.exitstate
end

local function Release(mem)
	if OwnsStun(mem) then
		mem.boss:PushEventImmediate("interruptcorruption")
	end
	mem.boss = nil
end

local function ResolveBoss(target, inst)
	if not target or not CanTarget(target) or not IsStalkerCorruptable(target, inst) then
		return
	end
	local redirect = redirects[target.prefab]
	if redirect then
		local boss = target:RedirectStalkerCorruption(inst)
		if boss and boss:IsValid() and boss.prefab == redirect and CanTarget(boss) and IsStalkerCorruptable(boss, inst) then
			return boss
		end
	elseif bosses[target.prefab] then
		return target
	end
end

local function Control(inst)
	local mem = inst.sg.statemem
	local act = mem.cast
	if inst.bufferedaction ~= act or not act:IsValid() or not CanCast(inst) then
		return
	end
	local boss = ResolveBoss(act.target, inst)
	if not boss or boss.sg:HasAnyStateTag("stalkercorruptingstun", "stalkercorrupting") then
		return
	end
	boss:PushEventImmediate("stalker_corruption_stun")
	if boss.sg:HasStateTag("stalkercorruptingstun") then
		mem.boss = boss
		mem.target = act.target
		mem.stun = boss.sg.statemem
		mem.stun.miobosscorrupt = true
		mem.release = function()
			Release(mem)
		end
		act:AddFailAction(mem.release)
		inst:ListenForEvent("onremove", mem.release)
		inst:ListenForEvent("enterlimbo", mem.release)
	end
end

local function StillTargets(target, boss, inst)
	-- Vanilla prefabs/batbosscave.lua:OnSpawnChild (765779): spawning the boss removes nightmarecorruptable from the cave.
	if target.prefab == "batbosscave" then
		return not target:HasAnyTag("nomagic", "INLIMBO")
	end
	return target == boss or (target.prefab == "worm_boss_dirt" and CanTarget(target) and IsStalkerCorruptable(target, inst) and target.chunk and target.chunk.head == boss)
end

function action.fn(act)
	local inst = act.doer
	local mem = inst.sg.statemem
	local boss = mem.boss
	if
		mem.cast ~= act
		or not OwnsStun(mem)
		or not CanCast(inst)
		or not CanTarget(boss)
		or not IsStalkerCorruptable(boss, inst)
		or mem.target ~= act.target
		or not StillTargets(act.target, boss, inst)
	then
		return false
	end
	boss:PushEventImmediate("startcorruption")
	if not boss.sg:HasStateTag("stalkercorrupting") then
		return false
	end
	mem.boss = nil
	boss.sg.statemem.miobosscorrupt = true
	inst:ChangeNightmare(-TUNING.MIOTAN_BOSS_CORRUPTION_COST)
	return true
end

local function EnableControl(inst)
	if inst.components.playercontroller then
		inst.components.playercontroller:Enable(true)
	end
end

-- Vanilla stategraphs/SGwilson.lua:mermbuffcastspell (765779): use shadow FX without an item and the King's Staff's 8/53/69 frame timing.
local cast = State({
	name = "miobosscorrupt",
	tags = { "doing", "busy", "canrotate" },
	onenter = function(inst)
		inst.sg.statemem.cast = inst.bufferedaction
		if inst.components.playercontroller then
			inst.components.playercontroller:Enable(false)
		end
		inst.components.locomotor:Stop()
		inst.AnimState:PlayAnimation("cointoss_pre")
		inst.AnimState:PushAnimation("cointoss", false)
		inst.SoundEmitter:PlaySound("meta4/casting/shadow", "mermcastspellsound")
	end,
	timeline = {
		FrameEvent(7, function(inst)
			local fx = SpawnPrefab(inst.components.rider:IsRiding() and "horrorfuel_castfx_mount" or "horrorfuel_castfx")
			fx.entity:SetParent(inst.entity)
			inst.sg.statemem.spellfx = fx
		end),
		FrameEvent(8, Control),
		FrameEvent(15, function(inst)
			local light = SpawnPrefab("staff_castinglight")
			light.Transform:SetPosition(inst.Transform:GetWorldPosition())
			light:SetUp({ 102 / 255, 16 / 255, 16 / 255 }, 1.2, 0.33)
			inst.sg.statemem.spelllight = light
		end),
		FrameEvent(53, function(inst)
			local mem = inst.sg.statemem
			if inst.bufferedaction ~= mem.cast or not inst:PerformBufferedAction() then
				Release(mem)
			end
		end),
		FrameEvent(69, function(inst)
			inst.sg:RemoveStateTag("busy")
			EnableControl(inst)
		end),
	},
	events = {
		EventHandler("animqueueover", function(inst)
			if inst.AnimState:AnimDone() then
				inst.sg:GoToState("idle")
			end
		end),
	},
	onexit = function(inst)
		EnableControl(inst)
		local mem = inst.sg.statemem
		if mem.release then
			inst:RemoveEventCallback("onremove", mem.release)
			inst:RemoveEventCallback("enterlimbo", mem.release)
			Release(mem)
		end
		if mem.cast == inst.bufferedaction then
			inst:ClearBufferedAction()
		end
		if mem.spellfx and mem.spellfx:IsValid() then
			mem.spellfx:Remove()
		end
		if mem.spelllight and mem.spelllight:IsValid() then
			mem.spelllight:Remove()
		end
		if inst.sg:HasStateTag("busy") then
			inst.SoundEmitter:KillSound("mermcastspellsound")
		end
	end,
})

-- Vanilla stategraphs/SGwilson_client.lua:mermbuffcastspell (765779): match the dedicated server state for staffless corruption.
local preview = State({
	name = cast.name,
	tags = { "doing", "busy", "canrotate" },
	server_states = { cast.name },
	onenter = function(inst)
		inst.components.locomotor:Stop()
		inst.AnimState:PlayAnimation("cointoss_pre")
		inst.AnimState:PushAnimation("cointoss_lag", false)
		inst:PerformPreviewBufferedAction()
		inst.sg:SetTimeout(2)
	end,
	onupdate = function(inst)
		if inst.sg:ServerStateMatches() then
			if inst.entity:FlattenMovementPrediction() then
				inst.sg:GoToState("idle", "noanim")
			end
		elseif inst.bufferedaction == nil then
			inst.sg:GoToState("idle")
		end
	end,
	ontimeout = function(inst)
		inst:ClearBufferedAction()
		inst.sg:GoToState("idle")
	end,
})

AddStategraphState("wilson", cast)
AddStategraphState("wilson_client", preview)
AddStategraphActionHandler("wilson", ActionHandler(action, cast.name, CanCast))
AddStategraphActionHandler("wilson_client", ActionHandler(action, preview.name, CanCast))
