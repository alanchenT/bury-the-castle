local AssetManager = require("@Shared/Assets/AssetManager")
local Update = require("@UI/Update")
local Styles = require("@UI/Styles")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")

local create = Vide.create
local derive = Vide.derive

local backpack = require("./Backpack")

type MenuPanelProperties = {
	Visible: () -> boolean,
}

local function menuPanel(properties: MenuPanelProperties)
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

		create("ImageLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(0.85, 0.25),
			Position = UDim2.fromScale(0.5, 0.13),

			BackgroundTransparency = 1,

			Image = AssetManager.GetImageId("game_logo"),
			ScaleType = Enum.ScaleType.Fit,
		}),
	})
end

return function()
	local showButtons = derive(function()
		return Update.GetCurrentLayer() == "MainMenu"
	end)

	return create("ScreenGui")({
		Name = "MainMenu",
		Enabled = derive(function()
			return Update.IsLayerActive("MainMenu")
		end),

		menuPanel({
			Visible = showButtons,
		}),
		backpack(),
	})
end
