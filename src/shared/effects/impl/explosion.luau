local engine = require("@engine")
local dt = engine.dt
local schema = require("../../effects")
local effect = require("../effect")

local explosion = {
	class_name = "effect_explosion",

	data_table = dt.new({
		asset = schema.effect_asset_field,
		cframe = dt.cframe,
		scale = dt.f16,
	}),
}
explosion.__index = explosion

export type Identity = setmetatable<{
	asset: string,
	cframe: CFrame,
	scale: number,
}, typeof(explosion)>

function explosion.new(): Identity
	local self = {
		asset = "",
		cframe = CFrame.identity,
		scale = 1,
	}
	setmetatable(self, explosion)

	return self
end

function explosion.init(self: Identity)
	local instances = schema.assets[self.asset]
	assert(instances.root, "Explosion assets should have a root component")

	local clone = instances.root:Clone() :: BasePart
	clone:PivotTo(self.cframe)
	clone.Parent = workspace

	if self.scale ~= 1 then
		effect.scale_particle_emitters(clone, self.scale)
	end

	effect.enable_all(clone)

	task.delay(10, function()
		clone:Destroy()
	end)
end

return explosion
