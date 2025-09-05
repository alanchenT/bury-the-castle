--!nonstrict

local AssetManager = require("@Shared/Assets/AssetManager")
local Main = require("@UI/Main")
local Styles = require("@UI/Styles")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")

local create = Fluid.create
local derive = Fluid.derive

local backpack = require("./Backpack")
local loadouts = require("./Loadouts")
local classSelection = require("./ClassSelection")
local serverYieldNotification = require("./ServerYieldNotification")

type UsedAs<T> = Fluid.UsedAs<T>

local routes: { [string]: { Icon: string, Title: string } } = {
	Play = {
		Title = "Play",
		Icon = AssetManager.GetImageId("kill_icons/bomb_explosion"),
	},

	Backpack = {
		Title = "Backpack",
		Icon = AssetManager.GetImageId("menu_icons/backpack"),
	},

	Shop = {
		Title = "Shop",
		Icon = AssetManager.GetImageId("kill_icons/bomb"),
	},

	Settings = {
		Title = "Settings",
		Icon = AssetManager.GetImageId("kill_icons/bomb"),
	},
}

type MenuButtonProperties = {
	Route: string,
	BackgroundColor3: Color3,
	BorderColor: Color3,
}

type MenuPanelProperties = {
	Visible: () -> boolean,
}

local function menuButton(properties: MenuButtonProperties)
	local routeInfo = routes[properties.Route]

	return create("TextButton")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.2),
		BackgroundColor3 = properties.BackgroundColor3 or Styles.Colors.DarkGray,
		Text = "",

		MouseEnter = function() end,

		MouseLeave = function() end,

		Activated = function()
			Main.PushLayer(properties.Route)
		end,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 20)),
		}),

		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Thickness = usePx(3),
			Color = properties.BorderColor or Styles.Colors.Gray,
		}),

		create("UIPadding")({
			PaddingLeft = usePx(UDim.new(0, 20)),
		}),

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = usePx(UDim.new(0, 15)),
		}),

		create("ImageLabel")({
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0.2, 0.75),

			Image = routeInfo.Icon,
			ScaleType = Enum.ScaleType.Fit,

			create("UIAspectRatioConstraint")({
				AspectRatio = 1,
			}),
		}),

		create("TextLabel")({
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(0.6, 0.75),

			FontFace = Styles.Fonts.NormalBold,
			Text = routeInfo.Title,
			TextSize = usePx(36),
			TextColor3 = Styles.Colors.White,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
	})
end

local function gameLogo(properties: {
	Size: UsedAs<UDim2>,
	Position: UsedAs<UDim2>,
})
	return create("ImageLabel")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.Size,
		Position = properties.Position,

		BackgroundTransparency = 1,

		Image = AssetManager.GetImageId("game_logo"),
		ScaleType = Enum.ScaleType.Fit,
	})
end

local function menuPanel(properties: MenuPanelProperties)
	local buttonListPadding = usePx(UDim.new(0, 20))

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(750, 600)),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = properties.Visible,

		BackgroundColor3 = Styles.Colors.Gray,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 35)),
		}),

		create("UIStroke")({
			Thickness = usePx(10),
			Color = Styles.Colors.DarkGray,
		}),

		gameLogo({
			Size = UDim2.fromScale(0.9, 0.3),
			Position = UDim2.fromScale(0.5, 0.17),
		}),

		create("Frame")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(0.9, 0.6),
			Position = UDim2.fromScale(0.5, 0.65),

			BackgroundColor3 = Styles.Colors.DarkGray2,

			create("UICorner")({
				CornerRadius = usePx(UDim.new(0, 35)),
			}),

			create("UIStroke")({
				Thickness = usePx(10),
				Color = Styles.Colors.DarkGray,
			}),

			create("UIPadding")({
				PaddingTop = buttonListPadding,
				PaddingBottom = buttonListPadding,
			}),

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = buttonListPadding,
			}),

			menuButton({
				Route = "Play",
			}),

			menuButton({
				Route = "Backpack",
			}),

			menuButton({
				Route = "Shop",
			}),

			menuButton({
				Route = "Settings",
			}),
		}),
	})
end

return function()
	local showButtons = derive(function()
		return Main.GetCurrentLayer() == "MainMenu"
	end)

	return create("ScreenGui")({
		Name = "MainMenu",
		Enabled = derive(function()
			return Main.IsLayerActive("MainMenu")
		end),

		menuPanel({
			Visible = showButtons,
		}),

		backpack(),
		loadouts(),
		classSelection(),
		serverYieldNotification(),
	})
end
