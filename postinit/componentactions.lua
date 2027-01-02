local UpvalueUtil = require("glassicapi/upvalue")
local Utils = require("nightstories/utils")

local COMPONENT_ACTIONS = devassert(UpvalueUtil.GetUpvalue(GLOBAL.EntityScript.CollectActions, "COMPONENT_ACTIONS"), "Could not find COMPONENT_ACTIONS")
if COMPONENT_ACTIONS then
	local SCENE = COMPONENT_ACTIONS.SCENE
	local scene_hauntable = SCENE.hauntable
	function SCENE.hauntable(inst, doer, ...)
		if not Utils.IsTwinHauntBlocked(doer, inst) then
			scene_hauntable(inst, doer, ...)
		end
	end
end
