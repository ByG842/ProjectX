--!nocheck
-- ธีมเพิ่ม 10 ธีมสำหรับ Cascade
-- ใช้: require(path.CascadeThemes)(cascade)
--      cascade.New({ Theme = cascade.Themes.Midnight })
return function(cascade)
	local value = cascade.Creator.Value

	local function c(hex, alpha)
		return { value(Color3.fromHex(hex)), value(1 - (alpha or 100) / 100) }
	end

	local function grad(top, bottom)
		return value(ColorSequence.new(Color3.fromHex(top), Color3.fromHex(bottom)))
	end

	local function make(id, light, bg, view, bar, track, sel, top, bottom, switch)
		local ink = light and "000000" or "FFFFFF"
		return {
			_id = id,
			Text = {
				Primary = c(ink, 85),
				Secondary = c(ink, light and 55 or 58),
				Tertiary = c(ink, 28),
				Quaternary = c(ink, 10),
				Quinary = c(ink, 5),
				SelectionPrimary = c("FFFFFF"),
				PrimaryAccent = light and c("4D4D4D") or c("FFFFFF", 38),
			},
			Accents = { Red = c(light and "FF3B30" or "FF453A") },
			Controls = {
				Background = c(bg),
				View = c(view),
				ViewBorder = c(sel, light and 14 or 24),
				WindowControlDisabled = c(ink, 20),
				WindowControlIcon = c("000000", 50),
				WindowControlStroke = c(ink, 10),
				Exit = c("FF5F57"),
				Minimize = c("FEBC2E"),
				Zoom = c("28C840"),
				SwitchAccent = c(switch),
				Selection = c(sel),
				SelectionStroke = c(sel, 60),
				SelectionFocused = c(sel),
				SelectionFocusedAccent = c("FFFFFF", 85),
				Sidebar = c(bar, light and 88 or 86),
				ScrollBar = c(ink, 35),
				Separator = { Background = c(bg), Shadow = c("FFFFFF", 0) },
				Titlebar = c(bar),
				TitlebarShadow = {
					Background = c(light and track or bg),
					Color = grad("000000", "FFFFFF"),
					Transparency = value(NumberSequence.new(light and 0.85 or 0.5, 1)),
				},
				Toggle = {
					Knob = c("FFFFFF"),
					KnobEffects = c("FFFFFF"),
					SwitchOff = c(light and track or "8A8A8A", light and 100 or 40),
					SwitchOn = c(switch),
					DepthEffect = grad("E1E1E1", "FFFFFF"),
				},
				Slider = {
					Track = c(track),
					TrackEffects = c("000000", 10),
					Thumb = c("FFFFFF"),
					ThumbStroke = c("000000", 20),
					ThumbEffects = c("FFFFFF", 80),
				},
				Button = {
					Shadow = value(Color3.new(0, 0, 0)),
					FillPrimary = grad(top, bottom),
					FillSecondary = light and grad("FFFFFF", bar) or grad(track, track),
				},
				Stepper = {
					Background = c(light and view or bg),
					Dropshadow = c("000000", light and 30 or 100),
					Separator = c(ink, 10),
					Filler = c(ink, 4),
					SegmentShadow = grad("000000", "000000"),
				},
				RadioButtonGroup = {
					Background = c(light and view or bg),
					Dot = c("FFFFFF"),
					Stroke = c("000000", light and 10 or 20),
					Overlay = c(ink, 8),
					InnerShadow = c(ink, 10),
				},
				MenuButton = {
					IndicatorBackground = c(ink, 10),
					MenuBackground = c(light and view or bar, 96),
				},
				ImageSurface = { Gradient = grad("FFFFFF", "BEBEBE") },
			},
		}
	end

	cascade.Themes.Midnight = make("Midnight", false, "0B1020", "111830", "172040", "26335E", "3B63E6", "5B8CFF", "3348C8", "5B8CFF")
	cascade.Themes.Sakura = make("Sakura", true, "FFF5F8", "FFFBFC", "FCE4EC", "F3CBD8", "C93C6E", "E0577F", "B8336A", "E86A92")
	cascade.Themes.Emerald = make("Emerald", false, "081410", "0E1F19", "132A21", "1F4234", "0F8A62", "14996C", "0A6B4C", "34D399")
	cascade.Themes.Sunset = make("Sunset", false, "1A0F1F", "24152A", "301B36", "4A2A4E", "C2416B", "D9542F", "A8307A", "FF8A5B")
	cascade.Themes.Ocean = make("Ocean", false, "06171F", "0B222D", "102D3A", "1C4656", "0E7C96", "1189A8", "0B5C86", "22D3EE")
	cascade.Themes.Lavender = make("Lavender", true, "F7F5FF", "FCFBFF", "EAE5FB", "D7CEF4", "6D4FD1", "8465E0", "5B3FBF", "8B6FE8")
	cascade.Themes.Mocha = make("Mocha", false, "1C1512", "261D19", "31251F", "4C3A30", "9C6240", "B0744C", "7E4A2E", "D9A066")
	cascade.Themes.Mint = make("Mint", true, "F2FBF8", "FAFEFD", "DDF3EB", "C2E6DA", "0F7F68", "159A7E", "0B6E5A", "1FB895")
	cascade.Themes.Neon = make("Neon", false, "0A0A12", "11111D", "181828", "2A2A48", "B0179E", "D61CA8", "6A2BD9", "00E5FF")
	cascade.Themes.Noir = make("Noir", false, "0A0A0A", "131313", "1B1B1B", "303030", "B3202A", "D12B36", "8A1119", "E5383B")

	return cascade.Themes
end
