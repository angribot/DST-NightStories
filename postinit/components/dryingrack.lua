local UpvalueUtil = require("glassicapi/upvalue")

local DryingRack = require("components/dryingrack")
local on_done_drying, fn_i, scope_fn = UpvalueUtil.GetUpvalue(DryingRack.LongUpdate, "OnDoneDrying")

local function TakeStack(product, count)
	local stackable = product.components.stackable
	if stackable == nil then
		return 1
	end
	local size = math.min(count, stackable.maxsize)
	stackable:SetStackSize(size)
	return size
end

local function GiveStacks(prefab, count, give)
	while count > 0 do
		local product = GLOBAL.SpawnPrefab(prefab)
		if product == nil then
			return
		end
		count = count - TakeStack(product, count)
		give(product)
	end
end

local function OnDoneDrying(inst, self, item)
	local stacksize = item and item.components.stackable and item.components.stackable.stacksize or 1
	if stacksize <= 1 then
		return on_done_drying(inst, self, item)
	end

	-- Vanilla components/dryingrack.lua:OnDoneDrying (765779): gives one product per dried item, whatever its stack size
	local container = self.container
	local give_item = GLOBAL.rawget(container, "GiveItem")
	local given = 0
	container.GiveItem = function(_, product, ...)
		container.GiveItem = give_item
		given = TakeStack(product, stacksize)
		return container:GiveItem(product, ...)
	end
	local build = item.components.dryable ~= nil and item.components.dryable:GetDriedBuildFile() or nil
	local product = on_done_drying(inst, self, item)
	container.GiveItem = give_item
	if product ~= nil then
		local inventoryitem = product.components.inventoryitem
		GiveStacks(product.prefab, stacksize - given, function(rest)
			if inventoryitem ~= nil and rest.components.inventoryitem ~= nil then
				rest.components.inventoryitem:InheritMoisture(inventoryitem:GetMoisture(), inventoryitem:IsWet())
			end
			container:GiveItem(rest)
			local slot = container:GetItemSlot(rest)
			if slot ~= nil and build ~= nil and self.dryinginfo[rest] == nil then
				self.dryinginfo[rest] = { build = build }
				if self.showitemfn ~= nil then
					self.showitemfn(self.inst, slot, rest.prefab, build)
				end
			end
		end)
	end
	return product
end

-- Vanilla components/stackable.lua:Stackable:Put (765779): merges into the slot's item without an itemget, so the item keeps its drying time
local function DiluteDryTime(self, item, data)
	local info = self.dryinginfo[item]
	local added = data.stacksize - (data.oldstacksize or data.stacksize)
	if info == nil or added <= 0 or item.components.dryable == nil then
		return
	end
	local remaining = info.task ~= nil and GLOBAL.GetTaskRemaining(info.task) or info.drytime
	if remaining == nil then
		return
	end
	remaining = (remaining * data.oldstacksize + item.components.dryable:GetDryTime() * added) / data.stacksize
	if info.task ~= nil then
		info.task:Cancel()
		info.task = self.inst:DoTaskInTime(remaining, OnDoneDrying, self, item)
	else
		info.drytime = remaining
	end
end

local on_get_item = DryingRack.OnGetItem
local on_lose_item = DryingRack.OnLoseItem

local function OnGetItem(self, item, ...)
	on_get_item(self, item, ...)
	if self.dryinginfo[item] ~= nil and item.components.stackable ~= nil then
		if self._onstacksizechange == nil then
			self._onstacksizechange = function(_item, data)
				DiluteDryTime(self, _item, data)
			end
		end
		self.inst:ListenForEvent("stacksizechange", self._onstacksizechange, item)
	end
end

local function OnLoseItem(self, item, ...)
	if self._onstacksizechange ~= nil then
		self.inst:RemoveEventCallback("stacksizechange", self._onstacksizechange, item)
	end
	return on_lose_item(self, item, ...)
end

if devassert(on_done_drying, "Could not find OnDoneDrying") then
	GLOBAL.debug.setupvalue(scope_fn, fn_i, OnDoneDrying)
	DryingRack.OnGetItem = OnGetItem
	DryingRack.OnLoseItem = OnLoseItem
end

-- Vanilla components/dryingrack.lua:InstantDry (765779): copy that dries every item in the stack
local function InstantDry(item, container)
	local slot = container:GetItemSlot(item)
	local product = item.components.dryable and item.components.dryable:GetProduct() or nil
	local stacksize = item and item.components.stackable and item.components.stackable.stacksize or 1
	if slot and product then
		GiveStacks(product, stacksize, function(dried)
			GLOBAL.LaunchAt(dried, container.inst, nil, 0.25, 1)
		end)
		item:Remove()
	end
end

-- Vanilla standardcomponents.lua:DefaultBurntStructureFn (770015): calls OnBurnt before removing the rack and its container.
function DryingRack:OnBurnt()
	self.container:ForEachItem(InstantDry, self.container)
end
