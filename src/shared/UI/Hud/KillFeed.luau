--!nonstrict

local Client = require("@Core/Simulation/Client")
local Character = require("@Shared/Character/Character")
local Network = require("@Network/Network")
local AssetManager = require("@Shared/Assets/AssetManager")
local Styles = require("@UI/Styles")
local Main = require("@UI/Main")
local KillTypes = require("@Core/KillTypes")

local Fluid = require("@Packages/Fluid")
local create = Fluid.create
local source = Fluid.source
local values = Fluid.for_values

local usePx = require("@UI/usePx")

local killFeedEvent = Network.Event("KillFeed")

type Source<T> = Fluid.Source<T>
type Character = Character.Character

type KillFeedParams = {
	TargetId: number,
	KillerId: number?,
	AssistId: number?,
	KillTypes: { string },
	IsRelevant: boolean,
}

type KillIconProperties = {
	Type: string,
	LayoutOrder: number,
	IsRelevant: boolean,
}

type KillFeedEntryProperties = {
	Index: Source<number>,
	Params: KillFeedParams,
}

type KillFeedProperties = {
	AnchorPoint: Vector2,
	Position: UDim2,
	Size: UDim2,
}

local MAX_ENTRIES = 6

local RELEVANT_DISPLAY_TIME = 8
local DISPLAY_TIME = 5

local function killIcon(properties: KillIconProperties): ImageLabel
	local killType = KillTypes[properties.Type]

	local imageName = killType.Image
	if not imageName then
		imageName = "default"
	end

	local aspect = killType.Aspect or 1

	local imageId = AssetManager.GetImageId(`kill_icons/{imageName}`)

	return create("ImageLabel")({
		Name = "KillIcon",
		Size = UDim2.new(1, 0, 0.9, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = properties.LayoutOrder,

		BackgroundTransparency = 1,

		Image = imageId,
		ScaleType = Enum.ScaleType.Fit,

		create("UIAspectRatioConstraint")({
			AspectRatio = aspect,
			DominantAxis = Enum.DominantAxis.Height,
		}),
	})
end

local function killIconContainer(icons: { ImageLabel })
	return create("Frame")({
		Name = "KillIconContainer",
		Size = UDim2.new(0, 0, 0.9, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 50,

		BackgroundTransparency = 1,

		create("UIPadding")({
			PaddingRight = usePx(UDim.new(0, 10)),
			PaddingLeft = usePx(UDim.new(0, 10)),
		}),

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		icons,
	})
end

local function killFeedEntry(properties: KillFeedEntryProperties)
	local params = properties.Params

	local target = Client.NetworkedEntities[params.TargetId] :: Character
	local killer = Client.NetworkedEntities[params.KillerId] :: Character?
	local assist = Client.NetworkedEntities[params.AssistId] :: Character?
	local killTypes = params.KillTypes

	local killerText = ""
	if killer and killer ~= target then
		killerText = killer:GetName()
	end

	local killIcons = {}
	for i, killType in killTypes do
		table.insert(
			killIcons,
			killIcon({
				Type = killTypes[i],
				LayoutOrder = i,
				IsRelevant = params.IsRelevant,
			})
		)
	end

	return create("Frame")({
		Size = usePx(UDim2.fromOffset(0, 32)),
		AutomaticSize = Enum.AutomaticSize.X,

		LayoutOrder = properties.Index,

		BackgroundTransparency = 0,
		BackgroundColor3 = if params.IsRelevant then Styles.Colors.Pearl else Styles.Colors.LightGray,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 7)),
		}),

		create("UIPadding")({
			PaddingRight = usePx(UDim.new(0, 18)),
			PaddingLeft = usePx(UDim.new(0, 18)),
		}),

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextLabel")({
			Name = "Killers",
			Size = UDim2.fromScale(0, 0.85),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = 0,

			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.Normal,
			Text = killerText,
			TextSize = usePx(24),
			TextColor3 = Styles.Colors.Black, -- TODO: Team colors
		}),

		killIconContainer(killIcons),

		create("TextLabel")({
			Name = "Target",
			Size = UDim2.fromScale(0, 0.85),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = 100,

			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.Normal,
			Text = target:GetName(),
			TextSize = usePx(24),
			TextColor3 = Styles.Colors.Black, -- TODO
		}),
	})
end

return function(properties: KillFeedProperties)
	local entries = {}
	local entriesSource = source(entries)

	local function insertEntry(params: KillFeedParams): ()
		local character = Main.LocalCharacter()

		if not character then
			return
		end

		local characterId = character.Id

		params.IsRelevant = params.TargetId == characterId
			or params.KillerId == characterId
			or params.AssistId == characterId

		if #entries >= MAX_ENTRIES then
			local amountToRemove = #entries + 1 - MAX_ENTRIES
			for i = 1, amountToRemove do
				table.remove(entries, 1) -- Remove oldest entry
			end
		end

		table.insert(entries, params)
		entriesSource(entries)

		task.delay(if params.IsRelevant then RELEVANT_DISPLAY_TIME else DISPLAY_TIME, function()
			for i, values in entries do
				if values == params then
					table.remove(entries, i)
					break
				end
			end

			entriesSource(entries)
		end)
	end

	killFeedEvent:Connect(insertEntry)

	return create("Frame")({
		Name = "KillFeed",
		AnchorPoint = properties.AnchorPoint,
		Position = properties.Position,
		Size = properties.Size,

		BackgroundTransparency = 1,

		create("UIPadding")({
			PaddingRight = UDim.new(0.025, 0),
		}),

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = usePx(UDim.new(0, 3)),
		}),

		values(entriesSource, function(value: KillFeedParams, i: Source<number>)
			return killFeedEntry({
				Index = i,
				Params = value,
			})
		end),
	})
end
