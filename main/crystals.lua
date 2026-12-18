local AddStategraphState, AddModRPCHandler = AddStategraphState, AddModRPCHandler
local AddStategraphActionHandler = AddStategraphActionHandler
GLOBAL.setfenv(1, GLOBAL)

local Crystals = require("nightstories/crystals")
local adjust = Action()
adjust.id = "ADJUSTCRYSTALS"
local toggle = Action()
toggle.id = "TOGGLECRYSTALS"

local function buildstate(inst, act)
	return inst.sg.sg.actionhandlers[ACTIONS.BUILD].deststate(inst, act)
end

for _, sg in ipairs({ "wilson", "wilson_client" }) do
	AddStategraphActionHandler(sg, ActionHandler(adjust, buildstate))
	AddStategraphActionHandler(sg, ActionHandler(toggle, "domediumaction"))
end

local function cancontrol(inst)
	local c = TheWorld.ismastersim and inst.components or inst.replica
	return not inst:HasTag("playerghost") and not c.health:IsDead() and inst.components.playercontroller:IsEnabled()
end

local function available(inst, action)
	local c = TheWorld.ismastersim and inst.components or inst.replica
	if not cancontrol(inst) or c.inventory:IsHeavyLifting() or c.rider:IsRiding() or inst.components.playeractionpicker:IsBlockingAllActions() then
		return false
	end
	if action == toggle then
		local alignment = TheWorld.ismastersim and inst.crystalalignment or Crystals.Stats(inst).alignment
		return math.abs(alignment) >= TUNING.CIVI_ACTIVE_THRESHOLD
	end
	return true
end

local function perform(act)
	local inst = act.doer
	if inst.sg.statemem.action ~= act or not available(inst, act.action) then
		return false
	end
	if act.action == toggle then
		inst:SetCrystalActive(not inst.crystalactive:value())
	else
		inst.sg:GoToState("adjustcrystals")
	end
	return true
end
adjust.fn = perform
toggle.fn = perform

AddStategraphState(
	"wilson",
	State({
		name = "adjustcrystals",
		tags = { "doing", "nodangle" },
		onenter = function(inst)
			inst.AnimState:PlayAnimation("build_loop", true)
			inst.crystalsession:set((inst.crystalsession:value() + 1) % 65536)
			inst.adjustingcrystals:set(true)
		end,
		onexit = function(inst)
			inst.adjustingcrystals:set(false)
		end,
		events = {
			EventHandler("blockallactions", function(inst, blocking)
				if blocking then
					inst.sg:GoToState("idle")
				end
			end),
		},
	})
)

local actions = { open = adjust, toggle = toggle }

local function handle(inst, op, i, id, session, ...)
	if inst.prefab ~= "civi" then
		return
	end
	if op == "unlock" then
		inst:UnlockCrystals(i, id)
		return
	end
	local adjusting = inst.sg.currentstate.name == "adjustcrystals"
	local action = actions[op]
	local transfer = op == "deposit" or op == "withdraw"
	if transfer and (not adjusting or session ~= inst.crystalsession:value()) then
		return
	end
	if (action or op == "cursor" or transfer) and (inst.sg:HasStateTag("busy") or inst:GetBufferedAction() or not available(inst, action)) then
		return
	end
	if action then
		local ready = inst.sg:HasStateTag("idle") or (adjusting and action == toggle)
		if not ready then
			return
		end
		local locomotor = inst.components.locomotor
		locomotor:Stop()
		locomotor:PushAction(BufferedAction(inst, nil, action), true)
	elseif op == "deposit" then
		inst:DepositCrystal(i, id, ...)
	elseif op == "withdraw" then
		inst:WithdrawCrystal(i, id, ...)
	elseif adjusting and op == "cursor" then
		if type(i) == "number" and type(id) == "number" then
			inst:ClickCrystal(i, id)
		end
	elseif adjusting and cancontrol(inst) then
		if op == "close" then
			inst.sg:GoToState("idle")
		elseif op == "change" and type(i) == "number" and type(id) == "number" then
			inst:ChangeCrystal(i, id)
		end
	end
end
AddModRPCHandler("nightstories", "crystals", handle)

function Crystals.Send(op, ...)
	local action = actions[op]
	if action then
		local inst = ThePlayer
		if TheWorld.ismastersim then
			return handle(inst, op)
		end
		local pc = inst.components.playercontroller
		if pc.locomotor then
			local ready = inst:HasTag("idle") or (action == toggle and inst.adjustingcrystals:value())
			if not ready or not inst.sg:HasStateTag("idle") or not pc:CanLocomote() or pc:IsBusy() or not available(inst, action) then
				return
			end
			pc.locomotor:Stop()
			local act = BufferedAction(inst, nil, action)
			act.preview_cb = function()
				SendModRPCToServer(GetModRPC("nightstories", "crystals"), op)
			end
			return pc.locomotor:PreviewAction(act, true)
		end
	end
	SendModRPCToServer(GetModRPC("nightstories", "crystals"), op, ...)
end
