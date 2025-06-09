local Vide = require("@Packages/vide")
local create, derive = Vide.create, Vide.derive

type Source<T> = Vide.Source<T>

type Properties = {
	Progress: Source<number>,
	BackgroundTransparency: number,
	BackgroundColor: Color3?,
	Type: "VERTICAL" | "HORIZONTAL",
}

return function(properties: Properties)
	local getSize = derive(function()
		if properties.Type == "VERTICAL" then
			return UDim2.fromScale(1, properties.Progress())
		else
			return UDim2.fromScale(properties.Progress(), 1)
		end
	end)

	local getPosition = derive(function()
		if properties.Type == "VERTICAL" then
			return UDim2.fromScale(0, 1 - properties.Progress())
		else
			return UDim2.fromScale(0, 0)
		end
	end)

	return create("Frame")({
		Size = getSize,
		Position = getPosition,
		BackgroundColor = properties.BackgroundColor,
		BackgroundTransparency = properties.BackgroundTransparency,
	})
end
