local AddClassPostConstruct = AddClassPostConstruct
GLOBAL.setfenv(1, GLOBAL)
AddClassPostConstruct("screens/playerhud", function(hud)
	local control = hud.OnControl
	function hud:OnControl(key, down)
		local panel = self.controls and self.controls.crystalpanel
		if panel and TheInput:ControllerAttached() and self.owner.components.playercontroller:IsEnabled() and panel:HandleControl(key, down) then
			return true
		end
		return control(self, key, down)
	end
end)
