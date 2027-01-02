local Attack = require("nightstories/attackcontext")
local Lunge = require("components/aoeweapon_lunge")
Lunge.DoLunge = Attack.Batch(Lunge.DoLunge)
