local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")

local IS_EDIT = false
local IS_SERVER = RunService:IsServer()
local IS_CLIENT = RunService:IsClient()
local IS_STUDIO = RunService:IsStudio()

local IS_ONLINE = game.JobId ~= ""
local IS_RCC = IS_ONLINE and IS_SERVER

pcall(function()
	IS_EDIT = RunService:IsEdit()
end)

return table.freeze({
	IS_RCC = IS_RCC,
	IS_EDIT = IS_EDIT,

	IS_TEST_RUN = IS_STUDIO and not IS_EDIT,

	IS_SERVER = IS_SERVER,
	IS_CLIENT = IS_CLIENT,
	IS_STUDIO = IS_STUDIO,
	IS_ONLINE = IS_ONLINE,

	IS_TEN_FOOT = GuiService:IsTenFootInterface(),
	IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
	IS_VR = VRService.VREnabled,
})
