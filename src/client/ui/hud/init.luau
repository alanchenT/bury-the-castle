local ui = require("@ui")
local use_px = require("@ui/use_px")
local health_bar = require("@self/health_bar")
local inventory = require("@self/inventory")
local bomb_fuse_indicators = require("@self/bomb_fuse_indicators")

local fluid = require("@pkg/fluid")
local create = fluid.create
local derive = fluid.derive

local function hud()
	bomb_fuse_indicators()

	return create("ScreenGui")({
		Name = "hud",

		Enabled = derive(function()
			return ui.layer_count() == 0
		end),

		health_bar({
			position = UDim2.fromScale(0.2, 0.9),
			size = use_px(UDim2.fromOffset(300, 150)),
		}),

		inventory({
			position = UDim2.fromScale(0.5, 0.9),
			size = use_px(UDim2.fromOffset(500, 80)),
		}),
	})
end

return hud
