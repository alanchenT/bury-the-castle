local AssetManager = require("@Shared/Assets/AssetManager")
local Update = require("@UI/Update")
local Styles = require("@UI/Styles")
local Classes = require("@UI/Definitions/Classes")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local backButton = require("./BackButton")

local create = Fluid.create
local effect = Fluid.effect
local source = Fluid.source
local derive = Fluid.derive

type Source<T> = Fluid.Source<T>
type ClassDefinition = Classes.ClassDefinition

local function classButton()
	return create("Frame")({})
end

return function()
	local isVisible = derive(function()
		return Update.GetCurrentLayer() == "ClassSelection"
	end)

	return create("Frame")({
		Name = "ClassSelection",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = usePx(UDim2.fromOffset(900, 600)),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = isVisible,
		BackgroundColor3 = Styles.Colors.Gray,
	})
end
