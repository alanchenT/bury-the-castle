local Character = require("@Shared/Character/Character")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")

local Fluid = require("@Packages/Fluid")
local create = Fluid.create
local source = Fluid.source
local derive = Fluid.derive
local effect = Fluid.effect

local useAtom = require("@UI/useAtom")
local usePx = require("@UI/usePx")

local progressBar = require("./ProgressBar")

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>
type Character = Character.Character

local function healthText(properties: {
	Size: UsedAs<UDim2>,
	Position: UsedAs<UDim2>?,
	Health: Source<number>,
	MaxHealth: Source<number>,
})
	local getHealthText = derive(function(): string
		return tostring(properties.Health())
	end)

	local getMaxHealthText = derive(function(): string
		return "| " .. tostring(properties.MaxHealth())
	end)

	return create("Frame")({
		Size = properties.Size,
		Position = properties.Position,
		BackgroundTransparency = 1,
		LayoutOrder = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 12)),
		}),

		create("TextLabel")({
			LayoutOrder = 1,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,

			Text = getHealthText,
			FontFace = Styles.Fonts.NormalBold,
			TextSize = usePx(36),
			TextColor3 = Styles.Colors.White,

			create("UIStroke")({
				Thickness = usePx(5),
			}),
		}),

		create("TextLabel")({
			LayoutOrder = 2,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,

			Text = getMaxHealthText,
			FontFace = Styles.Fonts.NormalBold,
			TextSize = usePx(24),
			TextColor3 = Styles.Colors.White,
		}),
	})
end

local function healthBar(properties: {
	Size: UsedAs<UDim2>,
	Position: UsedAs<UDim2>?,
	Health: Source<number>,
	MaxHealth: Source<number>,
})
	local fraction = derive(function()
		return properties.Health() / properties.MaxHealth()
	end)

	local progress = derive(function()
		return math.clamp(fraction(), 0, 1)
	end)

	return create("Frame")({
		Size = properties.Size,
		Position = properties.Position,
		BackgroundColor3 = Styles.Colors.DarkGray2,
		BorderSizePixel = 0,
		LayoutOrder = 2,
		ClipsDescendants = true,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 15)),
		}),

		create("UIStroke")({
			Thickness = usePx(5),
		}),

		progressBar({
			Progress = progress,
			Type = "HORIZONTAL",
			BarProperties = {
				BackgroundColor3 = Styles.Colors.White,

				create("UICorner")({
					CornerRadius = usePx(UDim.new(0, 15)),
				}),
			},
			-- BackgroundProperties = {
			-- 	create("UICorner")({
			-- 		CornerRadius = usePx(UDim.new(0, 20)),
			-- 	}),
			-- },
		}),
	})
end

return function(properties: {
	Position: UsedAs<UDim2>,
	Size: UsedAs<UDim2>,
})
	local character = Update.GetLocalCharacter() :: Character

	local health = useAtom(character.Values.Health)
	local maxHealth = useAtom(character.Values.MaxHealth)

	local isVisible = derive(function(): boolean
		return health() > -1
	end)

	return create("Frame")({
		Name = "HealthBar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = properties.Size,

		BackgroundTransparency = 1,
		Visible = isVisible,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 3)),
		}),

		healthText({
			Size = usePx(UDim2.fromOffset(300, 50)),
			Health = health,
			MaxHealth = maxHealth,
		}),

		healthBar({
			Size = usePx(UDim2.fromOffset(300, 30)),
			Health = health,
			MaxHealth = maxHealth,
		}),
	})
end
