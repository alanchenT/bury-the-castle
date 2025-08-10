local Simulation = require("@Core/Simulation/Simulation")
local PlayerRecord = require("@Core/Simulation/PlayerRecord")
local BaseItem = require("@Shared/Items/BaseItem")
local Character = require("@Shared/Character/Character")

type PlayerRecord = PlayerRecord.PlayerRecord
type BaseItem = BaseItem.BaseItem
type Character = Character.Character

local ItemUtilities = {}

-- Projectile weapons
function ItemUtilities.DetermineProjectileSpawnPosition(
	self: BaseItem,
	playerRecord: PlayerRecord
): (Vector3, RaycastResult?)
	if self.CharacterOwner == nil then
		return Vector3.zero, nil
	end

	local lookVector = playerRecord:GetLookVector()

	local velocity = playerRecord.LatestCommand.Velocity
	local velocityLatency = 0.1
	local distanceAhead = 3

	local owner = Simulation.FromId(self.OwnerId)

	if owner.ClassName == "Character" then
		local character = owner :: Character

		-- Lag compensation (especially for when we're flying around)
		local commandDelay = math.min(workspace:GetServerTimeNow() - playerRecord.LatestCommand.CreationTime, 0.1)
		velocityLatency = commandDelay * 2 + playerRecord.ViewInterpolationDelay

		local boundingBox = character:GetBoundingBox()
		if boundingBox then
			distanceAhead = (boundingBox.Size.Z / 2) + 1
		end
	end

	local spawnPosition = playerRecord:GetPosition() + lookVector * distanceAhead + velocity * velocityLatency

	local raycastParams = RaycastParams.new()
	raycastParams.CollisionGroup = "Projectile"
	raycastParams:AddToFilter(self.CharacterOwner)

	local check = workspace:Raycast(
		playerRecord:GetPosition() - lookVector * distanceAhead * 0.5,
		lookVector * 1.5 * distanceAhead,
		raycastParams
	)

	return spawnPosition, check
end

function ItemUtilities.ReloadSingly(self: BaseItem)
	local values = self.Values

	local reserveAmmo = values.ReserveAmmo
	local clip = values.Clip
	local maxClip = values.MaxClip

	local amountToAdd = math.min(maxClip - clip, reserveAmmo)
	values.ReserveAmmo -= amountToAdd
	values.Clip += amountToAdd
end

function ItemUtilities.ShouldReload(self: BaseItem): boolean
	local values = self.Values

	local reserveAmmo = values.ReserveAmmo
	local clip = values.Clip
	local maxClip = values.MaxClip

	if reserveAmmo <= 0 then -- Not possible to reload
		return false
	end

	if clip >= maxClip then -- Don't need to reload
		return false
	end

	return true
end

return ItemUtilities
