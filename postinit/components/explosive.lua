local Attack = require("nightstories/attackcontext")
local Explosive = require("components/explosive")
Explosive.OnBurnt = Attack.Batch(Explosive.OnBurnt)
