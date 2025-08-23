local Main = require("@UI/Main")

local Fluid = require("@Packages/Fluid")

local create = Fluid.create
local source = Fluid.source
local derive = Fluid.derive
local spring = Fluid.spring
local effect = Fluid.effect

type Source<T> = Fluid.Source<T>
type PropertiesFor<T> = Fluid.PropertiesFor<T>

local Components = {}

function Components.Button(properties: {
	Type: ("ImageButton" | "TextButton")?,
	Properties: PropertiesFor<ImageButton | TextButton>,
	ScaleSpringDamping: number?,
	ScaleSpringSpeed: number?,
	PressVelocity: number?,
	PressScale: number?,
	HoverScale: number?,

	IsSelected: Source<boolean>?,
})
	local isHovering = source(false)
	local isPressed = source(false)
	local isSelected = properties.IsSelected or source(false)

	local scaleTarget = source(1)
	local scale, scaleControl =
		spring(scaleTarget, properties.ScaleSpringSpeed or 12, properties.ScaleSpringDamping or 1)

	effect(function()
		if isPressed() then
			scaleTarget(properties.PressScale or 1.35)
			scaleControl({
				position = properties.HoverScale or 1.15,
				velocity = properties.PressVelocity or -15,
			})
		elseif isSelected() then
			scaleTarget(1.25)
		elseif isHovering() then
			scaleTarget(properties.HoverScale or 1.15)
		else
			scaleTarget(1)
		end
	end)

	-- effect(function()
	-- 	if not isSelected() and isHovering() then
	-- 	end
	-- end)

	local instance = create(properties.Type or "TextButton") :: any

	return instance({
		create("UIScale")({
			Scale = scale,
		}),

		MouseEnter = function()
			isHovering(true)
		end,

		MouseLeave = function()
			isHovering(false)
			isPressed(false)
		end,

		MouseButton1Up = function()
			isPressed(true)
		end,

		MouseButton1Down = function()
			isPressed(false)
		end,

		properties.Properties,
	})
end

function Components.RouteButton(properties: {
	Where: Main.Layer,
	Type: ("ImageButton" | "TextButton")?,
	Properties: PropertiesFor<ImageButton | TextButton>,
	ScaleSpringDamping: number?,
	ScaleSpringSpeed: number?,
	PressVelocity: number?,
	PressScale: number?,
	HoverScale: number?,
})
	local buttonProperties = {
		Activated = function()
			local layerToPop = Main.GetCurrentLayer()
			if not layerToPop then
				return
			end

			Main.PopLayer(#Main.LayerStack())
		end,
		properties.Properties,
	}

	return Components.Button({
		Type = properties.Type,
		Properties = buttonProperties,
		ScaleSpringDamping = properties.ScaleSpringDamping,
		ScaleSpringSpeed = properties.ScaleSpringSpeed,
		PressVelocity = properties.PressVelocity,
		PressScale = properties.PressScale,
		HoverScale = properties.HoverScale,
	})
end

return Components
