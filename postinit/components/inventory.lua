GLOBAL.setfenv(1, GLOBAL)

local Inventory = require("components/inventory")
local apply_damage = Inventory.ApplyDamage

local function restore(self, previous, ...)
	self.absorbingdamage = previous
	return ...
end

function Inventory:ApplyDamage(...)
	local previous = self.absorbingdamage
	self.absorbingdamage = true
	return restore(self, previous, apply_damage(self, ...))
end
