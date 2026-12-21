--[[


██╗     ██╗   ██╗███╗   ██╗ █████╗     ██╗███╗   ██╗████████╗███████╗██████╗ ███████╗ █████╗  ██████╗███████╗    ██╗    ██╗ █████╗ ██████╗ ████████╗███████╗██████╗
██║     ██║   ██║████╗  ██║██╔══██╗    ██║████╗  ██║╚══██╔══╝██╔════╝██╔══██╗██╔════╝██╔══██╗██╔════╝██╔════╝    ██║    ██║██╔══██╗██╔══██╗╚══██╔══╝██╔════╝██╔══██╗
██║     ██║   ██║██╔██╗ ██║███████║    ██║██╔██╗ ██║   ██║   █████╗  ██████╔╝█████╗  ███████║██║     █████╗      ██║ █╗ ██║███████║██████╔╝   ██║   █████╗  ██████╔╝
██║     ██║   ██║██║╚██╗██║██╔══██║    ██║██║╚██╗██║   ██║   ██╔══╝  ██╔══██╗██╔══╝  ██╔══██║██║     ██╔══╝      ██║███╗██║██╔══██║██╔═══╝    ██║   ██╔══╝  ██╔══██╗
███████╗╚██████╔╝██║ ╚████║██║  ██║    ██║██║ ╚████║   ██║   ███████╗██║  ██║██║     ██║  ██║╚██████╗███████╗    ╚███╔███╔╝██║  ██║██║        ██║   ███████╗██║  ██║
╚══════╝ ╚═════╝ ╚═╝  ╚═══╝╚═╝  ╚═╝    ╚═╝╚═╝  ╚═══╝   ╚═╝   ╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝  ╚═╝ ╚═════╝╚══════╝     ╚══╝╚══╝ ╚═╝  ╚═╝╚═╝        ╚═╝   ╚══════╝╚═╝  ╚═╝



Luna Interface Suite — Watermark Overlay (companion for UI-Luna:Rework)
Same aesthetics as the main UI: Nightlight (Neo) gradient, dark glassy panels
(30, 33, 40), soft strokes (87, 84, 104 / 136, 131, 163), Exponential tweens.

Usage:
	local Watermark = loadstring(game:HttpGet("YOUR_RAW_URL_HERE"))()
	local WM = Watermark.new({
		Title     = "Luna",
		Subtitle  = "Interface Suite",
		Status    = "Powered by Nebula Softworks",
		FPS       = true,
		Ping      = true,
		Corner    = "TopLeft", -- TopLeft / TopRight / BottomLeft / BottomRight
		Draggable = true,
		Bind      = Enum.KeyCode.RightShift, -- toggles visibility
	})
	WM:SetStatus("my.game")
	WM:Toggle()
	WM:Destroy()
]]

local Watermark = {}
Watermark.__index = Watermark

-- Services
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local Stats            = game:GetService("Stats")
local CoreGui          = game:GetService("CoreGui")

local Camera = workspace.CurrentCamera

-- Theme (identical to Luna's ThemeGradient / "Nightlight (Neo)" preset)
local ThemeColors = {
	Color3.fromRGB(117, 164, 206), -- blue
	Color3.fromRGB(123, 201, 201), -- teal
	Color3.fromRGB(224, 138, 175), -- pink
}

-- Panel colors taken straight from Luna's element styling
local PanelColor    = Color3.fromRGB(30, 33, 40)
local StrokeRest    = Color3.fromRGB(87, 84, 104)
local StrokeHover   = Color3.fromRGB(136, 131, 163)
local TextPrimary   = Color3.fromRGB(221, 221, 221)
local TextSecondary = Color3.fromRGB(201, 211, 233)

local tweeninfo = TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

local function tween(object, goal, callback, tweenin)
	local tw = TweenService:Create(object, tweenin or tweeninfo, goal)
	tw.Completed:Connect(callback or function() end)
	tw:Play()
	return tw
end

local function Kwargify(defaults, passed)
	for i, v in pairs(defaults) do
		if passed[i] == nil then
			passed[i] = v
		end
	end
	return passed
end

local function Instance_(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

-- Animated gradient: slowly rotates the 3 theme colors through the sequence,
-- mirroring Luna's animated theme gradient feel.
local gradientSeqs = {}
local gradientThread = nil

local function startGradientAnimation()
	if gradientThread and coroutine.status(gradientThread) ~= "dead" then return end
	gradientThread = task.spawn(function()
		local t = 0
		while #gradientSeqs > 0 do
			t += task.wait(0.05)
			local phase = (t * 0.12) % 1
			local idx = math.floor(phase * 3)
			local alpha = (phase * 3) % 1
			for _, entry in pairs(gradientSeqs) do
				local colors = entry.Colors
				local c0 = colors[(idx % 3) + 1]
				local c1 = colors[((idx + 1) % 3) + 1]
				local c2 = colors[((idx + 2) % 3) + 1]
				pcall(function()
					entry.Sequence.Colors[1].Value = c0:Lerp(c1, alpha)
					entry.Sequence.Colors[2].Value = c1:Lerp(c2, alpha)
				end)
			end
		end
	end)
end

local function makeGradientSequence(colors)
	local seq = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, colors[1]),
		ColorSequenceKeypoint.new(0.50, colors[2]),
		ColorSequenceKeypoint.new(1.00, colors[3]),
	})
	table.insert(gradientSeqs, {Sequence = seq, Colors = colors})
	startGradientAnimation()
	return seq
end

local function protectGui(gui)
	-- Prefer hidden-but-safe parents, like exploit-side UI protectors
	local ok, parent = pcall(function()
		if typeof(gethui) == "function" then return gethui() end
		if syn and typeof(syn.protect_gui) == "function" then
			syn.protect_gui(gui)
			return game:GetService("CoreGui")
		end
		return game:GetService("CoreGui")
	end)
	if ok and parent then
		gui.Parent = parent
	else
		gui.Parent = Player:WaitForChild("PlayerGui")
	end
end

function Watermark.new(settings)
	settings = Kwargify({
		Title     = "Luna",
		Subtitle  = "Interface Suite",
		Status    = "Nebula Softworks",
		LogoID    = "6031097225", -- same default logo asset as Luna's CreateWindow

		FPS       = true,
		Ping      = true,
		PlaceId   = false,
		DateTime  = false,

		Corner    = "TopLeft", -- TopLeft / TopRight / BottomLeft / BottomRight
		Margin    = 18,
		Draggable = true,
		Bind      = Enum.KeyCode.RightShift,
		Visible   = true,

		Gradient  = nil, -- optional custom {c1, c2, c3}; nil = Nightlight (Neo)
	}, settings or {})

	local self = setmetatable({}, Watermark)
	self.Settings  = settings
	self.Visible   = settings.Visible
	self.Destroyed = false

	local colors = settings.Gradient or ThemeColors

	-- Root ScreenGui
	local gui = Instance_("ScreenGui", {
		Name = "LunaWatermark",
		ResetOnSpawn = false,
		DisplayOrder = 999,
		IgnoreGuiInset = true,
	})
	protectGui(gui)
	self.Gui = gui

	-- Main pill card
	local main = Instance_("Frame", {
		Name = "Main",
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = PanelColor,
		BackgroundTransparency = 0.2, -- same as Luna's window BackgroundTransparency
		BorderSizePixel = 0,
		ZIndex = 2,
	}, {
		Instance_("UICorner", {CornerRadius = UDim.new(0, 12)}),
		Instance_("UIStroke", {
			Name = "UIStroke",
			Color = StrokeRest,
			Transparency = 0.55,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Instance_("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
		Instance_("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 14),
		}),
	})
	main.Parent = gui
	self.Main = main

	-- Gradient accent bar (like Luna's section line accents)
	Instance_("Frame", {
		Name = "Accent",
		Size = UDim2.new(0, 3, 1, -16),
		BackgroundColor3 = colors[1],
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 3,
		LayoutOrder = 0,
	}, {
		Instance_("UICorner", {CornerRadius = UDim.new(1, 0)}),
		Instance_("UIGradient", {
			Rotation = 90,
			Color = makeGradientSequence(colors),
		}),
	}).Parent = main

	-- Logo
	if settings.LogoID and settings.LogoID ~= "" then
		Instance_("ImageLabel", {
			Name = "Logo",
			Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1,
			Image = "rbxassetid://" .. settings.LogoID,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 3,
			LayoutOrder = 1,
		}).Parent = main
	end

	-- Brand block (gradient title + subtitle, like Luna's Title/subtitle pair)
	local brandHolder = Instance_("Frame", {
		Name = "Brand",
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = 3,
		LayoutOrder = 2,
	}, {
		Instance_("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 5),
		}),
	})
	brandHolder.Parent = main

	local title = Instance_("TextLabel", {
		Name = "Title",
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = settings.Title,
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextColor3 = colors[2],
		ZIndex = 3,
		LayoutOrder = 0,
	}, {
		Instance_("UIGradient", {Color = makeGradientSequence(colors)}),
	})
	title.Parent = brandHolder
	self.TitleLabel = title

	if settings.Subtitle and settings.Subtitle ~= "" then
		local subtitle = Instance_("TextLabel", {
			Name = "Subtitle",
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			Text = settings.Subtitle,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = TextPrimary,
			TextTransparency = 0.35,
			ZIndex = 3,
			LayoutOrder = 1,
		})
		subtitle.Parent = brandHolder
		self.SubtitleLabel = subtitle
	end

	-- Separator dot
	Instance_("TextLabel", {
		Name = "Dot",
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = "•",
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = StrokeHover,
		TextTransparency = 0.25,
		ZIndex = 3,
		LayoutOrder = 3,
	}).Parent = main

	-- Info / stats label
	local info = Instance_("TextLabel", {
		Name = "Info",
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = settings.Status,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = TextSecondary,
		TextTransparency = 0.25,
		ZIndex = 3,
		LayoutOrder = 4,
	})
	info.Parent = main
	self.InfoLabel = info

	-- Corner placement
	local function alignCorner()
		local m = settings.Margin
		if settings.Corner == "TopRight" then
			main.AnchorPoint = Vector2.new(1, 0)
			main.Position = UDim2.new(1, -m, 0, m)
		elseif settings.Corner == "BottomLeft" then
			main.AnchorPoint = Vector2.new(0, 1)
			main.Position = UDim2.new(0, m, 1, -m)
		elseif settings.Corner == "BottomRight" then
			main.AnchorPoint = Vector2.new(1, 1)
			main.Position = UDim2.new(1, -m, 1, -m)
		else
			main.AnchorPoint = Vector2.new(0, 0)
			main.Position = UDim2.fromOffset(m, m)
		end
	end
	alignCorner()
	local viewportConn = Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if not self.Destroyed then alignCorner() end
	end
	self._viewportConn = viewportConn

	-- Stats refresh (FPS / Ping / PlaceId / DateTime)
	self._stats    = {FPS = settings.FPS, Ping = settings.Ping, PlaceId = settings.PlaceId, DateTime = settings.DateTime}
	self._status   = settings.Status
	self._fps      = 0

	function self:_refreshInfo()
		if self.Destroyed or not self.InfoLabel or not self.InfoLabel.Parent then return end
		local parts = {}
		if self._status and self._status ~= "" then
			table.insert(parts, self._status)
		end
		if self._stats.FPS then
			table.insert(parts, string.format("%d FPS", self._fps))
		end
		if self._stats.Ping then
			local ok, ping = pcall(function()
				return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
			end)
			if ok then table.insert(parts, ping .. " ms") end
		end
		if self._stats.PlaceId then
			table.insert(parts, "Place: " .. tostring(game.PlaceId))
		end
		if self._stats.DateTime then
			table.insert(parts, os.date("%H:%M:%S"))
		end
		self.InfoLabel.Text = table.concat(parts, "  |  ")
	end
	self:_refreshInfo()

	-- FPS counter + periodic stat updates
	local frames, lastTick = 0, os.clock()
	self._renderConn = RunService.RenderStepped:Connect(function()
		if self.Destroyed then return end
		frames += 1
		local now = os.clock()
		if now - lastTick >= 0.5 then
			self._fps = math.floor(frames / (now - lastTick) + 0.5)
			frames, lastTick = 0, now
			self:_refreshInfo()
		end
	end)

	-- Dragging (same hover-stroke feedback as Luna's Draggable)
	if settings.Draggable then
		local dragging, dragInput, startPos
		main.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragInput = inp
				local abs = main.AbsolutePosition
				startPos = Vector2.new(abs.X, abs.Y)
				tween(main.UIStroke, {Color = StrokeHover, Transparency = 0.25})
			end
		end)
		main.InputEnded:Connect(function(inp)
			if inp == dragInput then
				dragging = false
				tween(main.UIStroke, {Color = StrokeRest, Transparency = 0.55})
			end
		end)
		UserInputService.InputChanged:Connect(function(inp)
			if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
				local delta = inp.Position
				local x = math.clamp(startPos.X + delta.X - Camera.ViewportSize.X * main.AnchorPoint.X, 4, Camera.ViewportSize.X - main.AbsoluteSize.X - 4)
				local y = math.clamp(startPos.Y + delta.Y - Camera.ViewportSize.Y * main.AnchorPoint.Y, 4, Camera.ViewportSize.Y - main.AbsoluteSize.Y - 4)
				main.AnchorPoint = Vector2.new(0, 0)
				main.Position = UDim2.fromOffset(x, y)
			end
		end)
	end

	-- Keybind toggle (mirrors Luna's hide/unhide UI bind behaviour)
	if settings.Bind then
		self._bindConn = UserInputService.InputBegan:Connect(function(inp, gpe)
			if gpe then return end
			if inp.KeyCode == settings.Bind then
				self:Toggle()
			end
		end)
	end

	-- Entrance animation (Exponential, like everything else in Luna)
	main.BackgroundTransparency = 1
	main.UIStroke.Transparency = 1
	main.Visible = settings.Visible
	task.delay(0.05, function()
		if self.Destroyed then return end
		tween(main, {BackgroundTransparency = 0.2})
		tween(main.UIStroke, {Transparency = 0.55})
	end)

	return self
end

function Watermark:SetTitle(text)
	if self.TitleLabel then self.TitleLabel.Text = tostring(text) end
end

function Watermark:SetSubtitle(text)
	if self.SubtitleLabel then self.SubtitleLabel.Text = tostring(text) end
end

function Watermark:SetStatus(text)
	self._status = tostring(text)
	self:_refreshInfo()
end

function Watermark:SetVisible(state)
	self.Visible = state
	if self.Main then
		self.Main.Visible = state
	end
end

function Watermark:Toggle()
	self:SetVisible(not self.Visible)
end

function Watermark:Destroy()
	self.Destroyed = true
	if self._bindConn then self._bindConn:Disconnect() end
	if self._renderConn then self._renderConn:Disconnect() end
	if self._viewportConn then self._viewportConn:Disconnect() end
	if self.Gui then self.Gui:Destroy() end
end

return Watermark
