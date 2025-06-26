local Update = require("@UI/Update")
local Styles = require("@UI/Styles")

local Vide = require("@Packages/vide")

local create = Vide.create
local derive = Vide.derive

local ownedItems = {}

local function itemGrid()
	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.9),
		Position = UDim2.fromScale(0.5, 0.5),

		BackgroundColor3 = Styles.Colors.Gray,
	})
end

return function()
	return create("Frame")({
		Name = "Backpack",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.8),
		Position = UDim2.fromScale(0.5, 0.5),

		Visible = derive(function()
			return Update.GetCurrentLayer() == "Backpack"
		end),

		BackgroundColor3 = Styles.Colors.DarkGray,

		itemGrid(),
	})
end
