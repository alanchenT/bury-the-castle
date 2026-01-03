local fluid = require("@pkg/fluid")
local create = fluid.create
local derive = fluid.derive

type Source<T> = fluid.Source<T>
type UsedAs<T> = fluid.UsedAs<T>

local function model_viewport(properties: {
	anchor_point: Vector2?,
	size: UsedAs<UDim2>?,
	position: UsedAs<UDim2>?,
	background_transparency: UsedAs<number>,
	background_color_3: UsedAs<Color3>,
	model: () -> Model,
	view_offset: () -> Vector3,
})
	local get_camera_cframe = derive(function()
		local model = properties.model()
		if not model then
			return CFrame.identity
		end

		local model_position = model:GetPivot().Position
		return CFrame.new(model_position + properties.view_offset(), model_position)
	end)

	local viewport_camera = create("Camera")({
		CFrame = get_camera_cframe,
	})

	return create("ViewportFrame")({
		AnchorPoint = properties.anchor_point or Vector2.new(0.5, 0.5),
		Size = properties.size or UDim2.fromScale(1, 1),
		Position = properties.position or UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = properties.background_transparency,
		BackgroundColor3 = properties.background_color_3,
		CurrentCamera = viewport_camera,

		viewport_camera,

		create("WorldModel")({
			properties.model,
		}),
	})
end

return model_viewport
