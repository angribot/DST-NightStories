local Attack = require("nightstories/attackcontext")
local JoustSource = require("components/joustsource")
local check = JoustSource.CheckCollision

function JoustSource:CheckCollision(inst, targets, ...)
	return Attack.RunShared(targets, check, self, inst, targets, ...)
end
