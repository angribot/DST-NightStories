local forms = TUNING.NIGHTPACK_FORMS
local bygem = {}
local byid = {}

for state, form in pairs(forms) do
	byid[form.id] = state
	if form.gem then
		bygem[form.gem] = state
	end
end

local function CanBlight(state)
	return forms[state] ~= nil and forms[state].blight
end

return {
	forms = forms,
	bygem = bygem,
	byid = byid,
	CanBlight = CanBlight,
}
