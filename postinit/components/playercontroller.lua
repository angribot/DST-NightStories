local AddComponentPostInit = AddComponentPostInit
GLOBAL.setfenv(1, GLOBAL)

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
		if control == CONTROL_CONTROLLER_ATTACK and heldByPanel(self, control) then
			return false
		end
		return pressed(self, control)
	end

	local oncontrol = pc.OnControl
	function pc:OnControl(control, down)
		if down and control == CONTROL_CONTROLLER_ACTION and heldByPanel(self, control) then
			return
		end
		return oncontrol(self, control, down)
	end
end)
