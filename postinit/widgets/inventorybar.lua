AddClassPostConstruct("widgets/inventorybar", function(inv)
	if inv.owner.prefab ~= "civi" then
		return
	end
	for _, name in ipairs({ "CursorLeft", "CursorRight" }) do
		local move = inv[name]
		inv[name] = function(self)
			local panel = self.owner.HUD.controls.crystalpanel
			if not self.open and GLOBAL.TheInput:ControllerAttached() and panel.panel:IsVisible() and self.owner.components.playercontroller:IsEnabled() then
				return
			end
			return move(self)
		end
	end
end)
