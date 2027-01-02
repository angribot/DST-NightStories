local Attack = require("nightstories/attackcontext")
local Tackler = require("components/tackler")
local check = Tackler.CheckCollision

function Tackler:CheckCollision(ignores, ...)
	return Attack.RunShared(ignores, check, self, ignores, ...)
end
