local Combat = require("components/combat")
local Attack = require("nightstories/attackcontext")
local do_attack = Combat.DoAttack
local do_area_attack = Combat.DoAreaAttack
local get_attacked_internal = Combat.GetAttacked_Internal

function Combat:DoAttack(...)
	return Attack.DoAttack(do_attack, self, ...)
end

function Combat:DoAreaAttack(...)
	return Attack.DoAreaAttack(do_area_attack, self, ...)
end

function Combat:GetAttacked_Internal(...)
	return Attack.Receive(get_attacked_internal, self, ...)
end
