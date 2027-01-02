local ACTIONS = GLOBAL.ACTIONS

local UpvalueUtil = require("glassicapi/upvalue")
local Utils = require("nightstories/utils")

local function heldByPanel(pc, control)
	local hud = pc.inst.HUD
	local panel = hud and hud.controls and hud.controls.crystalpanel
	return pc.handler and panel and panel.heldcontrols[control]
end

AddComponentPostInit("playercontroller", function(pc)
	if pc.inst.prefab ~= "civi" then
		return
	end
	local pressed = pc.IsControlPressed
	function pc:IsControlPressed(control)
		-- Vanilla components/playercontroller.lua:PlayerController:OnUpdate (768513): attack polls IsControlPressed, action polls TheInput and calls OnControl.
		if control == GLOBAL.CONTROL_CONTROLLER_ATTACK and heldByPanel(self, control) then
			return false
		end
		return pressed(self, control)
	end

	local oncontrol = pc.OnControl
	function pc:OnControl(control, down)
		if down and control == GLOBAL.CONTROL_CONTROLLER_ACTION and heldByPanel(self, control) then
			return
		end
		return oncontrol(self, control, down)
	end
end)

local DUMMY_HAUNT_EXCLUDE_TAGS = { "playerghost", "reviving" }

local function filter_haunt(bufferedaction, ...)
	if bufferedaction and bufferedaction.action == ACTIONS.HAUNT and Utils.IsTwinHauntBlocked(bufferedaction.doer, bufferedaction.target) then
		return
	end
	return bufferedaction, ...
end

-- Vanilla components/playercontroller.lua:GetPickupAction (770015): is local, reachable only as an upvalue of PlayerController:GetActionButtonAction
GLOBAL.scheduler:ExecuteInTime(0, function()
	local PlayerController = require("components/playercontroller")

	local get_action_button_action = PlayerController.GetActionButtonAction
	local validate_haunt = UpvalueUtil.GetUpvalue(get_action_button_action, "ValidateHaunt")
	if validate_haunt then
		UpvalueUtil.SetUpvalue(get_action_button_action, "ValidateHaunt", function(target, doer)
			if not validate_haunt(target, doer) then
				return false
			end
			-- Vanilla components/playercontroller.lua:PlayerController:GetActionButtonAction (770015): passes no doer when validating a forced target
			if doer == nil then
				return true
			end
			return not (Utils.IsTwinHauntBlocked(doer, target) or (doer.prefab == "dummy" and target:HasAnyTag(DUMMY_HAUNT_EXCLUDE_TAGS)))
		end)
	end

	function PlayerController:GetActionButtonAction(...)
		return filter_haunt(get_action_button_action(self, ...))
	end
end)
