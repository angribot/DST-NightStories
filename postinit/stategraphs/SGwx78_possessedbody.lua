local SwingChain = require("nightstories/swingchain")
AddStategraphPostInit("wx78_possessedbody", function(sg)
	SwingChain(sg.states.attack, "horrorchain")
end)
