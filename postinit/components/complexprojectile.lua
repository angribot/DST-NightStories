local Attack = require("nightstories/attackcontext")
local ComplexProjectile = require("components/complexprojectile")
local hit = ComplexProjectile.Hit

-- Vanilla stategraphs/SGshadowthrall_wings.lua:cast (770015): six impacts share one victim list.
function ComplexProjectile:Hit(...)
	local key = self.inst.prefab == "shadowthrall_projectile_fx" and self.inst.targets or nil
	return Attack.RunShared(key, hit, self, ...)
end
