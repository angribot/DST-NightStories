GLOBAL.setfenv(1, GLOBAL)

-- Dummy Badge --
local StatusDisplays = require("widgets/statusdisplays")
function StatusDisplays:HideDummyBrain()
	if self.owner and self.owner.prefab == "dummy" then
		if self.brain then
			self.brain:Hide()
		end
		if self.moisturemeter then
			self.moisturemeter:SetPosition(0, -40, 0)
		end
	end
end
local set_ghost_mode = StatusDisplays.SetGhostMode
function StatusDisplays:SetGhostMode(...)
	set_ghost_mode(self, ...)
	self:HideDummyBrain()
	if self.nightmarebadge then
		if self.isghostmode then
			self.nightmarebadge:Hide()
		else
			self.nightmarebadge:Refresh()
			self.nightmarebadge:Show()
		end
	elseif self.owner.prefab == "miotan" then
		local NightmareBadge = require("widgets/nightmarebadge")
		self.nightmarebadge = self:AddChild(NightmareBadge(self.owner))
		self.nightmarebadge:SetPosition(self.column5, 20, 0)
	end
end

local show_status_numbers = StatusDisplays.ShowStatusNumbers
function StatusDisplays:ShowStatusNumbers()
	show_status_numbers(self)
	if self.nightmarebadge then
		self.nightmarebadge.num:Show()
	end
end

local hide_status_numbers = StatusDisplays.HideStatusNumbers
function StatusDisplays:HideStatusNumbers()
	hide_status_numbers(self)
	if self.nightmarebadge then
		self.nightmarebadge.num:Hide()
	end
end
