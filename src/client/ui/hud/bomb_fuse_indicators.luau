local styles = require("@ui/styles")
local world = require("@engine/world")
local use_px = require("@ui/use_px")

local fluid = require("@pkg/fluid")
local create = fluid.create
local source = fluid.source
local derive = fluid.derive
local root = fluid.root
local interval = fluid.interval

type Source<T> = fluid.Source<T>

local MINIMUM_DISPLAYED_FUSE = 0.05
local UPDATE_RATE = 10

local fuse_sources = {} :: { Source<number> }

local function fuse_indicator(properties: {
	id: number,
	model: Model,
	fuse: Source<number>,
})
	local fuse = properties.fuse

	local get_fuse_text = derive(function(): string
		if fuse() < MINIMUM_DISPLAYED_FUSE then
			return ""
		end

		return string.format("%.1f", fuse())
	end)

	return create("BillboardGui")({
		Name = "FuseIndicator",

		LightInfluence = 0,
		Parent = properties.model.PrimaryPart,
		Adornee = properties.model.PrimaryPart,
		MaxDistance = 500, -- IDK
		StudsOffsetWorldSpace = Vector3.new(0, 1, 0),
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(35, 35),
		SizeOffset = Vector2.new(0, 0.5),
		ResetOnSpawn = false,

		Destroying = function()
			fuse_sources[properties.id] = nil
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

				FontFace = styles.fonts.arimo_bold,
				TextSize = use_px(32),
				TextColor3 = styles.colors.white,

				Text = get_fuse_text,

				create("UIStroke")({
					Thickness = use_px(3),
				}),
			}),
		}),
	})
end

local function bomb_fuse_indicators()
	return interval(function()
		for id, entity in world.networked_entities do
			if not entity.is_a.projectile then
				continue
			end

			-- Yeah, this is NOT typesafe!
			local fuse = entity.fuse :: number?
			if not fuse then
				continue
			end

			if not fuse_sources[id] then
				local fuse_source = source(fuse) :: Source<number>

				fuse_sources[id] = fuse_source

				root(function()
					fuse_indicator({
						id = id,
						model = entity.model.instance,
						fuse = fuse_source,
					})
				end)
			else
				fuse_sources[id](fuse)
			end
		end

		return nil
	end, UPDATE_RATE)
end

return bomb_fuse_indicators
