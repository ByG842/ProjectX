--[[
	SubTabs สำหรับ Cascade Aurora (กล่องแยก ตรึงอยู่ใต้ Titlebar)

	local cascade = loadstring(game:HttpGet(CASCADE_URL))()
	loadstring(game:HttpGet(SUBTAB_URL))()(cascade) -- ต้องเรียกก่อน cascade.New()

	local subs = tab:SubTabs({ Changed = function(self, index, title) end })
	local main = subs:Add({ Title = "Main", Icon = cascade.Symbols.house })
	main:PageSection({ Title = "..." }):Form()
	subs:Select(2) -- หรือ subs:Select(main)
]]

local TweenService = game:GetService("TweenService")

local function tween(instance, time, style, props)
	TweenService:Create(instance, TweenInfo.new(time, style, Enum.EasingDirection.Out), props):Play()
end

-- ปรับขนาดและความมนได้ตรงนี้
local STYLE = {
	Height = 30, -- ความสูงกล่อง
	Radius = 7, -- ความมน
	Gap = 7, -- ระยะห่างระหว่างกล่อง
	Padding = 13, -- ระยะซ้ายขวาในกล่อง
	Icon = 14,
	TextSize = 13,
	Left = 17, -- ให้ตรงกับขอบ Form ด้านล่าง
	BarHeight = 44,
	RevealTime = 0.42, -- เวลาที่แต่ละชิ้นใช้จางเข้าที่ (วินาที)
	RevealStagger = 0.04, -- หน่วงระหว่างแถว บนลงล่าง (วินาที)
	RevealSlide = 28, -- ระยะเลื่อนแนวนอน (พิกเซล)
	Weight = Enum.FontWeight.SemiBold, -- ความหนาตัวอักษร (ใช้เท่ากันทุกกล่อง) Medium < SemiBold < Bold
}

-- ที่พักของจริงระหว่างเล่นอนิเมชั่น (นอกจอ แต่เลย์เอาต์ยังคำนวณตามปกติ)
local AWAY = UDim2.fromOffset(100000, 0)
local BLEED = 4 -- เผื่อขอบให้ UIStroke ไม่โดน CanvasGroup ตัด
local MAX_STEPS = 10 -- แถวหลังจากนี้เข้าพร้อมกัน หน้ายาวจะได้ไม่รอนาน

-- แยกหน้าเป็นชิ้น ๆ ตามลำดับบนลงล่าง
-- หัวข้อและแถว = เลื่อน + จาง, พื้นกล่อง Form (shell) = จางอย่างเดียว อยู่นิ่งเป็นกรอบให้แถว
local function collect(object, pieces)
	if not object:IsA("GuiObject") or not object.Visible then
		return
	end

	if object.Name == "PageSection" or object.Name == "Form" then
		if object.Name == "Form" then
			table.insert(pieces, { source = object, shell = true })
		end

		local children = {}
		for _, child in ipairs(object:GetChildren()) do
			if child:IsA("GuiObject") then
				table.insert(children, child)
			end
		end
		table.sort(children, function(x, y)
			return x.AbsolutePosition.Y < y.AbsolutePosition.Y
		end)

		for _, child in ipairs(children) do
			collect(child, pieces)
		end
	else
		table.insert(pieces, { source = object })
	end
end

-- UIListLayout ล็อกตำแหน่งของจริงไว้ จึงเล่นอนิเมชั่นบนสำเนา คืนฟังก์ชันสั่งจบทันที
-- side: 1 = เลื่อนเข้าจากขวา, -1 = จากซ้าย
local function reveal(content, holder, view, side)
	local overlay
	local done = false

	local function finish()
		if done then
			return
		end
		done = true
		if overlay then
			overlay:Destroy()
		end
		content.Position = UDim2.new()
	end

	local function build()
		overlay = Instance.new("Frame")
		overlay.Name = "SubTabReveal"
		overlay.BackgroundTransparency = 1
		overlay.BorderSizePixel = 0
		overlay.Size = UDim2.fromOffset(100, 100)
		overlay.Parent = holder

		-- อัตรา UIScale ของหน้าต่าง (ใช้แปลงพิกเซลจริงกลับเป็น offset)
		local scale = overlay.AbsoluteSize.X / 100
		overlay.Size = UDim2.new()
		if scale <= 0 then
			finish()
			return
		end

		local pieces = {}
		local sections = {}
		for _, child in ipairs(content:GetChildren()) do
			if child:IsA("GuiObject") then
				table.insert(sections, child)
			end
		end
		table.sort(sections, function(x, y)
			return x.AbsolutePosition.Y < y.AbsolutePosition.Y
		end)
		for _, child in ipairs(sections) do
			collect(child, pieces)
		end

		local bottom = view.AbsolutePosition.Y + view.AbsoluteSize.Y
		local step = 0
		local longest = 0

		for _, piece in ipairs(pieces) do
			local source = piece.source
			local top = source.AbsolutePosition.Y

			-- ชิ้นที่อยู่ต่ำกว่าจอไม่ต้องทำสำเนา
			if top < bottom then
				local copy = source:Clone()
				if piece.shell then
					for _, child in ipairs(copy:GetChildren()) do
						if child:IsA("GuiObject") then
							child:Destroy()
						end
					end
				end

				local width = source.AbsoluteSize.X / scale
				local height = source.AbsoluteSize.Y / scale
				local seen = math.min(height, (bottom - top) / scale) -- ตัดเท่าที่เห็น ภาพจะคม
				local offset = (source.AbsolutePosition - content.AbsolutePosition) / scale

				copy:SetAttribute("SearchIndex", nil) -- ไม่ให้ช่องค้นหาเจอสำเนา
				copy.AutomaticSize = Enum.AutomaticSize.None
				copy.AnchorPoint = Vector2.zero
				copy.Position = UDim2.fromOffset(BLEED, BLEED)
				copy.Size = UDim2.fromOffset(width, height)

				local target = UDim2.fromOffset(offset.X - BLEED, offset.Y - BLEED)
				local shift = piece.shell and 0 or side * STYLE.RevealSlide

				local group = Instance.new("CanvasGroup")
				group.BackgroundTransparency = 1
				group.BorderSizePixel = 0
				group.GroupTransparency = 1
				group.Size = UDim2.fromOffset(width + BLEED * 2, seen + BLEED * 2)
				group.Position = target + UDim2.fromOffset(shift, 0)
				group.ZIndex = piece.shell and 1 or 2
				copy.Parent = group
				group.Parent = overlay

				local delay = math.min(step, MAX_STEPS) * STYLE.RevealStagger
				local info = TweenInfo.new(
					STYLE.RevealTime,
					Enum.EasingStyle.Quint,
					Enum.EasingDirection.Out,
					0,
					false,
					delay
				)
				TweenService:Create(group, info, { Position = target, GroupTransparency = 0 }):Play()
				longest = math.max(longest, delay)

				-- กรอบกล่องเข้าพร้อมแถวแรกของมัน จึงไม่นับเป็นจังหวะ
				if not piece.shell then
					step += 1
				end
			end
		end

		task.delay(STYLE.RevealTime + longest, finish)
	end

	content.Position = AWAY
	task.spawn(function()
		task.wait() -- รอ 1 เฟรมให้เลย์เอาต์คำนวณตำแหน่ง
		if done then
			return
		end

		local ok, err = pcall(build)
		if not ok then
			warn("[SubTabs] reveal error: " .. tostring(err))
			finish() -- พลาดก็แสดงของจริงทันที
		end
	end)

	return finish
end

return function(cascade)
	local create = cascade.Creator.Create
	local binder = cascade.Binder

	local function make(className, props)
		return create(className)(props).__instance
	end

	cascade.RegisterComponent("SubTabs", function(self, properties)
		properties = properties or {}

		local theme = self.Theme
		local parent = self.__container or self.__instance or self
		local window = self.__window
		local items = {}
		local current = 0
		local stopReveal -- จบอนิเมชั่นสลับหน้าที่ค้างอยู่

		-- ถ้าสร้างในแท็บโดยตรง จะตรึงแถบไว้ใต้ Titlebar ไม่เลื่อนตามเนื้อหา
		local pinned = parent:IsA("ScrollingFrame")
			and parent.Name == "ContentList"
			and not parent:GetAttribute("SubTabPinned")

		--// แถบกล่องแยก (เลื่อนแนวนอนได้เมื่อจอแคบ)
		local bar = make("ScrollingFrame", {
			Name = "SubTabBar",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, STYLE.BarHeight),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 0,
		})
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, STYLE.Gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = bar,
		})
		make("UIPadding", {
			PaddingLeft = UDim.new(0, pinned and STYLE.Left or 2),
			PaddingRight = UDim.new(0, pinned and STYLE.Left or 2),
			Parent = bar,
		})

		-- กล่องรวมหน้าย่อย ทำให้ลำดับใน page ไม่สลับตอนเปลี่ยนแท็บ
		local holder

		if pinned then
			parent:SetAttribute("SubTabPinned", true)
			parent.Position = UDim2.fromOffset(0, STYLE.BarHeight)
			parent.Size = UDim2.new(1, 0, 1, -STYLE.BarHeight)
			parent.ClipsDescendants = true -- ไม่ให้เนื้อหาเลื่อนขึ้นไปทับแถบ

			local margins = parent:FindFirstChild("Margins")
			if margins then
				margins.PaddingTop = UDim.new(0, 8)
			end

			-- แสดง/ซ่อนแถบตามหน้าของแท็บ
			local function follow()
				bar.Parent = parent.Parent
			end
			parent:GetPropertyChangedSignal("Parent"):Connect(follow)
			parent.Destroying:Connect(function()
				bar:Destroy()
			end)
			follow()
		else
			bar.Parent = parent
		end

		holder = make("Frame", {
			Name = "SubPages",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = parent,
		})

		--// สีตามธีม
		local function paint(animate)
			local time = animate and 0.22 or 0

			for index, item in ipairs(items) do
				local selected = index == current
				local fill = selected and theme.Controls.SelectionFocused or theme.Controls.View
				local text = selected and theme.Text.SelectionPrimary
					or (item.Hovered and theme.Text.Primary or theme.Text.Secondary)
				local color, alpha = text[1].Value, text[2].Value

				-- อันที่เลือกเป็นสีขาวล้วน
				if selected then
					color, alpha = Color3.new(1, 1, 1), 0
				end

				item.Gradient.Enabled = selected
				item.Stroke.Color = theme.Controls.ViewBorder[1].Value

				tween(item.Button, time, Enum.EasingStyle.Quad, {
					BackgroundColor3 = fill[1].Value,
					BackgroundTransparency = fill[2].Value,
				})
				tween(item.Stroke, time, Enum.EasingStyle.Quad, {
					Transparency = selected and 1 or theme.Controls.ViewBorder[2].Value,
				})
				tween(item.Label, time, Enum.EasingStyle.Quad, { TextColor3 = color, TextTransparency = alpha })
				if item.Image then
					tween(item.Image, time, Enum.EasingStyle.Quad, { ImageColor3 = color, ImageTransparency = alpha })
				end
			end
		end

		for _, value in ipairs({
			theme.Controls.View[1],
			theme.Controls.ViewBorder[1],
			theme.Controls.SelectionFocused[1],
			theme.Text.Primary[1],
			theme.Text.Secondary[1],
		}) do
			value:Connect(function()
				task.defer(paint, false)
			end)
		end

		local controller = { Type = "SubTabs", Theme = theme, __instance = bar }

		function controller:Select(which)
			local index = type(which) == "number" and which or table.find(items, which and which.__item)
			if not index or not items[index] or index == current then
				return
			end

			local from = current
			current = index

			local function swap()
				if current ~= index then
					return
				end

				if stopReveal then
					stopReveal()
					stopReveal = nil
				end

				for i, item in ipairs(items) do
					item.Content.Parent = i == index and holder or nil
					item.Object.Selected = i == index
				end

				-- แถวจางเข้ามาทีละแถว จากฝั่งเดียวกับแท็บที่กด
				if from ~= 0 then
					stopReveal = reveal(items[index].Content, holder, parent, index > from and 1 or -1)
				end
			end

			paint(true)

			if pinned then
				parent.CanvasPosition = Vector2.zero
			end

			-- ล้างช่องค้นหาก่อนสลับ ไม่ให้ของในหน้าเดิมค้างซ่อนอยู่
			local ok, field = pcall(function()
				return window.Structures.Titlebar.SearchField.Field
			end)

			if ok and field and field.Text ~= "" then
				field.Text = ""
				task.defer(swap)
			else
				swap()
			end

			if from ~= 0 and properties.Changed then
				task.spawn(properties.Changed, controller, index, items[index].Title)
			end
		end

		function controller:Add(options)
			options = options or {}

			local item = { Title = options.Title or "SubTab", Hovered = false }

			item.Button = make("TextButton", {
				Name = item.Title,
				AutoButtonColor = false,
				BorderSizePixel = 0,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, STYLE.Height),
				Text = "",
				LayoutOrder = #items + 1,
				Parent = bar,
			})
			make("UICorner", { CornerRadius = UDim.new(0, STYLE.Radius), Parent = item.Button })
			item.Stroke = make("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = item.Button,
			})
			item.Gradient = make("UIGradient", {
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(100, 230, 235)),
				Enabled = false,
				Parent = item.Button,
			})
			make("UIPadding", {
				PaddingLeft = UDim.new(0, STYLE.Padding),
				PaddingRight = UDim.new(0, STYLE.Padding),
				Parent = item.Button,
			})
			make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = item.Button,
			})

			if options.Icon then
				item.Image = make("ImageLabel", {
					BackgroundTransparency = 1,
					Image = options.Icon,
					Size = UDim2.fromOffset(STYLE.Icon, STYLE.Icon),
					LayoutOrder = 1,
					Parent = item.Button,
				})
			end

			item.Label = make("TextLabel", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", STYLE.Weight),
				Text = item.Title,
				TextSize = STYLE.TextSize,
				LayoutOrder = 2,
				Parent = item.Button,
			})

			item.Content = make("Frame", {
				Name = "SubPage",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
			})
			make("UIListLayout", {
				Padding = UDim.new(0, 9),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = item.Content,
			})

			-- เว้นระยะหัวข้อ PageSection ให้เหมือน Page ปกติ
			local previous = nil
			item.Content.ChildAdded:Connect(function(child)
				if not child:IsA("GuiObject") then
					return
				end

				local before = previous
				previous = child.Name

				if child.Name == "PageSection" and before and before ~= "PageSection" then
					task.defer(function()
						local padding = child:FindFirstChildOfClass("UIPadding")
						if padding then
							padding.PaddingTop = UDim.new(0, 18)
						end
					end)
				end
			end)

			-- object ที่ใช้สร้าง component ได้เหมือน Tab
			local object = binder.Apply(cascade.Components, {
				Type = "SubTab",
				Title = item.Title,
				Theme = theme,
				Selected = false,
				__item = item,
				__container = item.Content,
				__window = window,
			})
			item.Object = object

			table.insert(items, item)
			local index = #items

			item.Button.MouseEnter:Connect(function()
				item.Hovered = true
				paint(true)
			end)
			item.Button.MouseLeave:Connect(function()
				item.Hovered = false
				paint(true)
			end)
			item.Button.MouseButton1Click:Connect(function()
				controller:Select(index)
			end)

			if current == 0 or options.Selected then
				controller:Select(index)
			else
				paint(false)
			end

			return object
		end

		paint(false)

		return controller
	end)

	return cascade
end
