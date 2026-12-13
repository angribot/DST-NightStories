GLOBAL.setfenv(1, GLOBAL)
local FiniteUses = require("components/finiteuses")
local use = FiniteUses.Use
function FiniteUses:Use(amount)
	local c = self.inst.components
	if c.forgerepairable and c.inventoryitem and (amount or 1) > 0 then
		local owner = c.inventoryitem.owner
		local value = owner and owner.crystalalignment or 0
		if
			math.abs(value) >= TUNING.CIVI_FREE_USE_THRESHOLD
			and owner.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS) == self.inst
			and c.forgerepairable.repairmaterial == (value > 0 and FORGEMATERIALS.LUNARPLANT or FORGEMATERIALS.VOIDCLOTH)
			and math.random() < TUNING.CIVI_FREE_USE
		then
			return
		end
	end
	return use(self, amount)
end
