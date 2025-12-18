local engine = require("@engine")
local dt = engine.dt
local projectile = require("../projectile")

local charm = require("@pkg/charm")
local atom = charm.atom

type Projectile = projectile.Identity
type PlayerId = engine.PlayerId
type Atom<T> = charm.Atom<T>
type WorldModel = engine.WorldModel

local bomb = {
	class_name = "bomb",
	data_table = dt.extend(
		projectile.data_table,
		dt.new({
			fuse = dt.f32,
			is_fuse_active = dt.atom(dt.bool),
		})
	),
}
bomb.__index = bomb

export type Bomb = setmetatable<{
	fuse: number,
}, typeof(bomb)>

function bomb.new(): Bomb
	local proj = projectile.new()

	local self = setmetatable({
		fuse = 10,
	}, bomb)

	return self
end

function bomb.init(self: Bomb) end

function bomb.update(self: Bomb)
	self.fuse = math.max(0, self.fuse - engine.constants.DELTA_TIME)

	if self.fuse == 0 then
	end
end

function bomb.explode(self: Bomb) end

return bomb
