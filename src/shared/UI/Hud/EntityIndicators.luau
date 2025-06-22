--!nonstrict

local Client = require("@Core/Simulation/Client")
local Network = require("@Network/Network")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")
local Globals = require("@Shared/Globals")

local Vide = require("@Packages/vide")
local create, source, derive, root, effect, cleanup, spring =
	Vide.create, Vide.source, Vide.derive, Vide.root, Vide.effect, Vide.cleanup, Vide.spring

local Effects = workspace:WaitForChild("Effects") :: Folder

local entityIndicatorEvent = Network.Event("EntityIndicator")

type Source<T> = Vide.Source<T>

type EntityIndicatorParams = {
	Type: {
		Damage: true?,
	},
	EntityId: number,
	Params: {
		Damage: number?,
	},
}

type IndicatorType = "Damage"

type IndicatorRecord = {
	Source: Source<number>,
	Destroy: () -> (),
}

type IndicatorPartProperties = {
	Position: Source<Vector3>,
	BillboardGui: BillboardGui,
}

type DamageIndicatorProperties = {
	EntityId: number,
	WorldModel: Model,
	Source: Source<number>,
}

local indicators: {
	[number]: {
		[IndicatorType]: IndicatorRecord,
	},
} = {}

local function indicatorPart(properties: IndicatorPartProperties): Part
	return create("Part")({
		Name = "Indicator",
		Parent = Effects,
		Position = properties.Position,
		Anchored = true,
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,

		properties.BillboardGui,
	})
end

local function damageIndicator(properties: DamageIndicatorProperties)
	local entityId = properties.EntityId
	local damage = properties.Source

	local removeTask: thread? = nil

	local primaryPart = properties.WorldModel.PrimaryPart :: BasePart

	local size = source(UDim2.fromOffset(35, 35))
	local studsOffset = source(Vector3.new(0, 2, 0))
	local position = source(primaryPart.Position)

	local getText = derive(function(): string
		return `-{damage()}`
	end)

	effect(function()
		-- Set size + offset here

		if removeTask then
			task.cancel(removeTask)
			removeTask = nil
		end

		local d = damage()

		removeTask = task.delay(1, function()
			warn("BYE BYE")
			local record = indicators[entityId].Damage
			record.Destroy()
		end)

		cleanup(function() end)
	end)

	return indicatorPart({
		Position = position,
		BillboardGui = create("BillboardGui")({
			Name = "DamageIndicator",

			LightInfluence = 0,
			Parent = primaryPart,
			Adornee = primaryPart,
			MaxDistance = 500,
			StudsOffsetWorldSpace = studsOffset,
			AlwaysOnTop = true,
			Size = size,
			SizeOffset = Vector2.new(0, 0.5),
			ResetOnSpawn = false,

			DistanceUpperLimit = 500,

			Destroying = function()
				local entityIndicatorsTable = indicators[entityId]

				if not entityIndicatorsTable then
					return
				end

				entityIndicatorsTable.Damage = nil

				if not next(entityIndicatorsTable) then
					indicators[entityId] = nil
				end
			end,

			create("Frame")({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,

				create("TextLabel")({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,

					Font = Styles.Fonts.NormalBold,
					TextScaled = true,
					TextColor3 = Styles.Colors.Red,

					Text = getText,

					create("UIPadding")({
						PaddingBottom = UDim.new(0.1, 0),
						PaddingLeft = UDim.new(0.1, 0),
						PaddingRight = UDim.new(0.1, 0),
						PaddingTop = UDim.new(0.1, 0),
					}),

					create("UIStroke")({
						Thickness = 2,
					}),
				}),
			}),
		}),
	})
end

entityIndicatorEvent:Connect(function(params: EntityIndicatorParams)
	local entity = Client.NetworkedEntities[params.EntityId]

	local worldModel = entity.WorldModel
	if not worldModel then -- This is a useless check, but I wrote it anyways to inflate the lines of code in this file
		return
	end

	local entityIndicatorsTable = indicators[entity.Id]
	if not entityIndicatorsTable then
		indicators[entity.Id] = {}
		entityIndicatorsTable = indicators[entity.Id]
	end

	local indicatorType = params.Type
	if indicatorType.Damage then
		local damage = params.Params.Damage :: number

		local currentRecord = entityIndicatorsTable.Damage
		if currentRecord then
			local currentSource = currentRecord.Source
			currentSource(currentSource() + damage)
		else
			local newSource = source(damage)

			entityIndicatorsTable.Damage = {
				Source = newSource,
			}

			local destroy = root(function()
				local component = damageIndicator({
					EntityId = entity.Id,
					WorldModel = worldModel,
					Source = newSource,
				})

				cleanup(function()
					component:Destroy()
				end)
			end)

			entityIndicatorsTable.Damage.Destroy = destroy
		end
	end
end)

return nil
