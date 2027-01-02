local Utils = require("nightstories/utils")

local active = {}
local nearby_tags = { "horrorchain", "_combat" }

local function register(inst)
	active[inst] = true
end

local function unregister(inst)
	active[inst] = nil
end

local function add_member(target, duration)
	if not Utils.TargetTestFn(target) or target.isplayer or target:HasTag("player") then
		return
	end
	local chain = target.components.horrorchain or target:AddComponent("horrorchain")
	chain:SetMinDuration(duration)
end

local function get_nearby_members(member)
	local members = {}
	if active[member] then
		local x, y, z = member.Transform:GetWorldPosition()
		for _, ent in ipairs(TheSim:FindEntities(x, y, z, TUNING.HORRORCHAIN_DIST, nearby_tags)) do
			if ent ~= member and active[ent] then
				members[#members + 1] = ent
			end
		end
	end
	return members
end

local function by_guid(a, b)
	return a.GUID < b.GUID
end

local function reserve_group(seed, hits, pending)
	local candidates, xs, zs = {}, {}, {}
	for inst in pairs(active) do
		if not hits[inst] and inst:IsValid() and not inst:IsInLimbo() then
			local x, _, z = inst.Transform:GetWorldPosition()
			candidates[#candidates + 1] = inst
			xs[inst], zs[inst] = x, z
		end
	end
	if #candidates == 0 then
		return
	end

	local radius_sq = TUNING.HORRORCHAIN_DIST ^ 2
	local x, _, z = seed.Transform:GetWorldPosition()
	local group = {}
	local index = 1
	while #candidates > 0 do
		for i = #candidates, 1, -1 do
			local member = candidates[i]
			local dx, dz = xs[member] - x, zs[member] - z
			if dx * dx + dz * dz <= radius_sq then
				hits[member] = pending
				group[#group + 1] = member
				candidates[i] = candidates[#candidates]
				candidates[#candidates] = nil
			end
		end
		local next_member = group[index]
		if next_member == nil then
			break
		end
		x, z = xs[next_member], zs[next_member]
		index = index + 1
	end
	if #group > 0 then
		table.sort(group, by_guid)
		return group
	end
end

return {
	Register = register,
	Unregister = unregister,
	AddMember = add_member,
	GetNearbyMembers = get_nearby_members,
	ReserveGroup = reserve_group,
}
