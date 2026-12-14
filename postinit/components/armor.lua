GLOBAL.setfenv(1, GLOBAL)

local Armor = require("components/armor")
local Crystals = require("nightstories/crystals")
local take_damage = Armor.TakeDamage

function Armor:TakeDamage(damage_amount)
	if damage_amount > 0 and Crystals.TryFreeUse(self.inst) then
		damage_amount = 0
	end
	return take_damage(self, damage_amount)
end
