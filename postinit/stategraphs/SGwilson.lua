local Attack = require("nightstories/attackcontext")
local SwingChain = require("nightstories/swingchain")

AddStategraphPostInit("wilson", function(sg)
	SwingChain(sg.states.attack, "horrorchain")
	SwingChain(sg.states.dojostleaction, "horrorchain")
	for _, event in ipairs(sg.states.attack.timeline) do
		local fn = event.fn
		event.fn = function(inst, ...)
			if inst.sg.statemem.ismoosesmash then
				return Attack.RunMoose(fn, inst, ...)
			end
			return fn(inst, ...)
		end
	end
end)
