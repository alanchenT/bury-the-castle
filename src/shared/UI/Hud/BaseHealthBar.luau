--!nonstrict

local Types = require("@Types")
local Client = require("@Core/Simulation/Client")
local Base = require("@Core/Game/Base")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")
local ProgressBar = require("./ProgressBar")

local Fluid = require("@Packages/Fluid")
local create, source, derive = Fluid.create, Fluid.source, Fluid.derive

type Source<T> = Fluid.Source<T>
type Base = Base.Base

export type Properties = {
	Position: UDim2,
	Size: UDim2,
	Team: Types.Team,
}

local function updateSources(
	team: Types.Team,
	healthSource: Source<number>,
	maxHealthSource: Source<number>,
	ratio: Source<number>
)
	for entityId, entity in Client.NetworkedEntities do
		if entity.ClassName ~= "Base" then
			continue
		end

		local base = entity :: Base
		if base.Team == team then
			healthSource(base.Health)
			maxHealthSource(base.MaxHealth)
			ratio(base.Health / base.MaxHealth)

			return
		end
	end

	healthSource(-1)
end

return function(properties: Properties)
	local health = source(4000)
	local maxHealth = source(health())
	local ratio = source(1)

	Update.UpdateSignal:Connect(function()
		updateSources(properties.Team, health, maxHealth, ratio)
	end)

	local getHealthText = derive(function(): string
		return tostring(health())
	end)

	local isVisible = derive(function(): boolean
		return health() ~= -1
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = properties.Size,

		BackgroundTransparency = 1,
		Visible = isVisible,

		create("TextLabel")({
			Text = getHealthText,

			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),

			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalBold :: any,
			TextScaled = true,
			TextColor3 = Styles.Colors.White,

			create("UITextSizeConstraint")({
				MaxTextSize = 32,
				MinTextSize = 16,
			}),

			create("UIStroke")({
				Thickness = 4,
			}),
		}),
	})
end
