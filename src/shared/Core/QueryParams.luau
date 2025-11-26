local projectileRaycastParams = RaycastParams.new()
projectileRaycastParams.CollisionGroup = "Projectile"

local projectileOverlapParams = OverlapParams.new()
projectileOverlapParams.CollisionGroup = "Projectile"

local nonSolidRaycastParams = RaycastParams.new()
nonSolidRaycastParams.CollisionGroup = "NonSolid"

return {
	ProjectileRaycast = projectileRaycastParams,
	ProjectileOverlap = projectileOverlapParams,

	NonSolidRaycast = nonSolidRaycastParams,

	DefaultOverlap = OverlapParams.new(),
	DefaultRaycast = RaycastParams.new(),
}
