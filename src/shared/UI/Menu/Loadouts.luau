--!nonstrict

local AssetManager = require("@Shared/Assets/AssetManager")
local Update = require("@UI/Update")
local Styles = require("@UI/Styles")
local Items = require("@UI/Definitions/Items")
local ItemQualities = require("@UI/Definitions/ItemQualities")
local ItemSchema = require("@Shared/Items/ItemSchema")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")
local classTab = require("./ClassTab")
local backButton = require("./BackButton")

local create = Vide.create
local derive = Vide.derive
local effect = Vide.effect
local source = Vide.source

type Source<T> = Vide.Source<T>

local currentClass = source("Demoman")

local function characterViewport() end

return function()
	local isVisible = derive(function()
		return Update.GetCurrentLayer() == "Loadouts"
	end)

	return create("Frame")({
		Name = "Loadouts",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(1000, 750)),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = isVisible,
		BackgroundColor3 = Styles.Colors.Gray,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 35)),
		}),

		create("UIStroke")({
			Thickness = usePx(10),
			Color = Styles.Colors.DarkGray,
		}),

		classTab({
			Source = currentClass,
			Size = usePx(UDim2.fromOffset(800, 150)),
			Position = UDim2.fromScale(0.5, 0.15),
		}),
	})
end
