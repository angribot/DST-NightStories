GLOBAL.setfenv(1, GLOBAL)
local FiniteUses = require("components/finiteuses")
local Crystals = require("nightstories/crystals")
local use = FiniteUses.Use
function FiniteUses:Use(amount)
	if (amount or 1) > 0 and Crystals.TryFreeUse(self.inst, EQUIPSLOTS.HANDS) then
		return
	end
	return use(self, amount)
end
