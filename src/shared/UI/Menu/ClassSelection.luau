local AssetManager = require("@Shared/Assets/AssetManager")
local Main = require("@UI/Main")
local Styles = require("@UI/Styles")
local Classes = require("@UI/Definitions/Classes")
local Components = require("@UI/Components")
local Network = require("@Network/Network")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local useAtom = require("@UI/useAtom")

local backButton = require("./BackButton")
local classTab = require("./ClassTab")

local create = Fluid.create
local effect = Fluid.effect
local source = Fluid.source
local derive = Fluid.derive
local spring = Fluid.spring

local changeClassEvent = Network.Event("ChangeClass")

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>
type ClassDefinition = Classes.ClassDefinition

local selectedClass = source("")

local function classSelectionHeader(properties: {
	Position: UsedAs<UDim2>,
})
	local text = source("SELECT YOUR CLASS")

	return create("TextLabel")({
		Name = "ClassSelectionHeader",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = usePx(UDim2.fromOffset(600, 100)),
		Text = text,

		FontFace = Styles.Fonts.NormalBold,
		TextWrapped = true,
		TextSize = usePx(48),
		TextColor3 = Styles.Colors.White,
		TextXAlignment = Enum.TextXAlignment.Left,

		BackgroundTransparency = 1,

		create("UIStroke")({
			Thickness = usePx(6),
		}),
	})
end

local function classDescriptionPanel(properties: {
	Position: UsedAs<UDim2>,
})
	local className = source("")
	local classIcon = source("")
	local classDescriptionText = source("")
	local classSplashText = source("")

	effect(function()
		local currentClass = selectedClass()
		if currentClass == "" then
			className("WHO YOU GONNA CALL?")
			classDescriptionText("")
			classSplashText("")
			classIcon("")
		else
			className(currentClass:upper())

			local classDefinition = Classes[currentClass] :: ClassDefinition
			classDescriptionText(classDefinition.Description)
			classSplashText(classDefinition.SplashText)
			classIcon(classDefinition.ClassIcon)
		end
	end)

	return create("Frame")({
		Name = "ClassDescriptionPanel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = usePx(UDim2.fromOffset(600, 450)),

		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 15)),
		}),

		create("Frame")({
			Name = "ClassNameContainer",
			AutomaticSize = Enum.AutomaticSize.XY,
			LayoutOrder = 1,
			BackgroundTransparency = 1,

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = usePx(UDim.new(0, 5)),
			}),

			create("ImageLabel")({
				Name = "ClassIcon",
				LayoutOrder = function()
					return if classIcon() == "" then 100 else -1
				end,

				Size = usePx(UDim2.fromOffset(50, 50)),
				Image = classIcon,
				ScaleType = Enum.ScaleType.Fit,
				BackgroundTransparency = 1,
			}),

			create("TextLabel")({
				Name = "ClassNameHeader",
				LayoutOrder = 1,
				Text = className,

				Size = usePx(UDim2.new(1, 0, 0, 50)),
				FontFace = Styles.Fonts.NormalBold,
				TextWrapped = true,
				TextSize = usePx(36),
				TextColor3 = Styles.Colors.White,
				TextXAlignment = Enum.TextXAlignment.Left,

				BackgroundTransparency = 1,

				create("UIStroke")({
					Thickness = usePx(5),
				}),
			}),
		}),

		create("TextLabel")({
			Name = "ClassDescription",
			LayoutOrder = 2,
			Text = classDescriptionText,

			AutomaticSize = Enum.AutomaticSize.Y,

			Size = UDim2.new(1, 0, 0, 0),
			FontFace = Styles.Fonts.NormalBold,
			TextWrapped = true,
			TextSize = usePx(24),
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,

			BackgroundTransparency = 1,

			create("UIStroke")({
				Thickness = usePx(3),
			}),
		}),

		create("TextLabel")({
			Name = "ClassSplashText",
			LayoutOrder = 3,
			Text = classSplashText,

			AutomaticSize = Enum.AutomaticSize.Y,

			Size = UDim2.new(1, 0, 0, 0),
			FontFace = Styles.Fonts.NormalBoldItalic,
			TextWrapped = true,
			TextSize = usePx(20),
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTransparency = 0.15,

			BackgroundTransparency = 1,

			create("UIStroke")({
				Thickness = usePx(1),
				Transparency = 0.5,
			}),
		}),
	})
end

local function playButton(properties: {
	Position: UsedAs<UDim2>,
})
	local text = source("PLAY")

	effect(function()
		local currentClass = selectedClass()
		if currentClass == "" then
			text("SELECT A CLASS")
		else
			text(`PLAY {currentClass:upper()}`)
		end
	end)

	return Components.Button({
		Type = "TextButton",
		ScaleSpringDamping = 1,
		ScaleSpringSpeed = 12,
		PressVelocity = -10,
		PressScale = 1.2,

		Properties = {
			Name = "PlayButton",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = properties.Position,
			Size = usePx(UDim2.fromOffset(180, 80)),

			Text = text,
			FontFace = Styles.Fonts.NormalBold,
			TextWrapped = true,
			TextSize = usePx(24),
			TextColor3 = Styles.Colors.White,

			BackgroundColor3 = Styles.Colors.DarkGray2,

			Activated = function()
				if selectedClass() == "" then
					return
				end

				-- TOOD: Check if selected class matches current character's class

				changeClassEvent:FireServer({
					Class = selectedClass(),
				})

				-- if success then
				Main.ClearLayerStack()
			end,

			create("UIStroke")({
				Thickness = usePx(4),
			}),

			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Thickness = usePx(6),
			}),

			create("UIPadding")({
				PaddingLeft = usePx(UDim.new(0, 10)),
				PaddingRight = usePx(UDim.new(0, 10)),
			}),

			create("UICorner")({
				CornerRadius = usePx(UDim.new(0, 15)),
			}),
		},
	})
end

return function()
	local isVisible = derive(function()
		return Main.GetCurrentLayer() == "ClassSelection"
	end)

	return create("Frame")({
		Name = "ClassSelection",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = isVisible,
		BackgroundTransparency = 1,

		classSelectionHeader({
			Position = usePx(UDim2.fromOffset(550, 75)),
		}),

		classDescriptionPanel({
			Position = usePx(UDim2.fromOffset(550, 350)),
		}),

		playButton({
			Position = usePx(UDim2.new(0.5, 0, 0, 620)),
		}),

		classTab({
			Source = selectedClass,
			Direction = "Horizontal",
			Position = usePx(UDim2.new(0.5, 0, 0, 720)),
			Size = usePx(UDim2.fromOffset(750, 150)),
			CanDeselect = true,
		}),
	})
end
