local CorruptionUtil = require("nightstories/corruptionutil")

local bosses = { rocky_boss = true, bat_boss = true, worm_boss_head = true }
local redirects = { batbosscave = true, worm_boss_dirt = true }

local OCCUPY_FRAME = 8
local PERFORM_FRAME = 53

local function IsReady(doer)
	return doer.prefab == "miotan" and not IsEntityDeadOrGhost(doer) and doer:HasNightmareHeart()
end

-- Vanilla components/corruption.lua:Corruption:CorruptEnt (768999): never checks whether the target is dead or in limbo
local function CanTarget(target)
	return target:HasTag("nightmarecorruptable") and not target:HasTag("nomagic")
end

local organ_names = { "rocky", "bat", "worm" }
local organs = {}
for i, name in ipairs(organ_names) do
	organs["atrium_ritual_organ_" .. name] = { name = name, next = "atrium_ritual_organ_" .. organ_names[i % #organ_names + 1] }
end

-- Vanilla prefabs/atrium_ritual_organs.lua:SetInRitual (768513): keeps the ritual in the server-only marking field; clients see only the animations
local ritual_anims = { "_rise", "_rise_idle", "_consume" }

local function IsInRitual(organ)
	local name = organs[organ.prefab].name
	for _, anim in ipairs(ritual_anims) do
		if organ.AnimState:IsCurrentAnimation(name .. anim) then
			return true
		end
	end
	return false
end

local function CanTransmuteOrgan(organ)
	return not IsInRitual(organ)
end

-- Vanilla stategraph.lua:StateGraphInstance:GoToState (765779): every transition creates fresh statemem, even when re-entering the same stun.
local function OwnsStun(mem)
	local boss = mem.boss
	return boss and boss:IsValid() and boss.sg.statemem == mem.stun and not mem.stun.exitstate
end

-- Vanilla prefabs/worm_boss.lua:OnRemoveEntity (768999): a dead worm leaves its head behind when its corruption removes it
local function IsLeftoverHead(boss)
	return boss.worm ~= nil and not boss.worm:IsValid()
end

local function IsControlledBoss(boss)
	return boss and boss.sg and boss.sg.statemem.mioheartcorrupt and not IsLeftoverHead(boss)
end

local function IsControlling(target)
	if not target or not target:IsValid() then
		return false
	end
	-- Vanilla prefabs/batbosscave.lua:RedirectStalkerCorruption (765779): resolving a cave spawns a child, unlike the worm's read-only redirect.
	if target.prefab == "batbosscave" then
		return target.components.childspawner:CountChildrenOutside(IsControlledBoss) > 0
	elseif target.prefab == "worm_boss_dirt" and target.RedirectStalkerCorruption then
		return IsControlledBoss(target:RedirectStalkerCorruption())
	end
	return IsControlledBoss(target)
end

local function Release(mem)
	if OwnsStun(mem) then
		mem.boss:PushEventImmediate("interruptcorruption")
	end
	mem.boss = nil
	if mem.figure and mem.figure:IsValid() then
		mem.figure:PushEvent("forcechessstruggle", false)
	end
	mem.figure = nil
end

local function OwnsBoss(target, boss)
	if target.prefab == "worm_boss_dirt" then
		return target.worm == boss.worm
	end
	return target.components.childspawner.childrenoutside[boss] ~= nil
end

local function ResolveBoss(target, inst)
	if not target or not CanTarget(target) or not IsStalkerCorruptable(target, inst) then
		return
	end
	if redirects[target.prefab] then
		local boss = target:RedirectStalkerCorruption(inst)
		if boss and boss:IsValid() and CanTarget(boss) and IsStalkerCorruptable(boss, inst) then
			return boss
		end
	elseif bosses[target.prefab] then
		return target
	end
end

local function StunBoss(target, inst, mem)
	local boss = ResolveBoss(target, inst)
	if not boss or (boss.sg:HasAnyStateTag("stalkercorruptingstun", "stalkercorrupting") and not IsLeftoverHead(boss)) then
		return false
	end
	boss:PushEventImmediate("stalker_corruption_stun")
	if not boss.sg:HasStateTag("stalkercorruptingstun") then
		return false
	end
	mem.boss = boss
	mem.stun = boss.sg.statemem
	mem.stun.mioheartcorrupt = true
	return true
end

-- Vanilla components/corruption.lua:Corruption:OnTargetCorruptable (768513): makes a moon-event figure struggle while the King's Staff casts
local function Struggle(figure, inst, mem)
	figure:PushEvent("forcechessstruggle", true)
	mem.figure = figure
	return true
end

local function StillTargets(target, boss, inst)
	if target == boss then
		return true
	elseif not OwnsBoss(target, boss) then
		return false
	end
	-- Vanilla prefabs/batbosscave.lua:OnSpawnChild (765779): spawning the boss removes nightmarecorruptable from the cave.
	if target.prefab == "batbosscave" then
		return not target:HasTag("nomagic")
	end
	return CanTarget(target) and IsStalkerCorruptable(target, inst) and target:RedirectStalkerCorruption() == boss
end

local function TransmuteOrgan(organ, inst)
	-- Vanilla prefabs/atrium_ritual_organs.lua:Consume (768513): clears marking but keeps the organ until its consume animation ends
	if organ.marking ~= nil or not organ.persists then
		return false
	end
	local replacement = CorruptionUtil.CorruptInto(organ, organs[organ.prefab].next)
	replacement:PushEvent("on_loot_dropped", { dropper = inst })
	return true
end

local function Transmutation(cost, test, apply)
	return {
		cost = cost,
		test = test,
		fn = function(act)
			local inst, item = act.doer, act.target or act.invobject
			local inventory = inst.components.inventory
			if not test(item) then
				return false
			end
			if act.invobject then
				if not inventory:CanAccessItem(item) or inventory:GetActiveItem() == item then
					return false
				end
			elseif item.components.inventoryitem:IsHeld() then
				return false
			end
			return apply(item, inst)
		end,
	}
end

local function CorruptBoss(act)
	local inst = act.doer
	local mem = inst.sg.statemem
	local boss = mem.boss
	if not OwnsStun(mem) or not CanTarget(boss) or not IsStalkerCorruptable(boss, inst) or not StillTargets(act.target, boss, inst) then
		return false
	end
	boss:PushEventImmediate("startcorruption")
	if not boss.sg:HasStateTag("stalkercorrupting") then
		return false
	end
	mem.boss = nil
	boss.sg.statemem.mioheartcorrupt = true
	return true
end

-- Vanilla components/corruption.lua:Corruption:CorruptEnt (768736): forces the nightmare state for 99999 seconds instead of math.huge
local NIGHTMARE_DURATION = 99999

local function Corruption(cost, test, effect, occupy)
	return {
		cost = cost,
		test = test,
		occupy = occupy,
		fn = function(act)
			local target = act.target
			local match = CanTarget(target) and test(target, act.doer)
			return match and effect(target, match)
		end,
	}
end

-- Vanilla components/corruption.lua:Corruption:CorruptEnt (768513): picks its effect in this order but never reports which one applies, which Mio's cost needs
local corruptions = {
	{ cost = "KING_CANE_CORRUPT_BLIGHTED_COOLDOWN", test = IsStalkerCorruptable, occupy = StunBoss, fn = CorruptBoss },
	Corruption("KING_CANE_CORRUPT_NIGHTMARE_COOLDOWN", function(target)
		return target.has_nightmare_state
	end, function(target)
		target:PushEvent("ms_forcenightmarestate", { duration = NIGHTMARE_DURATION })
		return true
	end),
	Corruption("KING_CANE_CORRUPT_FISSURE_COOLDOWN", function(target)
		local manager = TheWorld.components.shadowthrallmanager
		return manager and manager:IsRegisteredFissure(target) and manager
	end, function(target, manager)
		if not manager:ControlFissure(target) then
			return false
		end
		manager:OnDreadstoneMineCooldown()
		return true
	end),
	Corruption("KING_CANE_CORRUPT_CHESSPIECE_COOLDOWN", function(target)
		return target:HasTag("chess_moonevent")
	end, function(target)
		target:PushEvent("shadowchessroar")
		return true
	end, Struggle),
	Corruption("KING_CANE_CORRUPT_CHESSPIECE_COOLDOWN", function(target)
		return target:HasTag("chess")
	end, function(target)
		target:PushEvent("ms_becomeshadowchess")
		return true
	end),
}

local transmutations = {
	shadowheart = Transmutation("KING_CANE_CORRUPT_SHADOWHEART_COOLDOWN", function()
		return true
	end, CorruptionUtil.PossessShadowHeart),
}
local organ_transmutation = Transmutation("KING_CANE_CORRUPT_BLIGHTED_COOLDOWN", CanTransmuteOrgan, TransmuteOrgan)
for prefab in pairs(organs) do
	transmutations[prefab] = organ_transmutation
end

local function GetCheapestCost()
	local cheapest = math.huge
	for _, corruption in ipairs(corruptions) do
		cheapest = math.min(cheapest, TUNING[corruption.cost])
	end
	for _, transmutation in pairs(transmutations) do
		cheapest = math.min(cheapest, TUNING[transmutation.cost])
	end
	return cheapest
end

local function CanCast(doer)
	return IsReady(doer) and doer:GetNightmare() >= GetCheapestCost()
end

local function CanTransmute(item)
	local transmutation = transmutations[item.prefab]
	return transmutation ~= nil and transmutation.test(item)
end

local function CanTargetInspectable(inst)
	return redirects[inst.prefab] and CanTarget(inst) or CanTransmute(inst)
end

local function CanTransmuteInInventory(inst, doer)
	return CanTransmute(inst) and CanCast(doer) and doer.replica.inventory:GetActiveItem() ~= inst
end

local function HandItemTakesRightClick(doer, target)
	local item = doer.replica.inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
	return item ~= nil and item:IsValid() and #doer.components.playeractionpicker:GetEquippedItemActions(target, item, true) > 0
end

-- Vanilla componentactions.lua:inventoryitem (768736): offers carrying a heavy item only on right click unless it has heavylift_lmb
local function ShouldOfferPickup(inst, doer)
	return inst:HasTag("heavy") and CanTarget(inst) and CanCast(doer) and not HandItemTakesRightClick(doer, inst)
end

local function FindCorruption(target, inst)
	local transmutation = transmutations[target.prefab]
	if transmutation then
		return transmutation
	end
	if CanTarget(target) then
		for _, corruption in ipairs(corruptions) do
			if corruption.test(target, inst) then
				return corruption
			end
		end
	end
end

local function CanAfford(inst, corruption)
	return IsReady(inst) and inst:GetNightmare() >= TUNING[corruption.cost]
end

local function Occupy(inst)
	local mem = inst.sg.statemem
	local act = mem.cast
	if inst.bufferedaction ~= act or not act:IsValid() then
		return
	end
	local target = act.target or act.invobject
	local corruption = FindCorruption(target, inst)
	if not corruption or not CanAfford(inst, corruption) or (corruption.occupy and not corruption.occupy(target, inst, mem)) then
		inst:PushEvent("actionfailed", { action = act })
		inst.sg:GoToState("idle")
		return
	end
	mem.corruption = corruption
	if corruption.occupy then
		mem.release = function()
			Release(mem)
		end
		act:AddFailAction(mem.release)
		inst:ListenForEvent("onremove", mem.release)
		inst:ListenForEvent("enterlimbo", mem.release)
	end
end

local function Perform(act)
	local inst = act.doer
	local mem = inst.sg.statemem
	local corruption = mem.corruption
	if mem.cast ~= act or not corruption or not IsReady(inst) or not corruption.fn(act) then
		return false
	end
	inst:ChangeNightmare(-TUNING[corruption.cost])
	return true
end

local function EnableControl(inst)
	if inst.components.playercontroller then
		inst.components.playercontroller:Enable(true)
	end
end

-- Vanilla stategraphs/SGwilson.lua:mermbuffcastspell (768513): use shadow FX without an item and the King's Staff's 8/53/69 frame timing.
local cast = State({
	name = "mioheartcorrupt",
	tags = { "doing", "busy", "canrotate" },
	onenter = function(inst)
		inst.sg.statemem.cast = inst.bufferedaction
		if inst.components.playercontroller then
			inst.components.playercontroller:Enable(false)
		end
		inst.components.locomotor:Stop()
		inst.AnimState:PlayAnimation("cointoss_pre")
		inst.AnimState:PushAnimation("cointoss", false)
		inst.SoundEmitter:KillSound("mermcastspellsound")
		inst.SoundEmitter:PlaySound("meta4/casting/shadow", "mermcastspellsound")
	end,
	timeline = {
		FrameEvent(7, function(inst)
			local fx = SpawnPrefab(inst.components.rider:IsRiding() and "horrorfuel_castfx_mount" or "horrorfuel_castfx")
			fx.entity:SetParent(inst.entity)
			inst.sg.statemem.spellfx = fx
		end),
		FrameEvent(OCCUPY_FRAME, Occupy),
		FrameEvent(15, function(inst)
			local light = SpawnPrefab("staff_castinglight")
			light.Transform:SetPosition(inst.Transform:GetWorldPosition())
			light:SetUp({ 102 / 255, 16 / 255, 16 / 255 }, 1.2, 0.33)
			inst.sg.statemem.spelllight = light
		end),
		FrameEvent(PERFORM_FRAME, function(inst)
			if inst.bufferedaction == inst.sg.statemem.cast then
				inst:PerformBufferedAction()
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

-- Vanilla stategraphs/SGwilson_client.lua:mermbuffcastspell (768513): match the dedicated server state for staffless corruption.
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

return {
	CanCast = CanCast,
	CanTarget = CanTarget,
	CanTargetInspectable = CanTargetInspectable,
	CanTransmuteInInventory = CanTransmuteInInventory,
	ShouldOfferPickup = ShouldOfferPickup,
	IsControlling = IsControlling,
	Perform = Perform,
	Cast = cast,
	Preview = preview,
}
