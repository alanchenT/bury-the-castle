local Simulation = require("@Core/Simulation/Simulation")
local Update = require("@UI/Update")

-- Very, very dumb
while Update.GetLocalCharacter() == nil do
	task.wait()
end

local healthBar = require("./HealthBar")
local baseHealthBar = require("./BaseHealthBar")
local inventory = require("./Inventory")
local killFeed = require("./KillFeed")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")

local create = Fluid.create
local derive = Fluid.derive

require("./BombFuseIndicators")
require("./EntityIndicators")

return function()
	return create("ScreenGui")({
		Name = "Hud",
		Enabled = derive(function()
			return #Update.LayerStack() == 0
		end),

		healthBar({
			Position = UDim2.fromScale(0.2, 0.9),
			Size = usePx(UDim2.fromOffset(300, 150)),
		}),

		inventory({
			Position = UDim2.fromScale(0.5, 0.9),
			Size = usePx(UDim2.fromOffset(500, 80)),
		}),

		baseHealthBar({
			Position = UDim2.fromScale(0.75, 0.05),
			Size = UDim2.fromScale(0.2, 0.05),
			Team = "BLUE",
		}),

		baseHealthBar({
			Position = UDim2.fromScale(0.25, 0.05),
			Size = UDim2.fromScale(0.2, 0.05),
			Team = "RED",
		}),

		killFeed({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromScale(0.3, 0.4),
		}),
	})
end
