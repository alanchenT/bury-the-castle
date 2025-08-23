local Main = require("@UI/Main")
local Styles = require("@UI/Styles")

local Fluid = require("@Packages/Fluid")

local create = Fluid.create

export type Properties = {
	[any]: any,
}

return function(properties: Properties)
	return create("TextButton")({
		MouseButton1Click = function()
			local layerToPop = Main.GetCurrentLayer()
			if not layerToPop then
				return
			end

			Main.PopLayer(#Main.LayerStack())
		end,

		properties,
	})
end
