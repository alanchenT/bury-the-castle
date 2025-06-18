local projectileRaycastParams = RaycastParams.new()
projectileRaycastParams.CollisionGroup = "Projectile"

local nonSolidRaycastParams = RaycastParams.new()
nonSolidRaycastParams.CollisionGroup = "NonSolid"

return {
	ProjectileRaycast = projectileRaycastParams,
	NonSolidRaycast = nonSolidRaycastParams,

	DefaultOverlap = OverlapParams.new(),
	DefaultRaycast = RaycastParams.new(),
}
