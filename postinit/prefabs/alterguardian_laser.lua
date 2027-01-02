-- Vanilla prefabs/alterguardian_laser.lua:Trigger (770015): direct and scheduled segments share the same targets table.
local patch = require("nightstories/laserchain")(devassert)

AddPrefabPostInit("alterguardian_laser", patch)
AddPrefabPostInit("alterguardian_laserempty", patch)
