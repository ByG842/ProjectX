--[[
	SubTabs สำหรับ Cascade Aurora (segmented control แบบ macOS)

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
		local moveId = 0

		--// แถบ segmented control
		local bar = make("Frame", {
			Name = "SubTabBar",
			Size = UDim2.new(1, 0, 0, 34),
			BorderSizePixel = 0,
		})
		make("UICorner", { CornerRadius = UDim.new(0, 10), Parent = bar })
		local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = bar })

		local rail = make("Frame", {
			Name = "Rail",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.new(1, -6, 1, -6),
			Parent = bar,
		})

		local thumb = make("Frame", {
			Name = "Thumb",
			BorderSizePixel = 0,
			Visible = false,
			Parent = rail,
		})
		make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = thumb })
		-- ไล่สีเดียวกับแท็บที่เลือกใน sidebar ของ Cascade Aurora
		make("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(100, 230, 235)),
			Parent = thumb,
		})

		bar.Parent = parent

		-- กล่องรวมหน้าย่อย ทำให้ลำดับใน page ไม่สลับตอนเปลี่ยนแท็บ
		local holder = make("Frame", {
			Name = "SubPages",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = parent,
		})

		--// สีตามธีม
		local function paint(animate)
			local time = animate and 0.25 or 0

			bar.BackgroundColor3 = theme.Controls.View[1].Value
			bar.BackgroundTransparency = theme.Controls.View[2].Value
			stroke.Color = theme.Controls.ViewBorder[1].Value
			stroke.Transparency = theme.Controls.ViewBorder[2].Value
			thumb.BackgroundColor3 = theme.Controls.SelectionFocused[1].Value
			thumb.BackgroundTransparency = theme.Controls.SelectionFocused[2].Value

			for index, item in ipairs(items) do
				local text = index == current and theme.Text.SelectionPrimary
					or (item.Hovered and theme.Text.Primary or theme.Text.Secondary)
				local color, alpha = text[1].Value, text[2].Value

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

		--// ตัวเลื่อน: ยืดไปหาเป้าหมายก่อน แล้วค่อยหดเด้งเข้าที่
		local function moveThumb(from, to)
			local count = #items
			local width = 1 / count
			local target = { Position = UDim2.fromScale((to - 1) * width, 0), Size = UDim2.fromScale(width, 1) }

			moveId += 1
			local id = moveId
			thumb.Visible = true

			if from == 0 then
				thumb.Position, thumb.Size = target.Position, target.Size
				return
			end

			local low, high = math.min(from, to), math.max(from, to)
			tween(thumb, 0.14, Enum.EasingStyle.Quad, {
				Position = UDim2.new((low - 1) * width, 0, 0, 2),
				Size = UDim2.new((high - low + 1) * width, 0, 1, -4),
			})

			task.delay(0.12, function()
				if id == moveId then
					tween(thumb, 0.38, Enum.EasingStyle.Back, target)
				end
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

				for i, item in ipairs(items) do
					item.Content.Parent = i == index and holder or nil
					item.Object.Selected = i == index
				end

				-- เนื้อหาลอยขึ้นจากด้านล่าง
				if from ~= 0 then
					local padding = items[index].Padding
					padding.PaddingTop = UDim.new(0, 22)
					tween(padding, 0.45, Enum.EasingStyle.Quint, { PaddingTop = UDim.new(0, 0) })
				end
			end

			moveThumb(from, index)
			paint(true)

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
				BackgroundTransparency = 1,
				Text = "",
				ZIndex = 2,
				Parent = rail,
			})

			local inner = make("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 2,
				Parent = item.Button,
			})
			local scale = make("UIScale", { Parent = inner })
			make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = inner,
			})

			if options.Icon then
				item.Image = make("ImageLabel", {
					BackgroundTransparency = 1,
					Image = options.Icon,
					Size = UDim2.fromOffset(15, 15),
					LayoutOrder = 1,
					ZIndex = 2,
					Parent = inner,
				})
			end

			item.Label = make("TextLabel", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium),
				Text = item.Title,
				TextSize = 14,
				LayoutOrder = 2,
				ZIndex = 2,
				Parent = inner,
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
			item.Padding = make("UIPadding", { Parent = item.Content })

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

			for i, other in ipairs(items) do
				other.Button.Position = UDim2.fromScale((i - 1) / #items, 0)
				other.Button.Size = UDim2.fromScale(1 / #items, 1)
			end

			item.Button.MouseEnter:Connect(function()
				item.Hovered = true
				paint(true)
			end)
			item.Button.MouseLeave:Connect(function()
				item.Hovered = false
				tween(scale, 0.2, Enum.EasingStyle.Back, { Scale = 1 })
				paint(true)
			end)
			item.Button.MouseButton1Down:Connect(function()
				tween(scale, 0.1, Enum.EasingStyle.Quad, { Scale = 0.92 })
			end)
			item.Button.MouseButton1Up:Connect(function()
				tween(scale, 0.25, Enum.EasingStyle.Back, { Scale = 1 })
			end)
			item.Button.MouseButton1Click:Connect(function()
				controller:Select(index)
			end)

			if current == 0 or options.Selected then
				controller:Select(index)
			else
				moveThumb(0, current)
				paint(false)
			end

			return object
		end

		paint(false)

		return controller
	end)

	return cascade
end
