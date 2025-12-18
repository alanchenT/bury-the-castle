local process = require("@lune/process")

process.exec("rojo", { "sourcemap", "default.project.json", "--output", "sourcemap.json" }, { stdio = "forward" })

process.exec("darklua", { "process", "--config", ".darklua.json", "src/", "build/" }, { stdio = "forward" })

process.exec("rojo", { "build", "build.project.json", "--output", "bury-the-castle.rbxl" }, { stdio = "forward" })

-- Remove everything above and uncomment this when darklua is gone
-- process.exec("rojo", { "build", "--output", "bury-the-castle.rbxl" }, { stdio = "forward" })
