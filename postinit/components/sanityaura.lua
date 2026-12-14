GLOBAL.setfenv(1, GLOBAL)

local SanityAura = require("components/sanityaura")
local get_aura = SanityAura.GetAura
function SanityAura:GetAura(observer)
	local aura = get_aura(self, observer)
	if aura == 0 or not observer:HasDebuff("buff_friendshiptotem_light") then
		return aura
	end
	-- Vanilla components/sanity.lua:Sanity:Recalc (765779): neg_aura_absorb converts negative auras to gains after GetAura returns.
	local gain = aura > 0 or observer.components.sanity.neg_aura_absorb > 0
	return aura * (gain and TUNING.TOTEM_SANITY_GAIN_MULT or TUNING.TOTEM_SANITY_LOSS_MULT)
end
