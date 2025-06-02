local Vide = require("@Packages/vide")
local create, source, derive = Vide.create, Vide.source, Vide.derive

type Source<T> = Vide.Source<T>

type Properties = {
	Progress: Source<number>,
	BackgroundTransparency: number,
	-- Type: "VERTICAL" | "HORIZONTAL",
}

return function(properties: Properties)
	local getSize = derive(function()
		return UDim2.fromScale(1, properties.Progress())
	end)

	local getPosition = derive(function()
		return UDim2.fromScale(0, 1 - properties.Progress())
	end)

	return create("Frame")({
		Size = getSize,
		Position = getPosition,
		BackgroundTransparency = properties.BackgroundTransparency,
	})
end
