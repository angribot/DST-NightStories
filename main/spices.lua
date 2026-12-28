local NS_SPICES = {
	SPICE_CACTUS = {},
	SPICE_MOONGLASS = {
		oneatenfn = function(_inst, eater)
			eater:AddDebuff("buff_glash", "buff_glash")
		end,
	},
}

require("cooking")
local spicedfoods = require("spicedfoods")
local UpvalueUtil = require("glassicapi/upvalue")

local GenerateSpicedFoods = GLOBAL.GenerateSpicedFoods
local SPICES = devassert(UpvalueUtil.GetUpvalue(GenerateSpicedFoods, "SPICES"), "Could not find SPICES")
if not SPICES then
	return
end
GLOBAL.shallowcopy(NS_SPICES, SPICES)

GenerateSpicedFoods(require("preparedfoods"))
GenerateSpicedFoods(require("preparedfoods_warly"))

for _, recipe in pairs(spicedfoods) do
	if NS_SPICES[recipe.spice] ~= nil then
		GLOBAL.AddCookerRecipe("portablespicer", recipe)
	end
end

------------------------------------------------

local AnimState = GLOBAL.AnimState
local anim_state_override_symbol = AnimState.OverrideSymbol
function AnimState:OverrideSymbol(symbol, override_build, override_symbol, ...)
	if symbol == "swap_garnish" and override_build == "spices" and NS_SPICES[override_symbol:upper()] then
		override_build = "ns_spices"
	end
	return anim_state_override_symbol(self, symbol, override_build, override_symbol, ...)
end
