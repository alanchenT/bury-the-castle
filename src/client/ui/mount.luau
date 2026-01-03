local Players = game:GetService("Players")

local use_px = require("./use_px")

local fluid = require("@pkg/fluid")
local mount = fluid.mount

local player_gui = Players.LocalPlayer.PlayerGui

mount(function()
	use_px.mount()

	return {
		require("./main_menu")(),
		require("./hud")(),
	}
end, player_gui)

return nil
