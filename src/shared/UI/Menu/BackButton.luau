local Update = require("@UI/Update")
local Styles = require("@UI/Styles")

local Fluid = require("@Packages/Fluid")

local create = Fluid.create

export type Properties = {
	[any]: any,
}

return function(properties: Properties)
	return create("TextButton")({
		MouseButton1Click = function()
			local layerToPop = Update.GetCurrentLayer()
			if not layerToPop then
				return
			end

			Update.PopLayer(#Update.LayerStack())
		end,

		properties,
	})
end
