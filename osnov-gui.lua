--[[
	┌──────────────────────────────────────────────────────────────┐
	│   T1DEX GUI  —  Modern Neon Library for Roblox Luau         │
	│   Тёмно-фиолетовое стекло, неон, плавные анимации           │
	│   Используй: local GUI = loadstring(game:HttpGet("..."))( ) │
	│   (или просто вставь этот файл над своим скриптом)          │
	└──────────────────────────────────────────────────────────────┘
]]

--==================== СЕРВИСЫ ====================
local Players   = game:GetService("Players")
local TweenSvc  = game:GetService("TweenService")
local RunSvc    = game:GetService("RunService")
local UISvc     = game:GetService("UserInputService")
local TS        = game:GetService("TweenService")

--==================== ВСПОМОГАТЕЛЬНОЕ ====================
local Tween   = TS.Create

local function new(instance, props)
	local obj = Instance.new(instance)
	for k, v in pairs(props) do
		obj[k] = v
	end
	return obj
end

-- Единый акцент (неоновый фиолет) — цвет для градиентов/глоу
local ACCENT  = Color3.fromRGB(168, 85, 247)  -- фиолет
local ACCENT2 = Color3.fromRGB(217, 70, 239)  -- пурпур
local ACCENT3 = Color3.fromRGB(99, 102, 241)  -- индиго
local BG_MAIN = Color3.fromRGB(18, 14, 26)    -- почти чёрный с фиолет. подтоном
local BG_PANEL= Color3.fromRGB(28, 22, 40)
local TXT     = Color3.fromRGB(235, 230, 245)
local TXT_DIM = Color3.fromRGB(150, 140, 170)

-- Список живых твинов (чтобы не терялись и можно было перезапускать)
local tweenRegistry = {}

local function killTweens(guiObj)
	if tweenRegistry[guiObj] then
		for _, t in pairs(tweenRegistry[guiObj]) do
			pcall(function() t:Cancel() end)
		end
		tweenRegistry[guiObj] = nil
	end
end

local function track(guiObj, t)
	tweenRegistry[guiObj] = tweenRegistry[guiObj] or {}
	table.insert(tweenRegistry[guiObj], t)
end

-- Плавное скругление+градиент на фон — универсальная "стеклянная" панель
local function makeGlass(parent, size, position, corner)
	local frame = new("Frame", {
		Parent = parent,
		Size = size,
		Position = position,
		BackgroundColor3 = BG_PANEL,
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	local cornerF = new("UICorner", { Parent = frame, CornerRadius = UDim.new(0, corner) })
	-- неоновая полупрозрачная кромка
	local stroke = new("UIStroke", {
		Parent = frame,
		Color = ACCENT,
		Thickness = 1,
		Transparency = 0.65,
	})
	-- мягкое сияние сверху (градиент)
	local glow = new("UIGradient", {
		Parent = frame,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ACCENT),
			ColorSequenceKeypoint.new(1, BG_PANEL),
		}),
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	return frame
end

--==================== ГОЛОВНОЙ КЛАСС =====================
local Flask = {}
Flask.__index = Flask
Flask.tabs = {}
Flask.CurrentTab = nil
Flask.Opened = true

function Flask.new(opts)
	opts = opts or {}
	local self = setmetatable({}, Flask)

	local screen = new("ScreenGui", {
		Parent = Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerGui") or game:GetService("CoreGui"),
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
	})
	self.ScreenGui = screen

	-- ================= ОСНОВНОЕ ОКНО =================
	local main = new("Frame", {
		Parent = screen,
		Size = UDim2.fromOffset(640, 460),
		Position = UDim2.new(0.5, -320, 0.5, -230),
		BackgroundColor3 = BG_MAIN,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
	})
	self.Main = main

	-- фон-градиент всего окна
	new("UIGradient", {
		Parent = main,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, BG_MAIN),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 18, 34)),
		}),
		Rotation = 110,
	})
	new("UICorner", { Parent = main, CornerRadius = UDim.new(0, 18) })
	-- неоновая рамка с дыханием
	local stroke = new("UIStroke", {
		Parent = main,
		Color = ACCENT,
		Thickness = 1.4,
		Transparency = 0.35,
	})
	self.Stroke = stroke

	-- лёгкое "свечение" при переливании — анимируем прозрачность stroke
	track(main, TS.Create(stroke, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Transparency = 0.15,
	}):Play())


	-- drag
	do
		local dragging, startInput, startPos = false
		main.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = true
				startInput = input.Position
				startPos = main.Position
			end
		end)
		main.InputChanged:Connect(function(input)
			if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
				local delta = input.Position - startInput
				main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end)
		main.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = false
			end
		end)
	end

	-- ================= ШАПКА =================
	local header = new("Frame", {
		Parent = main,
		Size = UDim2.new(1, -28, 0, 46),
		Position = UDim2.fromOffset(14, 8),
		BackgroundTransparency = 1,
	})
	self.Header = header

	local title = new("TextLabel", {
		Parent = header,
		Size = UDim2.new(0.7, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = opts.Title or "  T1DEX",
		TextColor3 = TXT,
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTransparency = 0,
	})
	-- градиент на заголовок (переливается)
	local titleGrad = new("UIGradient", {
		Parent = title,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ACCENT),
			ColorSequenceKeypoint.new(0.5, ACCENT2),
			ColorSequenceKeypoint.new(1, ACCENT3),
		}),
	})
	self.TitleGrad = titleGrad
	-- анимация скольжения градиента
	track(titleGrad, TS.Create(titleGrad, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, true), {
		Offset = Vector2.new(120, 0),
	}):Play())

	self.Title = title

	-- кнопка сворачивания
	local collapseBtn = new("TextButton", {
		Parent = header,
		Size = UDim2.fromOffset(30, 30),
		Position = UDim2.new(1, -30, 0.5, -15),
		BackgroundColor3 = Color3.fromRGB(255,255,255),
		BackgroundTransparency = 0.92,
		Text = "–",
		TextColor3 = TXT_DIM,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		BorderSizePixel = 0,
	})
	new("UICorner", { Parent = collapseBtn, CornerRadius = UDim.new(0, 8) })
	self.CollapseBtn = collapseBtn
	self.Collapsed = false

	collapseBtn.MouseButton1Click:Connect(function()
		self:Toggle()
	end)
	collapseBtn.MouseEnter:Connect(function()
		TS:Create(collapseBtn, TweenInfo.new(0.18), { BackgroundColor3 = ACCENT }):Play()
	end)
	collapseBtn.MouseLeave:Connect(function()
		TS:Create(collapseBtn, TweenInfo.new(0.18), { BackgroundColor3 = Color3.fromRGB(255,255,255) }):Play()
	end)

	-- ================= ПАНЕЛЬ ВКЛАДОК (слева) =================
	self.TabList = makeGlass(main, UDim2.fromOffset(150, 1), UDim2.fromOffset(14, 62), 12)
	self.TabList.Size = UDim2.new(0, 150, 1, -78)
	self.TabList.Position = UDim2.fromOffset(14, 62)

	-- ================= КОНТЕНТ (справа) =================
	self.Content = makeGlass(main, UDim2.new(1, -184, 1, -78), UDim2.fromOffset(172, 62), 12)

	return self
end

--==================== ДОБАВЛЕНИЕ ВКЛАДКИ =====================
function Flask:AddTab(name, icon)
	icon = icon or ""
	local tab = {
		Name = name,
		Icon = icon,
		Elements = {},
		Buttons = {},
	}
	table.insert(self.tabs, tab)

	-- физическая кнопка в списке слева
	local btn = new("TextButton", {
		Parent = self.TabList,
		Size = UDim2.new(1, -20, 0, 42),
		Position = UDim2.new(0, 10, 0, 10 + (#self.tabs - 1) * 50),
		BackgroundColor3 = Color3.fromRGB(255,255,255),
		BackgroundTransparency = 0.9,
		Text = "   " .. icon .. "  " .. name,
		TextColor3 = TXT_DIM,
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		BorderSizePixel = 0,
	})
	new("UICorner", { Parent = btn, CornerRadius = UDim.new(0, 10) })
	tab.Button = btn

	-- индикатор-подсветка слева от кнопки (неоновая полоска)
	local indicator = new("Frame", {
		Parent = btn,
		Size = UDim2.fromOffset(3, 20),
		Position = UDim2.fromOffset(8, 11),
		BackgroundColor3 = ACCENT,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0),
	})
	new("UICorner", { Parent = indicator, CornerRadius = UDim.new(0, 3) })
	tab.Indicator = indicator

	-- контент-панель под вкладку (массив элементов, строим внутри Content)
	local contentFrame = new("ScrollingFrame", {
		Parent = self.Content,
		Size = UDim2.new(1, -24, 1, -24),
		Position = UDim2.fromOffset(12, 12),
		BackgroundTransparency = 1,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = ACCENT,
		BorderSizePixel = 0,
		Visible = #self.tabs == 1,   -- первая вкладка видна сразу
		CanvasSize = UDim2.fromScale(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	tab.Content = contentFrame

	-- скрываем сразу (прозрачность 0) для дальнейших анимаций
	if #self.tabs > 1 then
		contentFrame.Visible = false
		contentFrame.BackgroundTransparency = 1
	end

	-- наведение
	btn.MouseEnter:Connect(function()
		TS:Create(btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.72 }):Play()
	end)
	btn.MouseLeave:Connect(function()
		local active = self.CurrentTab == tab
		TS:Create(btn, TweenInfo.new(0.18), {
			BackgroundTransparency = active and 0.65 or 0.9,
		}):Play()
	end)
	btn.MouseButton1Click:Connect(function()
		self:SelectTab(tab)
	end)

	-- контейнер элементов для расстановки по вертикали
	local layout = new("UIListLayout", {
		Parent = contentFrame,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	})
	tab.Layout = layout
	tab._y = 0

	-- если первая вкладка, делаем её активной
	if #self.tabs == 1 then
		self:SelectTab(tab, true)
	end

	return tab
end

--==================== ВЫБОР ВКЛАДКИ =====================
function Flask:SelectTab(tab, silent)
	-- подсветка старых
	if self.CurrentTab and self.CurrentTab ~= tab then
		TS:Create(self.CurrentTab.Button, TweenInfo.new(0.25), { BackgroundTransparency = 0.9, TextColor3 = TXT_DIM }):Play()
		TS:Create(self.CurrentTab.Indicator, TweenInfo.new(0.2), { Size = UDim2.fromOffset(3, 4) }):Play()
		-- спрятать старый контент с анимацией
		if self.CurrentTab.Content then
			killTweens(self.CurrentTab.Content)
			TS:Create(self.CurrentTab.Content, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
				GroupTransparency = 1,
			}):Play()
			task.delay(0.24, function()
				self.CurrentTab.Content.Visible = false
			end)
		end
	end
	self.CurrentTab = tab

	-- показать новый
	local c = tab.Content
	c.Visible = true
	killTweens(c)
	TS:Create(c, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0,
		GroupTransparency = 0,
	}):Play()
	-- плавное появление снизу
	TS:Create(c, TweenInfo.new(0.3), {
		Position = UDim2.fromOffset(12, 12),
	}):Play()

	TS:Create(tab.Button, TweenInfo.new(0.25), { BackgroundTransparency = 0.62, TextColor3 = TXT }):Play()
	TS:Create(tab.Indicator, TweenInfo.new(0.25), { Size = UDim2.fromOffset(3, 22) }):Play()

	if not silent then
		self:_bump()
	end
end

--==================== СВЕРНУТЬ / РАЗВЕРНУТЬ =====================
function Flask:Toggle()
	self.Collapsed = not self.Collapsed
	local target = self.Collapsed and UDim2.fromOffset(640, 62) or UDim2.fromOffset(640, 460)
	TS:Create(self.Main, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
	-- скрыть/показать внутренности
	local vis = not self.Collapsed
	for _, tab in pairs(self.tabs) do
		if tab.Content then
			tab.Content.Visible = vis and tab == self.CurrentTab
		end
	end
	self.TabList.Visible = vis
	self.Content.Visible = vis
	self.CollapseBtn.Text = self.Collapsed and "+" or "–"
end

-- небольшая "пульсация" сейм окна при переключении
function Flask:_bump()
	TS:Create(self.Main, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(648, 466),
	}):Play()
	task.delay(0.12, function()
		if not self.Collapsed then
			TS:Create(self.Main, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(640, 460),
			}):Play()
		end
	end)
end

--==================== НАЗВАНИЕ СЕКЦИИ =====================
function Flask:AddLabel(tab, text)
	local label = new("TextLabel", {
		Parent = tab.Content,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = text:upper(),
		TextColor3 = ACCENT2,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = #tab.Elements + 1,
	})
	table.insert(tab.Elements, label)
	return label
end

--==================== ПЕРЕКЛЮЧАТЕЛЬ (Toggle) с анимацией =====================
function Flask:AddToggle(tab, text, default, callback)
	callback = callback or function() end
	local frame = new("Frame", {
		Parent = tab.Content,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 0.85,
		BackgroundColor3 = BG_MAIN,
		BorderSizePixel = 0,
		LayoutOrder = #tab.Elements + 1,
	})
	new("UICorner", { Parent = frame, CornerRadius = UDim.new(0, 10) })

	local lbl = new("TextLabel", {
		Parent = frame,
		Size = UDim2.new(1, -70, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = TXT,
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	-- сама кнопка-переключатель
	local knob = new("Frame", {
		Parent = frame,
		Size = UDim2.fromOffset(46, 24),
		Position = UDim2.new(1, -58, 0.5, -12),
		BackgroundColor3 = Color3.fromRGB(70, 60, 85),
		BorderSizePixel = 0,
	})
	new("UICorner", { Parent = knob, CornerRadius = UDim.new(1, 0) })
	local dot = new("Frame", {
		Parent = knob,
		Size = UDim2.fromOffset(18, 18),
		Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = Color3.fromRGB(150,140,170),
		BorderSizePixel = 0,
	})
	new("UICorner", { Parent = dot, CornerRadius = UDim.new(1, 0) })

	local state = default or false
	dot.BackgroundColor3 = state and ACCENT2 or Color3.fromRGB(150,140,170)
	knob.BackgroundColor3 = state and ACCENT or Color3.fromRGB(70, 60, 85)
	dot.Position = state and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)

	local btn = new("TextButton", {
		Parent = frame,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		BorderSizePixel = 0,
		ZIndex = 2,
	})

	btn.MouseButton1Click:Connect(function()
		state = not state
		-- анимации переключения
		TS:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = state and ACCENT or Color3.fromRGB(70, 60, 85),
		}):Play()
		if state then
			TS:Create(dot, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(25, 3),
				BackgroundColor3 = ACCENT2,
			}):Play()
			-- пульс
			TS:Create(frame, TweenInfo.new(0.2), { BackgroundColor3 = ACCENT }):Play()
			TS:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = BG_MAIN }):Play()
		else
			TS:Create(dot, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(3, 3),
				BackgroundColor3 = Color3.fromRGB(150,140,170),
			}):Play()
			TS:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = BG_MAIN }):Play()
		end
		pcall(callback, state)
	end)

	table.insert(tab.Elements, frame)
	return frame, knob, dot
end

--==================== КНОПКА с анимацией =====================
function Flask:AddButton(tab, text, callback, opts)
	opts = opts or {}
	callback = callback or function() end
	local frame = new("TextButton", {
		Parent = tab.Content,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 0.88,
		BackgroundColor3 = BG_MAIN,
		BorderSizePixel = 0,
		LayoutOrder = #tab.Elements + 1,
		Text = "  " .. text,
		TextColor3 = TXT,
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
	})
	new("UICorner", { Parent = frame, CornerRadius = UDim.new(0, 10) })
	-- неоновая полоска слева
	local line = new("Frame", {
		Parent = frame,
		Size = UDim2.fromOffset(3, 24),
		Position = UDim2.fromOffset(10, 10),
		BackgroundColor3 = ACCENT,
		BorderSizePixel = 0,
	})
	-- градиент кнопки
	new("UIGradient", {
		Parent = frame,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ACCENT:lerp(BG_MAIN, 0.6)),
			ColorSequenceKeypoint.new(1, ACCENT3:lerp(BG_MAIN, 0.6)),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 0.85),
		}),
		Rotation = 90,
	})

	frame.MouseEnter:Connect(function()
		TS:Create(frame, TweenInfo.new(0.2), { BackgroundTransparency = 0.7 }):Play()
		TS:Create(line, TweenInfo.new(0.2), { Size = UDim2.fromOffset(5, 24) }):Play()
	end)
	frame.MouseLeave:Connect(function()
		TS:Create(frame, TweenInfo.new(0.2), { BackgroundTransparency = 0.88 }):Play()
		TS:Create(line, TweenInfo.new(0.2), { Size = UDim2.fromOffset(3, 24) }):Play()
	end)
	frame.MouseButton1Down:Connect(function()
		TS:Create(frame, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.new(1, 0, 0, 40) }):Play()
	end)
	frame.MouseButton1Up:Connect(function()
		TS:Create(frame, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 0, 44) }):Play()
	end)
	frame.MouseButton1Click:Connect(function()
		pcall(callback)
	end)

	table.insert(tab.Elements, frame)
	return frame
end

--==================== СЛАЙДЕР =====================
function Flask:AddSlider(tab, text, min, max, default, callback, decimal)
	callback = callback or function() end
	local frame = new("Frame", {
		Parent = tab.Content,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 0.85,
		BackgroundColor3 = BG_MAIN,
		BorderSizePixel = 0,
		LayoutOrder = #tab.Elements + 1,
	})
	new("UICorner", { Parent = frame, CornerRadius = UDim.new(0, 10) })

	local lbl = new("TextLabel", {
		Parent = frame,
		Size = UDim2.new(1, -20, 0, 18),
		Position = UDim2.fromOffset(12, 6),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = TXT,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local val = new("TextLabel", {
		Parent = frame,
		Size = UDim2.new(0, 60, 0, 18),
		Position = UDim2.new(1, -72, 0, 6),
		BackgroundTransparency = 1,
		Text = tostring(default),
		TextColor3 = ACCENT2,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local barBG = new("Frame", {
		Parent = frame,
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.fromOffset(12, 30),
		BackgroundColor3 = Color3.fromRGB(55, 45, 70),
		BorderSizePixel = 0,
	})
	new("UICorner", { Parent = barBG, CornerRadius = UDim.new(1, 0) })
	local fill = new("Frame", {
		Parent = barBG,
		Size = UDim2.fromScale((default - min) / (max - min), 1),
		BackgroundColor3 = ACCENT,
		BorderSizePixel = 0,
	})
	new("UICorner", { Parent = fill, CornerRadius = UDim.new(1, 0) })
	local handle = new("Frame", {
		Parent = barBG,
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromScale((default - min) / (max - min), 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255,255,255),
		BorderSizePixel = 0,
	})
	new("UICorner", { Parent = handle, CornerRadius = UDim.new(1, 0) })

	local function set(v)
		v = math.clamp(v, min, max)
		local frac = (v - min) / (max - min)
		TS:Create(fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(frac, 1) }):Play()
		TS:Create(handle, TweenInfo.new(0.12), { Position = UDim2.fromScale(frac, 0.5) }):Play()
		local shown = decimal and string.format("%.2f", v) or tostring(math.floor(v + 0.5))
		val.Text = shown
		pcall(callback, v)
	end

	local dragging = false
	local btn = new("TextButton", {
		Parent = barBG,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		BorderSizePixel = 0,
	})
	btn.MouseButton1Down:Connect(function()
		dragging = true
	end)
	UISvc.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end)
	btn.MouseMoved:Connect(function()
		if dragging then
			local rel = UISvc:GetMouseLocation() - barBG.AbsolutePosition
			local frac = rel.X / barBG.AbsoluteSize.X
			set(min + frac * (max - min))
		end
	end)

	table.insert(tab.Elements, frame)
	return frame
end

--==================== КНОПКА ЗАКРЫТИЯ ГОЛОВНОГО UI =====================
function Flask:Close()
	killTweens(self.Main)
	TS:Create(self.Main, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		BackgroundTransparency = 1,
	}):Play()
	for _, f in pairs(self.Main:GetDescendants()) do
		if f:IsA("GuiObject") then
			TS:Create(f, TweenInfo.new(0.25), { GroupTransparency = 1 }):Play()
		end
	end
	task.delay(0.32, function()
		self.ScreenGui:Destroy()
	end)
end

return Flask
