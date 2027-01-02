local Attack = require("nightstories/attackcontext")
local Leap = require("components/aoeweapon_leap")
Leap.DoLeap = Attack.Batch(Leap.DoLeap)
