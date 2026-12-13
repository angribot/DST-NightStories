local Widget = require("widgets/widget")
local Image = require("widgets/image")
local ImageButton = require("widgets/imagebutton")
local Text = require("widgets/text")
local Crystals = require("nightstories/crystals")
local send = Crystals.Send

local function icon(parent, id, x, y, callback)
	local button = parent:AddChild(ImageButton("images/hud.xml", "inv_slot.tex"))
	button:SetPosition(x, y)
	button:SetOnClick(callback)
	local tex = Crystals.items[id] .. ".tex"
	button.symbol = button:AddChild(Image(GetInventoryItemAtlas(tex), tex))
	button.symbol:SetSize(54, 54)
	button.symbol:SetClickable(false)
	button:SetHoverText(STRINGS.NAMES[string.upper(Crystals.items[id])])
	return button
end

local function label(parent, x, y, size)
	local text = parent:AddChild(Text(BODYTEXTFONT, size))
	text:SetPosition(x, y)
	text:SetClickable(false)
	return text
end

local Panel = Class(Widget, function(self, owner)
	Widget._ctor(self, "CrystalPanel")
	self.owner = owner
	self.slot = 1
	self.open = icon(self, 3, 0, 0, function()
		self:Open()
	end)
	self.open:SetHoverText(STRINGS.CIVI_CRYSTALS.OPEN)
	self.power = icon(self, 5, 0, -92, function()
		send("toggle")
	end)
	self.hint = label(self, 0, 48, 19)
	self.mode = label(self, 0, -139, 19)
	self.panel = self:AddChild(Widget("crystals"))
	self.panel:SetPosition(-307, 0)
	local bg = self.panel:AddChild(Image("images/global.xml", "square.tex"))
	bg:SetSize(504, 338)
	bg:SetTint(0.06, 0.08, 0.1, 0.94)
	self.rows = {}
	for i = 1, 5 do
		local x = (i - 3) * 94
		local row = icon(self.panel, 2, x, 113, function()
			self.slot = i
			self:Refresh()
		end)
		row.title = label(row, 0, -44, 18)
		row.empty = label(row, 0, 0, 18)
		self.rows[i] = row
	end
	self.choices = {}
	for id = 2, 5 do
		self.choices[id] = icon(self.panel, id, id % 2 == 0 and -96 or 0, 13, function()
			send("change", self.slot, id)
		end)
	end
	local remove = self.panel:AddChild(ImageButton("images/hud.xml", "inv_slot.tex"))
	remove:SetPosition(96, 13)
	remove:SetOnClick(function()
		send("change", self.slot, 1)
	end)
	label(remove, 0, 0, 18):SetString(STRINGS.CIVI_CRYSTALS.REMOVE)
	self.help = label(self.panel, 0, -39, 18)
	self.stats = label(self.panel, 0, -104, 22)
	self.inst:ListenForEvent("crystalsdirty", function()
		self:Refresh()
	end, owner)
	self:Refresh()
	self:StartUpdating()
end)

function Panel:Open()
	send(self.owner.adjustingcrystals:value() and "close" or "open")
end

function Panel:OnUpdate()
	local moon = TheGenericKV:GetKV("celestialchampion_killed") == "1"
	local shadow = TheGenericKV:GetKV("fuelweaver_killed") == "1"
	if self.moon ~= moon or self.shadow ~= shadow then
		self.moon, self.shadow = moon, shadow
		send("unlock", moon, shadow)
	end
	local ghost = self.owner:HasTag("playerghost")
	if self.ghost ~= ghost or self.controller ~= TheInput:ControllerAttached() then
		self.ghost, self.controller = ghost, TheInput:ControllerAttached()
		self:Refresh()
	end
end

local function key(control)
	return TheInput:GetLocalizedControl(TheInput:GetControllerID(), control)
end

function Panel:Refresh()
	local owner = self.owner
	local t = STRINGS.CIVI_CRYSTALS
	local s = Crystals.Stats(owner)
	local lunar = s.alignment > 0
	if self.ghost then
		self.open:Hide()
	else
		self.open:Show()
	end
	self.hint:SetString(self.controller and not self.ghost and key(CONTROL_MAP) .. "+" .. key(CONTROL_INVENTORY_EXAMINE) or "")
	if not self.ghost and math.abs(s.alignment) >= TUNING.CIVI_ACTIVE_THRESHOLD then
		self.power:Show()
		local tex = (lunar and "purebrilliance" or "horrorfuel") .. ".tex"
		self.power.symbol:SetTexture(GetInventoryItemAtlas(tex), tex)
		self.power.symbol:SetTint(1, 1, 1, owner.crystalactive:value() and 1 or 0.45)
		self.power:SetHoverText(lunar and t.MOON or t.SHADOW)
		self.mode:SetString((lunar and t.MOON or t.SHADOW) .. (self.controller and "\n" .. key(CONTROL_MAP) .. "+" .. key(CONTROL_INVENTORY_DROP) or ""))
	else
		self.power:Hide()
		self.mode:SetString("")
	end
	if self.ghost or not owner.adjustingcrystals:value() then
		self.panel:Hide()
		return
	end
	self.panel:Show()
	for i, row in ipairs(self.rows) do
		local id = owner.crystals[i]:value()
		local name = id == 0 and t.LOCKED or t.EMPTY
		if id > 1 then
			local tex = Crystals.items[id] .. ".tex"
			row.symbol:SetTexture(GetInventoryItemAtlas(tex), tex)
			row.symbol:Show()
			name = STRINGS.NAMES[string.upper(Crystals.items[id])]
		else
			row.symbol:Hide()
		end
		row:SetHoverText(name)
		row.empty:SetString(id <= 1 and name or "")
		row.title:SetString(i == 5 and t.ENERGY or tostring(i))
		row.image:SetTint(1, 1, 1, i == self.slot and 1 or 0.45)
	end
	for id, b in pairs(self.choices) do
		if Crystals.Accepts(owner, self.slot, id) then
			b:Show()
		else
			b:Hide()
		end
	end
	self.help:SetString(self.controller and table.concat({
		key(CONTROL_INVENTORY_LEFT),
		key(CONTROL_INVENTORY_RIGHT),
		"   ",
		key(CONTROL_CONTROLLER_ATTACK),
		"      ",
		key(CONTROL_CONTROLLER_ACTION),
		"      ",
		key(CONTROL_INVENTORY_DROP),
		"    ",
		key(CONTROL_CONTROLLER_ALTACTION),
	}, " ") or "")
	self.stats:SetString(
		string.format(
			t.STATS,
			s.load,
			s.max,
			100 * s.max / TUNING.CIVI_BASE_STATUS,
			100 * s.hunger,
			100 * s.attack,
			s.speed,
			100 * s.duration,
			100 * s.drain,
			s.alignment,
			100 * s.bonus,
			STRINGS.NAMES[string.upper(s.favourite[1])]
		)
	)
end

function Panel:HandleControl(control, down)
	if self.ghost then
		return false
	end
	if control == CONTROL_MAP then
		local consumed = self.mapcombo
		self.mapcombo = false
		return not down and consumed
	end
	if TheInput:IsControlPressed(CONTROL_MAP) and (control == CONTROL_INVENTORY_EXAMINE or (control == CONTROL_INVENTORY_DROP and self.power:IsVisible())) then
		if down then
			self.mapcombo = true
			if control == CONTROL_INVENTORY_EXAMINE then
				self:Open()
			else
				send("toggle")
			end
		end
	elseif self.owner.adjustingcrystals:value() then
		if control == CONTROL_INVENTORY_LEFT or control == CONTROL_INVENTORY_RIGHT then
			if down then
				self.slot = (self.slot - 1 + (control == CONTROL_INVENTORY_LEFT and -1 or 1)) % 5 + 1
				self:Refresh()
			end
		elseif control == CONTROL_CONTROLLER_ALTACTION then
			if down then
				send("close")
			end
		elseif control == CONTROL_CONTROLLER_ACTION or control == CONTROL_CONTROLLER_ATTACK or control == CONTROL_INVENTORY_DROP then
			if down then
				local base = self.slot == 5 and 4 or 2
				local id = control == CONTROL_INVENTORY_DROP and 1 or control == CONTROL_CONTROLLER_ATTACK and base or base + 1
				if Crystals.Accepts(self.owner, self.slot, id) then
					send("change", self.slot, id)
				end
			end
		else
			return false
		end
	else
		return false
	end
	return true
end

return Panel
