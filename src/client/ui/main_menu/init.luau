local assets = require("@engine/assets")
local ui = require("@ui")
local styles = require("@ui/styles")

local fluid = require("@pkg/fluid")
local use_px = require("@ui/use_px")

local create = fluid.create
local derive = fluid.derive

-- local backpack = require("./Backpack")
-- local loadouts = require("./Loadouts")
-- local class_selection = require("./ClassSelection")
-- local server_yield_notification = require("./ServerYieldNotification")

type Layer = ui.Layer
type UsedAs<T> = fluid.UsedAs<T>

local ROUTES: { [Layer]: { title: string, icon: string } } = {
	play = {
		title = "Play",
		icon = assets.image("kill_icons/bomb_explosion").id,
	},

	backpack = {
		title = "Backpack",
		icon = assets.image("menu_icons/backpack").id,
	},

	shop = {
		title = "Shop",
		icon = assets.image("kill_icons/bomb").id,
	},

	settings = {
		title = "Settings",
		icon = assets.image("kill_icons/bomb").id,
	},
}

local function menu_button(properties: {
	route: Layer,
	background_color3: UsedAs<Color3>?,
	border_color: UsedAs<Color3>?,
})
	local route_info = ROUTES[properties.route]

	return create("TextButton")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.2),
		BackgroundColor3 = properties.background_color3 or styles.colors.dark_gray,
		Text = "",

		MouseEnter = function() end,

		MouseLeave = function() end,

		Activated = function()
			ui.push_layer_stack(properties.route)
		end,

		create("UICorner")({
			CornerRadius = use_px(UDim.new(0, 20)),
		}),

		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Thickness = use_px(3),
			Color = properties.border_color or styles.colors.gray,
		}),

		create("UIPadding")({
			PaddingLeft = use_px(UDim.new(0, 20)),
		}),

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = use_px(UDim.new(0, 15)),
		}),

		create("ImageLabel")({
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0.2, 0.75),

			Image = route_info.icon,
			ScaleType = Enum.ScaleType.Fit,

			create("UIAspectRatioConstraint")({
				AspectRatio = 1,
			}),
		}),

		create("TextLabel")({
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0.6, 0.75),

			FontFace = styles.fonts.gotham_bold,
			Text = route_info.title,
			TextSize = use_px(36),
			TextColor3 = styles.colors.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
	})
end

local function game_logo(properties: {
	size: UsedAs<UDim2>,
	position: UsedAs<UDim2>,
})
	return create("ImageLabel")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.size,
		Position = properties.position,

		BackgroundTransparency = 1,

		Image = assets.image("game_logo").id,
		ScaleType = Enum.ScaleType.Fit,
	})
end

local function menu_panel(properties: {
	visible: () -> boolean,
})
	local button_list_padding = use_px(UDim.new(0, 20))

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = use_px(UDim2.fromOffset(750, 600)),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = properties.visible,

		BackgroundColor3 = styles.colors.gray,

		create("UICorner")({
			CornerRadius = use_px(UDim.new(0, 35)),
		}),

		create("UIStroke")({
			Thickness = use_px(10),
			Color = styles.colors.dark_gray,
		}),

		game_logo({
			size = UDim2.fromScale(0.9, 0.3),
			position = UDim2.fromScale(0.5, 0.17),
		}),

		create("Frame")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(0.9, 0.6),
			Position = UDim2.fromScale(0.5, 0.65),

			BackgroundColor3 = styles.colors.darker_gray,

			create("UICorner")({
				CornerRadius = use_px(UDim.new(0, 35)),
			}),

			create("UIStroke")({
				Thickness = use_px(10),
				Color = styles.colors.dark_gray,
			}),

			create("UIPadding")({
				PaddingTop = button_list_padding,
				PaddingBottom = button_list_padding,
			}),

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = button_list_padding,
			}),

			menu_button({
				route = "play",
			}),

			menu_button({
				route = "backpack",
			}),

			menu_button({
				route = "shop",
			}),

			menu_button({
				route = "settings",
			}),
		}),
	})
end

local function main_menu()
	local show_buttons = derive(function()
		return ui.current_layer() == "main_menu"
	end)

	return create("ScreenGui")({
		Name = "main_menu",
		Enabled = derive(function()
			return ui.is_layer_active("main_menu")
		end),

		menu_panel({
			visible = show_buttons,
		}),

		-- backpack(),
		-- loadouts(),
		-- class_selection(),
		-- server_yield_notification(),
	})
end

return main_menu
