local Vide = require("@Packages/vide")
local create, derive = Vide.create, Vide.derive

type Source<T> = Vide.Source<T>

type Properties = {
	AnchorPoint: Vector2?,
	Size: UDim2?,
	Position: UDim2?,
	BackgroundTransparency: number,
	BackgroundColor3: Color3,
	Model: Source<Model>,
	ViewOffset: Vector3,
}

return function(properties: Properties)
	local getCameraCFrame = derive(function()
		local model = properties.Model()
		if not model then
			return CFrame.new()
		end

		local modelPosition = model:GetPivot().Position
		return CFrame.new(modelPosition + properties.ViewOffset, modelPosition)
	end)

	local modelCamera = create("Camera")({
		CFrame = getCameraCFrame,
	})

	return create("ViewportFrame")({
		AnchorPoint = properties.AnchorPoint or Vector2.new(0.5, 0.5),
		Size = properties.Size or UDim2.fromScale(1, 1),
		Position = properties.Position or UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = properties.BackgroundTransparency,
		BackgroundColor3 = properties.BackgroundColor3,
		CurrentCamera = modelCamera,

		modelCamera,

		create("WorldModel")({
			properties.Model,
		}),
	})
end
