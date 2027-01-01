local cooking = require("cooking")
local params = require("containers").params

params.meatrack.acceptsstacks = true
params.meatrack_hermit_multi.acceptsstacks = true

params.lunarshadow = GLOBAL.deepcopy(params.slingshot)
params.lunarshadow.widget.slotbg = nil
params.lunarshadow.excludefromcrafting = false
function params.lunarshadow.itemtestfn(container, item, slot)
	return TUNING.LUNARSHADOW.BATTERIES[item.prefab]
end

params.moonlight_shadow = GLOBAL.deepcopy(params.lunarshadow)

params.cookpackage_container = GLOBAL.deepcopy(params.cookpot)
function params.cookpackage_container.itemtestfn(container, item, slot)
	return cooking.IsCookingIngredient(item.prefab) or container.finishing_bundling
end
function params.cookpackage_container.widget.buttoninfo.validfn(inst)
	return inst.replica.container and inst.replica.container:IsFull()
end
params.cookpackage_container.widget.buttoninfo.fn = params.bundle_container.widget.buttoninfo.fn
params.cookpackage_container.widget.buttoninfo.text = GLOBAL.STRINGS.ACTIONS.COOKPACKAGE
params.cookpackage_container.acceptsstacks = nil
