local process = require("@lune/process")
local task = require("@lune/task")

-- This is fine as is
task.spawn(function()
	process.exec("rojo", {
		"sourcemap",
		"default.project.json",
		"--output",
		"sourcemap.json",
		"--watch",
		"--include-non-scripts",
	}, {
		stdio = "forward",
	})
end)

-- Replace with default.project.json when darklua is gone
task.spawn(function()
	process.exec("rojo", { "serve", "build.project.json" }, { stdio = "forward" })
end)

-- Remove when darklua is gone
task.spawn(function()
	process.exec(
		"darklua",
		{ "process", "--config", ".darklua.json", "--watch", "src/", "build/" },
		{ stdio = "forward" }
	)
end)
