local Update = require("@UI/Update")
local Styles = require("@UI/Styles")

local Vide = require("@Packages/vide")

local create = Vide.create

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
