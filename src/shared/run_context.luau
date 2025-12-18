local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")

local is_edit = false
local is_server = RunService:IsServer()
local is_client = RunService:IsClient()
local is_studio = RunService:IsStudio()

local is_online = game.JobId ~= ""
local is_rcc = is_online and is_server

pcall(function()
	is_edit = RunService:IsEdit()
end)

return table.freeze({
	is_rcc = is_rcc,
	is_edit = is_edit,

	is_test_run = is_studio and not is_edit,

	is_server = is_server,
	is_client = is_client,
	is_studio = is_studio,
	is_online = is_online,

	is_ten_foot = GuiService:IsTenFootInterface(),
	is_touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
	is_vr = VRService.VREnabled,
})
