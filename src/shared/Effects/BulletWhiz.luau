local RunService = game:GetService("RunService")

local RunContext = require("@Shared/RunContext")
local ObjectCache = require("@Utilities/ObjectCache")
local AssetManager = require("@Shared/Assets/AssetManager")

export type BulletWhizData = {
	CFrame: CFrame,
	DistanceTraveled: number,
	MaxDistance: number,
	Sound: Sound,
	SoundModifier: (Sound, number) -> ()?,
}

export type BulletWhizParams = {
	MaxDistance: number?,
	Sound: Sound | string,
	SoundModifier: (Sound, number) -> ()?,
}

-- TODO: ConVars

local soundContainer = Instance.new("Part")
soundContainer.Anchored = true
soundContainer.Size = Vector3.new(0.5, 0.5, 0.5)
soundContainer.CanCollide = false
soundContainer.CanTouch = false
soundContainer.CanQuery = false
soundContainer.Transparency = 1
soundContainer.Name = "SoundContainer"

local camera = workspace.CurrentCamera
local soundContainerCache = ObjectCache.new("BulletWhizSounds", soundContainer, 100)

local projectileMap: { [BasePart]: BulletWhizData } = {}

local BulletWhiz = {}

function BulletWhiz.Create(projectile: BasePart, params: BulletWhizParams): ()
	local sound: Sound
	if type(params.Sound) == "string" then
		sound = Instance.new("Sound")
		sound.SoundId = AssetManager.GetAudioId(params.Sound)
	else
		sound = params.Sound
	end

	projectileMap[projectile] = {
		CFrame = CFrame.new(),
		DistanceTraveled = 0,
		MaxDistance = params.MaxDistance or 10,
		Sound = sound,
		SoundModifier = params.SoundModifier,
	}
end

function BulletWhiz.Update(projectile: BasePart, previousPosition: Vector3, nextPosition: Vector3): ()
	if not projectileMap[projectile] then
		return
	end

	projectileMap[projectile].CFrame = CFrame.lookAt(nextPosition, previousPosition + nextPosition)
	projectileMap[projectile].DistanceTraveled = (nextPosition - previousPosition).Magnitude
end

function BulletWhiz.Destroy(projectile: BasePart): ()
	projectileMap[projectile] = nil
end

if RunContext.IsClient then
	RunService.PreRender:Connect(function(deltaTime: number)
		local cameraCFrame = camera.CFrame

		for instance, data in projectileMap do
			local cFrame = data.CFrame
			local relative = cameraCFrame.Position - cFrame.Position
			local dotMagnitude = math.abs(cFrame.LookVector:Dot(relative))

			if dotMagnitude > data.DistanceTraveled then
				continue
			end

			local magRealSpace = cFrame.LookVector * dotMagnitude
			local offset = relative - magRealSpace

			if data.MaxDistance < offset.Magnitude then
				continue
			end

			local container = soundContainerCache:Get(cameraCFrame - offset)
			local soundClone = data.Sound:Clone()
			soundClone.Parent = container

			if data.SoundModifier then
				data.SoundModifier(soundClone, offset.Magnitude)
			end

			soundClone.Ended:Connect(function()
				soundClone:Destroy()
				soundContainerCache:Return(container)
			end)

			soundClone:Play()
		end
	end)
end

return BulletWhiz
