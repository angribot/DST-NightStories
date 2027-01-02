local Attack = require("nightstories/attackcontext")

AddStategraphPostInit("mosquito", function(sg)
	local burst = sg.states.splat.timeline[1]
	burst.fn = Attack.Batch(burst.fn)
end)
