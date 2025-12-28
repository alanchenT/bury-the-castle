local run_context = require("@shared/run_context")

local effects = {}

if run_context.IS_SERVER then
	local server = require("@self/server")

	effects.create = server.create
else
	local client = require("@self/client")

	effects.create = client.create
end

return effects
