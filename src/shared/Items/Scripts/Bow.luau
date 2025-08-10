local RunContext = require("@Shared/RunContext")
local Types = require("@Types")
local BaseItem = require("../BaseItem")
local Timer = require("@Shared/Utilities/Timer")
local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Inventory = require("@Shared/Character/Inventory")
local Projectile = require("@Shared/Projectiles/Projectile")
local ItemUtilities = require("@Shared/Items/ItemUtilities")

type InputInfo = Types.InputInfo
type BaseItem = BaseItem.BaseItem
type Timer = Timer.Timer
type TimerStatus = Timer.TimerStatus
type InventorySlot = Inventory.InventorySlot
type Character = Character.Character

local function getProjectileVelocity(self: BaseItem, chargeTime: number): number
	local min = self.Values.MinProjectileVelocity
	local max = self.Values.MaxProjectileVelocity
	local maxChargeTime = self.Values.MaxChargeTime

	return min + (max - min) * math.clamp(chargeTime / maxChargeTime, 0, 1)
end

local function getProjectileDamage(self: BaseItem, chargeTime: number): number
	local min = self.Values.MinProjectileDamage
	local max = self.Values.MaxProjectileDamage
	local maxChargeTime = self.Values.MaxChargeTime

	return min + (max - min) * math.clamp(chargeTime / maxChargeTime, 0, 1)
end

local function getProjectileDefinitionMod(self: BaseItem, chargeTime: number): any
	local properties = {
		CanHeadshot = self.Values.ProjectileCanHeadshot,
		DamageProperties = {
			BaseDamage = getProjectileDamage(self, chargeTime),
		},
	}

	return properties
end

local function fire(self: BaseItem, drawTime: number): ()
	-- local arrowPart = self.WorldModel:GetPart("Arrow")

	self.AnimationController:Stop("Setup")
	self.AnimationController:Stop("Draw")

	self.AnimationController:Play("Fire")

	if RunContext.IsServer then
		if self.CharacterOwner == nil then
			return
		end

		local playerRecord = Simulation.GetPlayerRecordFromCharacter(self.CharacterOwner)

		if playerRecord == nil then
			return
		end

		local lookVector = playerRecord:GetLookVector()

		local projectile = Projectile.new({
			Name = "Arrow",
			CreatorId = self.OwnerId,
		})
		projectile:MergeDefinition(getProjectileDefinitionMod(self, drawTime))

		local spawnPosition, raycastResult = ItemUtilities.DetermineProjectileSpawnPosition(self, playerRecord)

		Simulation.Insert(projectile)

		if raycastResult then
			projectile:SetCFrame(raycastResult.Position, lookVector) -- Don't spawn things inside or through walls
			projectile:TriggerTouched(raycastResult.Instance)
		else
			projectile:SetCFrame(spawnPosition, lookVector)
			projectile:ApplyImpulse(lookVector, getProjectileVelocity(self, drawTime), true)
		end
	end

	self.Values.Clip -= 1

	local fireTimer = self:GetTimer("Fire")
	fireTimer:Start()

	local actionTimer = self:GetTimer("Action")
	actionTimer:Start()

	local chargeTimer = self:GetTimer("Charge")
	chargeTimer:Reset()
end

local function new(self: BaseItem): BaseItem
	local chargeTimer = self:AddTimer("Charge", self.Values.MaxChargeTime)
	local fireTimer = self:AddTimer("Fire", self.Values.FireCooldown)
	local reloadTimer = self:AddTimer("Reload", self.Values.ReloadTime)

	local actionTimer = self:AddTimer("Action", 0.4) -- Time after attack and before reload

	self.OnSetActive:Connect(function(inputInfo: InputInfo, state: boolean)
		if state then
			self:Equip()
			self.AnimationController:Play("Equip")
			self.AnimationController:Play("Idle")
			-- Equip speed timer
		end
	end)

	self.OnOtherItemSetActive:Connect(function(otherItem: BaseItem, inputInfo: InputInfo, state: boolean)
		if otherItem.Definition.Tags.Equippable and state then
			self:Unequip()
			reloadTimer:Reset()
			chargeTimer:Reset()
		end
	end)

	self.OnUpdate:Connect(function()
		if
			not chargeTimer.IsActive
			and not reloadTimer.IsActive
			and not actionTimer.IsActive
			and ItemUtilities.ShouldReload(self)
		then
			reloadTimer:Start()
			self.AnimationController:Play("Reload")
		end
	end)

	self.AnimationController:Get("Setup").MarkerSignal:Connect(function(name: string, params: string)
		if params == "" and name == "STOPPED" then
			self.AnimationController:Play("Draw")
		end
	end)

	self.AnimationController:Get("Draw").MarkerSignal:Connect(function(name: string, params: string)
		if name == "Pause" then -- Hold the fully drawn pose
			self.AnimationController:Get("Draw"):Pause()
		end
	end)

	chargeTimer.Ended:Connect(function(status: TimerStatus, duration: number)
		if status == "COMPLETED" then
			fire(self, duration)
		end
	end)

	reloadTimer.Ended:Connect(function(status: TimerStatus, duration: number)
		if status == "COMPLETED" then
			ItemUtilities.ReloadSingly(self)
		elseif status == "RESET" then
			self.AnimationController:Stop("Reload")
		end
	end)

	self.OnInput:Connect(function(inputInfo: InputInfo)
		if not self.IsActive then
			return
		end

		local input = inputInfo.Name

		if input == "MOUSE1" then
			if fireTimer.IsActive or reloadTimer.IsActive then
				return
			end

			if self.Values.Clip <= 0 then
				return
			end

			if inputInfo.State == "BEGIN" then
				if not chargeTimer.IsActive then
					self.AnimationController:Play("Setup")
					chargeTimer:Start()
				end
			elseif inputInfo.State == "END" and chargeTimer.IsActive then
				fire(self, chargeTimer:GetElapsedTime())
			end
		end

		if input == "MOUSE2" then
			if chargeTimer.IsActive then -- Undraw the bow
				self.AnimationController:Get("Draw"):Reverse()
				chargeTimer:Reset()
			end
		end
	end)

	return self
end

return {
	new = new,
}
