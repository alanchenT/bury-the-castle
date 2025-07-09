local Client = require("@Core/Simulation/Client")
local Network = require("@Network/Network")
local AssetManager = require("@Shared/Assets/AssetManager")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")

local Fluid = require("@Packages/Fluid")
local create, source, derive, mount, effect, cleanup, spring =
	Fluid.create, Fluid.source, Fluid.derive, Fluid.mount, Fluid.effect, Fluid.cleanup, Fluid.spring

local lerp = Fluid.lerp

local EffectsFolder = workspace:WaitForChild("Effects") :: Folder

local entityIndicatorEvent = Network.Event("EntityIndicator")

type Source<T> = Fluid.Source<T>

type EntityIndicatorParams = {
	Type: {
		Damage: true?,
		Kill: true?,
	},
	EntityId: number,
	Params: {
		Damage: number?,
	},
}

type IndicatorType = "Damage"

type IndicatorRecord = {
	Value: Source<number>,
	Lifetime: Source<number>,
	MaxLifetime: Source<number>,
	Destroy: () -> (),
}

type IndicatorPartProperties = {
	Position: Source<Vector3>,
	BillboardGui: BillboardGui,
}

type DamageIndicatorProperties = {
	EntityId: number,
	WorldModel: Model,
	Value: Source<number>,
	Lifetime: Source<number>,
	MaxLifetime: Source<number>,
}

local indicators: {
	[number]: {
		[IndicatorType]: IndicatorRecord,
	},
} = {}

local function createSound(pathToSound: string): Sound
	local soundId = AssetManager.GetAudioId(pathToSound)

	local sound = Instance.new("Sound")
	sound.Name = "IndicatorSound"
	sound.SoundId = soundId
	sound.Volume = 0.25
	sound.Parent = EffectsFolder

	sound.Ended:Connect(function()
		sound:Destroy()
	end)

	return sound
end

local function destroyIndicator(entityId: number, type: IndicatorType)
	local entityIndicatorsTable = indicators[entityId]

	if not entityIndicatorsTable then
		return
	end

	entityIndicatorsTable[type] = nil

	if not next(entityIndicatorsTable) then
		indicators[entityId] = nil
	end
end

local function indicatorPart(properties: IndicatorPartProperties): Part
	local billboardGui = properties.BillboardGui

	return create("Part")({
		Name = "Indicator",
		Position = properties.Position,
		Size = Vector3.one,
		Anchored = true,
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,

		billboardGui,
	})
end

local function damageIndicator(properties: DamageIndicatorProperties): Part
	local entityId = properties.EntityId

	local damage = properties.Value
	local lifetime = properties.Lifetime
	local maxLifetime = properties.MaxLifetime

	local primaryPart = properties.WorldModel.PrimaryPart :: BasePart
	local position = source(primaryPart.Position)

	local t = source(Vector3.new(0, 4, 0))
	local test = lerp(t, function()
		return 3
	end)

	local defaultTextSize = source(32)
	local textSize = lerp(function()
		return 20
	end, maxLifetime)

	local defaultStudsOffset = source(Vector3.new(0, 2, 0))

	local studsOffset = lerp(function()
		return Vector3.new(0, 4, 0)
	end, maxLifetime)

	-- TODO: This goes outside of the component
	local sound = createSound("ui/damage")

	effect(function()
		if lifetime() >= maxLifetime() then
			-- -- Reset springs and billboard position
			-- textSizeSetter({
			-- 	position = defaultTextSize(),
			-- })

			-- studsOffsetSetter({
			-- 	position = defaultStudsOffset(),
			-- })

			position(primaryPart.Position)

			sound:Play()
		end
	end)

	local getText = derive(function(): string
		return `-{damage()}`
	end)

	return indicatorPart({
		Position = position,

		BillboardGui = create("BillboardGui")({
			Name = "DamageIndicator",

			LightInfluence = 0,
			MaxDistance = 500,
			StudsOffsetWorldSpace = studsOffset,
			AlwaysOnTop = true,
			Size = UDim2.fromOffset(30, 30),
			SizeOffset = Vector2.new(0, 0.5),
			ResetOnSpawn = false,

			DistanceUpperLimit = 500,

			Destroying = function()
				destroyIndicator(entityId, "Damage")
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

					FontFace = Styles.Fonts.ArimoBold,
					TextScaled = false,
					TextSize = textSize,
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
	if not worldModel then -- This is a pretty useless check, but I wrote it anyways to inflate the lines of code in this file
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
			local value = currentRecord.Value
			value(value() + damage)

			local lifetime = currentRecord.Lifetime
			local maxLifetime = currentRecord.MaxLifetime
			lifetime(maxLifetime())
		else
			local value = source(damage)
			local maxLifetime = source(1)
			local lifetime = source(maxLifetime())

			local destroy: () -> ()
			destroy = mount(function()
				local component = damageIndicator({
					EntityId = entity.Id,
					WorldModel = worldModel,
					Value = value,
					Lifetime = lifetime,
					MaxLifetime = maxLifetime,
				})

				cleanup(function()
					component:Destroy()
				end)

				return component
			end, EffectsFolder)

			entityIndicatorsTable.Damage = {
				Value = value,
				Lifetime = lifetime,
				MaxLifetime = maxLifetime,
				Destroy = destroy,
			}
		end
	end
end)

Update.UpdateSignal:Connect(function(deltaTime: number)
	for entityId, records in indicators do
		for indicatorType, record in records do
			record.Lifetime(record.Lifetime() - deltaTime)

			if record.Lifetime() < 0 then
				record.Destroy()
				records[indicatorType] = nil
			end
		end
	end
end)

return nil
