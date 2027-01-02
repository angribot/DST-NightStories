local Attack = require("nightstories/attackcontext")
local Aura = require("components/aura")
local tick = Aura.OnTick

function Aura:OnTick(...)
	return Attack.RunAura(tick, self, ...)
end
