local engine = require("@engine")
local dt = engine.dt
local projectile = require("../projectile")
local explosion = require("@effects/impl/explosion")

local charm = require("@pkg/charm")
local atom = charm.atom

type Projectile = projectile.Identity
type ProjectileDefinition = projectile.ProjectileDefinition
type PlayerId = engine.PlayerId
type Atom<T> = charm.Atom<T>
type WorldModel = engine.WorldModel

export type BombDefinition = ProjectileDefinition & {
	fuse: number,
}

local bomb = {
	class_name = "bomb",

	is_a = {
		projectile = true,
	},

	data_table = dt.extend(
		projectile.data_table,
		dt.new({
			fuse = dt.f32,
			is_fuse_active = dt.atom(dt.bool),
		})
	),
}
bomb.__index = bomb

export type Bomb = setmetatable<
	Projectile & {
		--- A negative fuse is essentially an infinite fuse
		fuse: number,
		is_fuse_active: Atom<boolean>,
	},
	typeof(bomb)
>

function bomb.new(): Bomb
	local self = projectile.new() :: Bomb
	self.fuse = -1
	self.is_fuse_active = atom(false)

	setmetatable(self, bomb)

	return self
end

function bomb.init(self: Bomb)
	projectile.init(self)

	if engine.IS_SERVER then
		local definition = projectile.definition(self) :: BombDefinition
		self.fuse = definition.fuse

		self.touched:connect(function(part: BasePart)
			self:on_touched(part)
		end)
	end

	if engine.IS_CLIENT then
	end
end

function bomb.update(self: Bomb)
	if self.scheduled_for_cleanup() == true then
		engine.destroy(self)
	end

	projectile.update(self)

	if self.is_fuse_active() and self.fuse >= 0 then
		self.fuse = math.max(0, self.fuse - engine.constants.DELTA_TIME)
	end

	if self.fuse == 0 and self.scheduled_for_cleanup() == false then
		self.scheduled_for_cleanup(true)
		self:explode()
	end
end

function bomb.client_update(self: Bomb)
	projectile.client_update(self)
end

function bomb.explode(self: Bomb)
	if engine.IS_SERVER then
		local effect = explosion.new()
		effect.asset = "explosions/default"
		effect.cframe = self.cframe

		engine.effects.create(effect)
	end
end

function bomb.on_touched(self: Bomb, part: BasePart)
	-- If we hit geometry, light the fuse
	if not self.is_fuse_active() then
		self.is_fuse_active(true)
	end
end

function bomb.destroy(self: Bomb)
	projectile.destroy(self)
end

return bomb
