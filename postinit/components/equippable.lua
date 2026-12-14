GLOBAL.setfenv(1, GLOBAL)

local Equippable = require("components/equippable")
local get_dapperness = Equippable.GetDapperness
function Equippable:GetDapperness(owner, ignore_wetness, ...)
	local dapperness = get_dapperness(self, owner, ignore_wetness, ...)
	local mult = 1
	if owner and owner:HasDebuff("buff_friendshiptotem_light") then
		mult = dapperness > 0 and TUNING.TOTEM_SANITY_GAIN_MULT or TUNING.TOTEM_SANITY_LOSS_MULT
	end
	return dapperness * mult
end
