local Attack = require("nightstories/attackcontext")
AddComponentPostInit("projectile", function(self)
	self.Hit = Attack.Batch(self.Hit)
end)
