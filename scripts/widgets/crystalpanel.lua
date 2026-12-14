local Widget = require("widgets/widget")
local Image = require("widgets/image")
local ImageButton = require("widgets/imagebutton")
local Text = require("widgets/text")
local UIAnim = require("widgets/uianim")
local Crystals = require("nightstories/crystals")
local send = Crystals.Send
local atlas = "images/crystalpanel.xml"
local diamonds = { [2] = "diamond_dark.tex", [3] = "diamond_light.tex" }
local wood = {
	{ 61 / 255, 41 / 255, 15 / 255, 0.65 },
	{ 93 / 255, 66 / 255, 34 / 255, 0.65 },
}
local tabcolors = {
	[4] = { { 0.84, 0.8, 0.92, 1 }, { 0.94, 0.9, 1, 1 } },
	[5] = { { 0.09, 0.11, 0.25, 1 }, { 0.2, 0.22, 0.42, 1 } },
}
local colors = { [4] = { 0.78, 0.61, 1, 1 }, [5] = { 0.36, 0.89, 1, 1 } }

local function art(parent, tex, w, h, x, y)
	local image = parent:AddChild(Image(atlas, tex .. ".tex"))
	image:SetSize(w, h)
	image:SetPosition(x or 0, y or 0)
	image:SetClickable(false)
	return image
end

local function item(image, id, height)
	local tex = Crystals.items[id] .. ".tex"
	image:SetTexture(GetInventoryItemAtlas(tex), tex)
	local scale = height / (id < 4 and 47 or 64)
	image:SetSize(64 * scale, 64 * scale)
	image:SetPosition((id < 4 and 1 or id == 4 and -1 or 0) * scale, id < 4 and 0.5 * scale or 0)
end

local function symbol(parent)
	local image = parent:AddChild(Image())
	image:SetClickable(false)
	return image
end

local function visible(widget, show)
	if widget.shown == show then
		return
	end
	if show then
		widget:Show()
	else
		widget:Hide()
	end
end

local function cursorId(owner)
	local active = owner.replica.inventory:GetActiveItem()
	if active == nil then
		return 1
	end
	return Crystals.ItemId(active)
end

local function socket(self, i, x, y)
	local core = i == 5
	local button = self.panel:AddChild(ImageButton(atlas, core and "disc.tex" or "socket.tex"))
	button.base = core and 4 or 2
	button:SetPosition(x, y)
	button.scale_on_focus = false
	button.move_on_click = false
	button:ForceImageSize(core and 78 or 52, core and 78 or 66)
	button:SetControl(CONTROL_PRIMARY)
	button:SetOnDown(function()
		local owner = self.owner
		if self:CanEdit() then
			if TheInput:IsControlPressed(CONTROL_FORCE_TRADE) then
				local id = owner.crystals[i]:value()
				if id > 1 then
					send("withdraw", i, id, owner.crystalsession:value(), owner.crystalrevisions[i]:value())
				end
				return
			end
			local id = cursorId(owner)
			if id and Crystals.Accepts(owner, i, id) then
				send("cursor", i, id)
			end
		end
	end)
	if core then
		button.frame = art(button, "core", 120, 120)
	end
	button.highlight = art(button, "disc", core and 110 or 76, core and 110 or 88)
	button.highlight:MoveToBack()
	button.highlight:SetTint(1, 0.8, 0.42, 0.85)
	button:SetOnGainFocus(function()
		button.highlight:Show()
	end)
	button:SetOnLoseFocus(function()
		visible(button.highlight, self.controller and self.slot == i)
	end)
	button.symbol = symbol(button)
	button.lock = button:AddChild(Image("images/skilltree.xml", "locked.tex"))
	local size = core and 38 or 24
	button.lock:SetSize(size, size)
	button.lock:SetTint(0.9, 0.85, 0.8, 1)
	button.lock:SetClickable(false)
	return button
end

local function animation(parent, build)
	local anim = parent:AddChild(UIAnim())
	anim:SetClickable(false)
	local state = anim:GetAnimState()
	state:SetBank(build)
	state:SetBuild(build)
	state:AnimateWhilePaused(false)
	return anim
end

local function pulse(line, elapsed)
	local progress = elapsed / 0.48
	if progress < 1 then
		local r = 30 + 36 * progress
		line.spark:SetPosition(line.x * r, line.y * r)
	end
	visible(line.spark, progress < 1)
end

local function key(control)
	return TheInput:GetLocalizedControl(TheInput:GetControllerID(), control)
end

local function slotKeys()
	local scheme = TheInput:GetActiveControlScheme(CONTROL_SCHEME_CAM_AND_INV)
	if scheme >= 2 and scheme <= 7 then
		return TheInput:GetLocalizedVirtualDirectionalControl(
			TheInput:GetControllerID(),
			scheme <= 3 and "rstick" or "dpad",
			CONTROL_CAM_AND_INV_MODIFIER,
			scheme >= 3 and scheme <= 5
		)
	end
	return key(VIRTUAL_CONTROL_INV_LEFT) .. " " .. key(VIRTUAL_CONTROL_INV_RIGHT)
end

local function updateTab(tab, mapfocus, pinned, compact)
	local focused = tab.shown and (tab.button.focus or mapfocus)
	local extended = focused or pinned
	if tab.extended ~= extended or tab.compact ~= compact then
		tab.extended = extended
		tab.compact = compact
		local scale = compact and 0.54 or 1
		tab.button:SetScale(scale)
		tab:MoveTo(tab:GetLocalPosition(), Vector3((extended and tab.extendx or -20) * scale, tab.y * scale, 0), 0.12)
	end
	if tab.fillcolors then
		tab.fill:SetTint(unpack(tab.fillcolors[extended and 2 or 1]))
	else
		visible(tab.glow, extended)
	end
	if focused then
		local prefix = mapfocus and key(CONTROL_MAP) .. "+" .. key(tab.control) .. "  " or ""
		tab.hint:SetString(prefix .. tab.title)
		local width = tab.hint:GetRegionSize()
		local gap = compact and 150 or 40
		tab.hint:SetPosition(-gap - width / 2, 0)
		tab.hint:Show()
	else
		tab.hint:Hide()
	end
end

local function sideTab(parent, tex, y, control, callback)
	local isopenbutton = tex == "tab.tex"
	local tab = parent:AddChild(Widget("CrystalTab"))
	tab.y = y
	tab.control = control
	tab.extendx = isopenbutton and -26 or -31
	tab.extended = false
	tab:SetPosition(-20, y)
	tab.button = tab:AddChild(ImageButton(atlas, tex))
	tab.button.scale_on_focus = false
	tab.button.move_on_click = false
	tab.button:ForceImageSize(64, isopenbutton and 84 or 72)
	tab.button:SetControl(CONTROL_PRIMARY)
	tab.button:SetOnClick(function()
		if tab:IsVisible() and not parent.owner:HasTag("playerghost") then
			callback()
		end
	end)
	local function onfocus()
		parent:UpdateTabs()
	end
	tab.button:SetOnGainFocus(onfocus)
	tab.button:SetOnLoseFocus(onfocus)
	if isopenbutton then
		tab.fill = art(tab.button, "tab_fill", 64, 68)
	else
		tab.base = art(tab.button, "disc", 44, 44)
		tab.glow = art(tab.button, "disc", 44, 44)
		tab.glow:SetTint(1, 0.85, 0.58, 0.5)
		tab.glow:Hide()
	end
	tab.hint = tab:AddChild(Text(NEWFONT_OUTLINE, 22))
	tab.hint:SetClickable(false)
	return tab
end

local Panel = Class(Widget, function(self, owner)
	Widget._ctor(self, "CrystalPanel")
	self.owner = owner
	self.slot = 1
	self.elapsed = 0
	self.heldcontrols = {}
	self.ghost = owner:HasTag("playerghost")
	self.controller = TheInput:ControllerAttached()
	self.mapfocus = false
	self.open = sideTab(self, "tab.tex", 46, VIRTUAL_CONTROL_INV_ACTION_UP, function()
		self:Open()
	end)
	self.open.symbol = symbol(self.open.button)
	self.diamonds = {}
	for i, pos in ipairs({ { -20, 27 }, { 1, 35 }, { -20, -27 }, { 1, -35 } }) do
		self.diamonds[i] = art(self.open.button, "diamond", 12, 16, pos[1], pos[2])
	end
	self.power = sideTab(self, "power.tex", -48, VIRTUAL_CONTROL_INV_ACTION_DOWN, function()
		send("toggle")
	end)
	self.power.ring = art(self.power.button, "disc", 36, 36)
	self.power.badge = animation(self.power.button, "status_meter")
	self.power.badge:GetAnimState():Hide("frame")
	self.panel = self:AddChild(Widget("crystals"))
	self.panel:SetPosition(-284, 0)
	self.panel:MoveToBack()
	self.panel:Hide()
	local board = self.panel:AddChild(Image(atlas, "board.tex"))
	board:SetSize(300, 300)
	self.background = self.panel:AddChild(Widget("CrystalBackground"))
	self.slots = {}
	self.lines = {}
	for i, dir in ipairs({ { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } }) do
		local x, y = dir[1], dir[2]
		local track = art(self.panel, "track", 44, 44, x * 46, y * 46)
		track:SetScale(x, y)
		local current = art(self.panel, "current", 44, 44, x * 46, y * 46)
		current:SetScale(x, y)
		self.lines[i] = { x = x, y = y, current = current, spark = art(self.panel, "spark", 18, 18) }
		self.slots[i] = socket(self, i, x * 86, y * 86)
	end
	self.slots[5] = socket(self, 5, 0, 0)
	self.help = self.panel:AddChild(Text(NEWFONT_OUTLINE, 18))
	self.help:SetPosition(0, -162)
	self.help:SetClickable(false)
	self.inst:ListenForEvent("crystalsdirty", function()
		self:Refresh()
	end, owner)
	self:Refresh()
	self:StartUpdating()
end)

function Panel:Open()
	send(self.owner.adjustingcrystals:value() and "close" or "open")
end

function Panel:CanEdit()
	return self.panel:IsVisible() and self.owner.adjustingcrystals:value() and not self.owner:HasTag("playerghost")
end

function Panel:UpdateTabs()
	updateTab(self.open, self.mapfocus, self.panel.shown, self.compact)
	updateTab(self.power, self.mapfocus, false, self.compact)
end

function Panel:SetFavor(alignment, pre)
	local favor = alignment > 0 and "skills_lunar" or alignment < 0 and "skills_shadow" or nil
	if favor == self.favor then
		return
	end
	self.favor = favor
	if self.overlay then
		self.overlay:Kill()
		self.overlay = nil
	end
	if favor then
		self.overlay = animation(self.background, favor)
		self.overlay:SetScale(0.49, 0.61)
		self.overlay:SetPosition(0, -6)
		local state = self.overlay:GetAnimState()
		state:SetMultColour(0.8, 0.8, 0.8, 0.42)
		state:PlayAnimation(pre and "pre" or "idle", false)
		local chance = favor == "skills_lunar" and 0.05 or 0.3
		self.overlay.inst:ListenForEvent("animover", function()
			local twitch = state:IsCurrentAnimation("idle") and math.random() < chance
			state:PlayAnimation(twitch and "twitch" or "idle", false)
		end)
	end
end

function Panel:UpdateLines(energy)
	local color = colors[energy]
	local restart = self.energy ~= energy
	for i, line in ipairs(self.lines) do
		local id = self.owner.crystals[i]:value()
		if id > 1 and line.id ~= id then
			restart = true
		end
		if color and id > 1 then
			line.current:SetTint(unpack(color))
			line.current:Show()
		else
			line.current:Hide()
			line.spark:Hide()
		end
		line.id = id
	end
	if restart then
		self.elapsed = 0
		for _, line in ipairs(self.lines) do
			if line.current.shown then
				pulse(line, 0)
			end
		end
	end
	self.energy = energy
end

function Panel:OnUpdate(dt)
	for control in pairs(self.heldcontrols) do
		if not TheInput:IsControlPressed(control) then
			self.heldcontrols[control] = nil
		end
	end
	local showing = self.panel:IsVisible()
	if self.showing ~= showing then
		self.showing = showing
		self:SetFavor(showing and Crystals.Stats(self.owner).alignment or 0)
		if not showing then
			self.panel:ClearFocus()
		end
	end
	if showing then
		self.elapsed = (self.elapsed + dt) % 2.5
		for _, line in ipairs(self.lines) do
			if line.current.shown then
				pulse(line, self.elapsed)
			end
		end
	end
	local moon = TheGenericKV:GetKV("celestialchampion_killed") == "1"
	local shadow = TheGenericKV:GetKV("fuelweaver_killed") == "1"
	if self.moon ~= moon or self.shadow ~= shadow then
		self.moon, self.shadow = moon, shadow
		send("unlock", moon, shadow)
	end
	local pack = not TheInput:ControllerAttached() and not Profile:GetIntegratedBackpack() and self.owner.replica.inventory:GetOverflowContainer()
	local compact = pack and pack:IsOpenedBy(self.owner) or false
	if self.compact ~= compact then
		self.compact = compact
		self.panel:SetPosition(compact and -362 or -284, 0)
		self:UpdateTabs()
	end
	local ghost = self.owner:HasTag("playerghost")
	if self.ghost ~= ghost or self.controller ~= TheInput:ControllerAttached() then
		self.ghost, self.controller = ghost, TheInput:ControllerAttached()
		self.mapfocus = false
		self:Refresh()
	end
	if self.mapfocus and (not TheInput:IsControlPressed(CONTROL_MAP) or not self:IsVisible() or not self.owner.components.playercontroller:IsEnabled()) then
		self.mapfocus = false
		self:UpdateTabs()
	end
end

function Panel:Refresh()
	local owner = self.owner
	local t = STRINGS.CIVI_CRYSTALS
	local s = Crystals.Stats(owner)
	local lunar = s.alignment > 0
	if self.ghost then
		self:ClearFocus()
		self.open:Hide()
	else
		self.open:Show()
	end
	self.open.title = owner.adjustingcrystals:value() and STRINGS.UI.HELP.CLOSE or t.OPEN
	local energy = owner.crystals[5]:value()
	local powered = energy > 1
	item(self.open.symbol, powered and energy or 3, powered and 38 or 40)
	self.open.fillcolors = tabcolors[energy] or wood
	for i, diamond in ipairs(self.diamonds) do
		diamond:SetTexture(atlas, diamonds[owner.crystals[i]:value()] or "diamond.tex")
		diamond:SetSize(12, 16)
	end
	if not self.ghost and math.abs(s.alignment) >= TUNING.CIVI_ACTIVE_THRESHOLD then
		self.power:Show()
		local active = owner.crystalactive:value()
		local state = self.power.badge:GetAnimState()
		state:OverrideSymbol("icon", "status_sanity", lunar and "lunacy_icon" or "icon")
		state:SetPercent("frame", lunar and 0 or 1)
		self.power.badge:SetScale(lunar and 0.96 or 0.84)
		self.power.badge:SetPosition(lunar and 0 or -2, lunar and 0 or 6)
		local brightness = active and 1 or 0.62
		state:SetMultColour(brightness, brightness, brightness, 1)
		local enlightened = lunar and active
		if enlightened and not self.power.lunacy then
			local backing = animation(self.power.button, "status_meter")
			backing:SetScale(0.8)
			backing:GetAnimState():OverrideSymbol("bg", "status_sanity", "lunacy_bg")
			backing:GetAnimState():PlayAnimation("bg")
			local fill = animation(backing, "status_meter"):GetAnimState()
			-- Vanilla widgets/sanitybadge.lua:SanityBadge:DoTransition (765779): applies LUNACY_TINT to the Enlightenment meter fill
			fill:SetMultColour(191 / 255, 232 / 255, 240 / 255, 1)
			fill:SetPercent("anim", 0)
			backing:MoveToBack()
			self.power.button.image:MoveToBack()
			self.power.lunacy = backing
		end
		if self.power.lunacy then
			visible(self.power.lunacy, enlightened)
		end
		visible(self.power.base, not enlightened)
		visible(self.power.ring, not enlightened)
		if not enlightened then
			local color = colors[energy]
			self.power.base:SetTint(color[1], color[2], color[3], active and 1 or 0.2)
			self.power.ring:SetTint(0.08, 0.06, 0.13, active and 0.35 or 0.9)
		end
		self.power.title = lunar and t.MOON or t.SHADOW
	else
		self.power:ClearFocus()
		self.power:Hide()
	end
	if self.ghost or not owner.adjustingcrystals:value() then
		self:SetFavor(0)
		self.energy = nil
		self.panel:ClearFocus()
		self.panel:Hide()
		self.slot = 1
		self:UpdateTabs()
		return
	end
	local wasVisible = self.panel:IsVisible()
	self.panel:Show()
	self:UpdateTabs()
	for i, button in ipairs(self.slots) do
		local id = owner.crystals[i]:value()
		local name = id == 0 and t.LOCKED or t.EMPTY
		if id > 1 then
			item(button.symbol, id, i == 5 and 54 or 47)
			name = STRINGS.NAMES[string.upper(Crystals.items[id])]
		end
		visible(button.symbol, id > 1)
		local locked = id == 0
		if button.locked ~= locked then
			button.locked = locked
			if i == 5 then
				button.frame:SetTexture(atlas, locked and "core_locked.tex" or "core.tex")
				button.frame:SetSize(120, 120)
			else
				button:SetTextures(atlas, locked and "socket_locked.tex" or "socket.tex")
			end
			visible(button.lock, locked)
		end
		button:SetHoverText(i == 5 and t.ENERGY .. "  " .. name or name, { offset_y = 54 })
	end
	self:SetFavor(self.panel:IsVisible() and s.alignment or 0, wasVisible)
	self:UpdateLines(energy)
	if energy == 4 then
		self.slots[5].image:SetTint(0.83, 0.71, 0.98, 1)
	elseif energy == 5 then
		self.slots[5].image:SetTint(0.12, 0.32, 0.46, 1)
	else
		self.slots[5].image:SetTint(0.16, 0.1, 0.08, 1)
	end
	self:UpdateSelection()
end

function Panel:UpdateSelection()
	for i, button in ipairs(self.slots) do
		visible(button.highlight, button.focus or self.controller and self.slot == i)
	end
	if self.controller then
		local base = self.slots[self.slot].base
		self.help:SetString(table.concat({
			slotKeys(),
			key(CONTROL_CONTROLLER_ATTACK) .. STRINGS.NAMES[string.upper(Crystals.items[base])],
			key(CONTROL_CONTROLLER_ACTION) .. STRINGS.NAMES[string.upper(Crystals.items[base + 1])],
			key(self.power.control) .. STRINGS.CIVI_CRYSTALS.REMOVE,
			key(CONTROL_CONTROLLER_ALTACTION) .. STRINGS.UI.HELP.CLOSE,
		}, "  "))
	end
	visible(self.help, self.controller)
end

function Panel:HandleControl(control, down)
	local pc = self.owner.components.playercontroller
	if control == CONTROL_MAP then
		local consumed = not down and self.mapcombo
		self.mapcombo = false
		self.mapfocus = down and self.open:IsVisible() and not self.owner:HasTag("playerghost") and pc:IsEnabled() and not pc:ShouldPlayerHUDControlBeIgnored(control, down)
		self:UpdateTabs()
		return consumed
	end
	if not self.open:IsVisible() or self.owner:HasTag("playerghost") or not pc:IsEnabled() or pc:ShouldPlayerHUDControlBeIgnored(control, down) then
		return false
	end
	if not self.mapfocus and not self.panel:IsVisible() then
		return false
	end
	local examine = self.mapfocus and control == TheInput:ResolveVirtualControls(self.open.control)
	local drop = control == TheInput:ResolveVirtualControls(self.power.control)
	if examine or (self.mapfocus and drop and self.power:IsVisible()) then
		if down then
			self.mapcombo = true
			if examine then
				self:Open()
			else
				send("toggle")
			end
		end
	elseif self.panel:IsVisible() then
		local left = control == TheInput:ResolveVirtualControls(VIRTUAL_CONTROL_INV_LEFT)
		if left or control == TheInput:ResolveVirtualControls(VIRTUAL_CONTROL_INV_RIGHT) then
			if down then
				self.slot = (self.slot - 1 + (left and -1 or 1)) % 5 + 1
				self:UpdateSelection()
			end
		elseif control == CONTROL_CONTROLLER_ALTACTION then
			if down then
				send("close")
			end
		elseif control == CONTROL_CONTROLLER_ACTION or control == CONTROL_CONTROLLER_ATTACK or drop then
			if down then
				local base = self.slots[self.slot].base
				local id = drop and 1 or control == CONTROL_CONTROLLER_ATTACK and base or base + 1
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
