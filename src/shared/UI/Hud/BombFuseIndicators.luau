local Client = require("@Core/Simulation/Client")
local Projectile = require("@Shared/Projectiles/Projectile")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")
local Globals = require("@Shared/Globals")

local Fluid = require("@Packages/Fluid")
local create, source, derive, root, spring = Fluid.create, Fluid.source, Fluid.derive, Fluid.root, Fluid.spring

type Projectile = Projectile.Projectile
type Source<T> = Fluid.Source<T>

type Properties = {
	Id: number,
	Projectile: Projectile,
	Fuse: Source<number>,
}

local MINIMUM_DISPLAYED_FUSE = 0.05

local indicators = {} :: { Source<number> }

local function fuseIndicator(properties: Properties)
	local projectile = properties.Projectile
	local fuse = properties.Fuse

	local getFuseText = derive(function(): string
		if fuse() < MINIMUM_DISPLAYED_FUSE then
			return ""
		end

		return string.format("%.1f", fuse())
	end)

	return create("BillboardGui")({
		Name = "FuseIndicator",

		LightInfluence = 0,
		Parent = projectile.PrimaryPart,
		Adornee = projectile.PrimaryPart,
		MaxDistance = 500, -- IDK
		StudsOffsetWorldSpace = Vector3.new(0, 1, 0),
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(35, 35),
		SizeOffset = Vector2.new(0, 0.5),
		ResetOnSpawn = false,

		DistanceUpperLimit = 500,

		Destroying = function()
			indicators[properties.Id] = nil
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
				TextScaled = true,
				TextColor3 = Styles.Colors.White,

				Text = getFuseText,

				create("UIPadding")({
					PaddingBottom = UDim.new(0.1, 0),
					PaddingLeft = UDim.new(0.1, 0),
					PaddingRight = UDim.new(0.1, 0),
					PaddingTop = UDim.new(0.1, 0),
				}),

				create("UIStroke")({
					Thickness = 3,
				}),
			}),
		}),
	})
end

Update.UpdateSignal:Connect(function()
	for id, entity in Client.NetworkedEntities do
		if not entity.Classes.Projectile then
			continue
		end

		local projectile = entity :: Projectile

		local fuse = projectile.Values.Fuse :: number?
		if not fuse then
			continue
		end

		if projectile.WorldModel:GetPivot().Y >= Globals.MODEL_INIT_HEIGHT then
			continue
		end

		if not indicators[id] then
			local fuseSource = source(fuse) :: Source<number>

			indicators[id] = fuseSource

			root(function()
				fuseIndicator({
					Id = id,
					Projectile = projectile,
					Fuse = fuseSource,
				})
			end)
		else
			indicators[id](fuse)
		end
	end
end)

return nil
