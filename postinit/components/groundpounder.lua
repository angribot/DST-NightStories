local Attack = require("nightstories/attackcontext")
local GroundPounder = require("components/groundpounder")
local destroy_ring = GroundPounder.DestroyRing

-- Vanilla components/groundpounder.lua:GroundPounder:GroundPound (770015): each delayed ring receives the same ents_hit table.
function GroundPounder:DestroyRing(pt, radius, points, breakobjects, dodamage, pushplatforms, pushitems, spawnfx, ents_hit, ...)
	return Attack.RunShared(ents_hit, destroy_ring, self, pt, radius, points, breakobjects, dodamage, pushplatforms, pushitems, spawnfx, ents_hit, ...)
end

GroundPounder.DestroyPoints = Attack.Batch(GroundPounder.DestroyPoints)
