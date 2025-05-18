--!nonstrict

local Client = require("@Core/Simulation/Client")
local Character = require("@Shared/Character/Character")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")

local Vide = require("@Packages/vide")
local create, source, derive = Vide.create, Vide.source, Vide.derive

type Source<T> = Vide.Source<T>
type Character = Character.Character

export type Properties = {
	Size: UDim2?,
	Item: string,
}

local function updateSources()
	local entity = Client.GetOwnedEntityOfClass("Character")

	if not entity then
		healthSource(-1)
		return
	end

	local character = entity :: Character
end

return function(properties: Properties)
	Update.UpdateSignal:Connect(function()
		updateSources(health)
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.Size or UDim2.fromScale(1, 1),

		BackgroundTransparency = 1,

		create("UIAspectRatioConstraint")({
			AspectRatio = 1,
		}),
	})
end
