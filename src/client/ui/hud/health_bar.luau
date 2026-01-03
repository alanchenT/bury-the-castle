local styles = require("@ui/styles")
local progress_bar = require("@ui/components/progress_bar")
local use_px = require("@ui/use_px")
local use_atom = require("@ui/use_atom")
local local_character = require("@client/local_character")

local fluid = require("@pkg/fluid")
local create = fluid.create
local derive = fluid.derive

type Source<number> = fluid.Source<number>
type UsedAs<T> = fluid.UsedAs<T>

local INVALID_HEALTH = -1

local function health_text(properties: {
	size: UsedAs<UDim2>,
	position: UsedAs<UDim2>?,
	health: () -> number,
	max_health: () -> number,
})
	local get_health_text = derive(function(): string
		return tostring(properties.health())
	end)

	local get_max_health_text = derive(function(): string
		return "| " .. tostring(properties.max_health())
	end)

	return create("Frame")({
		Size = properties.size,
		Position = properties.position,
		BackgroundTransparency = 1,
		LayoutOrder = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = use_px(UDim.new(0, 12)),
		}),

		create("TextLabel")({
			LayoutOrder = 1,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,

			Text = get_health_text,
			FontFace = styles.fonts.gotham_bold,
			TextSize = use_px(36),
			TextColor3 = styles.colors.white,

			create("UIStroke")({
				Thickness = use_px(5),
			}),
		}),

		create("TextLabel")({
			LayoutOrder = 2,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,

			Text = get_max_health_text,
			FontFace = styles.fonts.gotham_bold,
			TextSize = use_px(24),
			TextColor3 = styles.colors.white,
		}),
	})
end

local function health_progress_bar(properties: {
	size: UsedAs<UDim2>,
	position: UsedAs<UDim2>?,
	health: () -> number,
	max_health: () -> number,
})
	local fraction = derive(function()
		return properties.health() / properties.max_health()
	end)

	local progress = derive(function()
		return math.clamp(fraction(), 0, 1)
	end)

	return create("Frame")({
		Size = properties.size,
		Position = properties.position,
		BackgroundColor3 = styles.colors.darker_gray,
		BorderSizePixel = 0,
		LayoutOrder = 2,
		ClipsDescendants = true,

		create("UICorner")({
			CornerRadius = use_px(UDim.new(0, 15)),
		}),

		create("UIStroke")({
			Thickness = use_px(5),
		}),

		progress_bar({
			progress = progress,
			type = "horizontal",
			bar_properties = {
				BackgroundColor3 = styles.colors.white,

				create("UICorner")({
					CornerRadius = use_px(UDim.new(0, 15)),
				}),
			} :: fluid.PropertiesFor<Frame>,
		}),
	})
end

local function health_bar(properties: {
	position: UsedAs<UDim2>,
	size: UsedAs<UDim2>,
})
	local character = local_character()
	local health = use_atom(character.health)
	local max_health = use_atom(character.max_health)

	local is_visible = derive(function(): boolean
		return health() > INVALID_HEALTH
	end)

	return create("Frame")({
		Name = "HealthBar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.position,
		Size = properties.size,

		BackgroundTransparency = 1,
		Visible = is_visible,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = use_px(UDim.new(0, 3)),
		}),

		health_text({
			size = use_px(UDim2.fromOffset(300, 50)),
			health = health,
			max_health = max_health,
		}),

		health_progress_bar({
			size = use_px(UDim2.fromOffset(300, 30)),
			health = health,
			max_health = max_health,
		}),
	})
end

return health_bar
