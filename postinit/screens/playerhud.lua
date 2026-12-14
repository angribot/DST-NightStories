local AddClassPostConstruct = AddClassPostConstruct
GLOBAL.setfenv(1, GLOBAL)
AddClassPostConstruct("screens/playerhud", function(hud)
	local control = hud.OnControl
	function hud:OnControl(key, down)
		local panel = self.controls and self.controls.crystalpanel
		local repeatable = key == CONTROL_CONTROLLER_ATTACK or key == CONTROL_CONTROLLER_ACTION
		if panel and repeatable then
			if not down then
				local consumed = panel.heldcontrols[key]
				panel.heldcontrols[key] = nil
				return consumed or control(self, key, down)
			elseif panel.heldcontrols[key] then
				return true
			end
		end
		if panel and TheInput:ControllerAttached() and panel:HandleControl(key, down) then
			if repeatable then
				panel.heldcontrols[key] = true
			end
			return true
		end
		return control(self, key, down)
	end
end)
