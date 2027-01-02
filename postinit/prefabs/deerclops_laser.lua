-- Vanilla prefabs/deerclops_laser.lua:Trigger (770015): direct and scheduled segments share the same targets table.
local patch = require("nightstories/laserchain")(devassert)

AddPrefabPostInit("deerclops_laser", patch)
AddPrefabPostInit("deerclops_laserempty", patch)
