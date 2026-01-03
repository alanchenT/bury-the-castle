local engine = require("@engine")
local dt = engine.dt
local item = require("../item")
local throwable_projectile = require("./throwable_projectile")
local primer_charge_projectile = require("@entities/projectiles/impl/primer_charge")

type PrimerCharge = primer_charge_projectile.Identity
type PrimerChargeDefinition = primer_charge_projectile.PrimerChargeDefinition

local primer_charge = {
	class_name = "item_primer_charge",

	is_a = {
		throwable_projectile = true,
	},

	data_table = dt.extend(
		throwable_projectile.data_table,
		dt.new({
			fuse_setting = dt.u8,
		})
	),

	prediction_table = {
		count = true,
		restore_field = throwable_projectile.prediction_table.restore_field,
		fuse_setting = true,
	},
}
primer_charge.__index = primer_charge

export type Identity = throwable_projectile.Identity & {
	fuse_setting: number,
}

function primer_charge.new(): Identity
	local self = engine.set_class(throwable_projectile.new(), primer_charge) :: Identity
	self.fuse_setting = 1

	self.on_input:connect(function(event)
		if not self.is_active then
			return
		end

		if event.state ~= "pressed" then
			return
		end

		local slot = item.get_slot(self)
		if not slot then
			return
		end

		local definition = throwable_projectile.projectile_definition(self) :: PrimerChargeDefinition

		-- Cycle settings
		if slot.input == event.name then
			local new_setting = self.fuse_setting + 1

			if new_setting > #definition.fuse_settings then
				new_setting = 1
			end

			self.fuse_setting = new_setting
		end
	end)

	self.create_projectile_callback = function(projectile)
		projectile = projectile :: PrimerCharge
		projectile.fuse_setting = self.fuse_setting
	end

	return self
end

primer_charge.init = throwable_projectile.init
primer_charge.update = throwable_projectile.update
primer_charge.client_update = throwable_projectile.client_update
primer_charge.destroy = throwable_projectile.destroy

return primer_charge
