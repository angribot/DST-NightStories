local AddStategraphState, AddModRPCHandler = AddStategraphState, AddModRPCHandler
local AddStategraphActionHandler = AddStategraphActionHandler
GLOBAL.setfenv(1, GLOBAL)

local adjust = Action({ actionmeter = true })
adjust.id = "ADJUSTCRYSTALS"
AddStategraphActionHandler("wilson", ActionHandler(adjust, "dolongaction"))
adjust.fn = function(act)
	local inst = act.doer
	if not inst.components.health:IsDead() and inst.sg.currentstate.name == "dolongaction" then
		inst.sg:GoToState("adjustcrystals")
		return true
	end
end

AddStategraphState(
	"wilson",
	State({
		name = "adjustcrystals",
		tags = { "doing", "nodangle" },
		onenter = function(inst)
			inst.AnimState:PlayAnimation("build_loop", true)
			inst.adjustingcrystals:set(true)
		end,
		onexit = function(inst)
			inst.adjustingcrystals:set(false)
		end,
	})
)

AddModRPCHandler("nightstories", "crystals", function(inst, op, i, id)
	if inst.prefab ~= "civi" then
		return
	end
	if op == "unlock" then
		inst:UnlockCrystals(i, id)
		return
	end
	local c = inst.components
	if inst:HasTag("playerghost") or c.health:IsDead() or not c.playercontroller:IsEnabled() then
		return
	end
	if op == "toggle" then
		inst:SetCrystalActive(not inst.crystalactive:value())
	elseif inst.sg.currentstate.name == "adjustcrystals" then
		if op == "close" then
			inst.sg:GoToState("idle")
		elseif op == "change" and type(i) == "number" and type(id) == "number" then
			inst:ChangeCrystal(i, id)
		end
	elseif op == "open" and inst.sg:HasStateTag("idle") and not inst.sg:HasStateTag("busy") and not c.inventory:IsHeavyLifting() and not c.rider:IsRiding() then
		local action = BufferedAction(inst, nil, adjust)
		action.options.no_predict_fastforward = true
		inst:PushBufferedAction(action)
	end
end)
