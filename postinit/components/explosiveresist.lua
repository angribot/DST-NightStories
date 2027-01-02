local Attack = require("nightstories/attackcontext")
local ExplosiveResist = require("components/explosiveresist")
local on_damage = ExplosiveResist.OnExplosiveDamage

-- Vanilla components/explosive.lua:Explosive:OnBurnt (770015): resistance accumulates before GetAttacked can reject a duplicate hit.
function ExplosiveResist:OnExplosiveDamage(...)
	if not Attack.AlreadyHit(self.inst) then
		return on_damage(self, ...)
	end
end
