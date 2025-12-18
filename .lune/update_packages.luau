local process = require("@lune/process")

process.exec("wally", { "install" }, { stdio = "forward" })

-- TEMP TEMP TEMP because light is unfinished and I probably shouldn't be using it
local fs = require("@lune/fs")
fs.writeFile(
	"./Packages/_Index/hardlyardi_light@0.1.0-test-DONTUSE/light/default.project.json",
	[[{
  "name": "light",
  "tree": {
    "$path": "src"
  }
}]]
)

process.exec("rojo", {
	"sourcemap",
	"default.project.json",
	"--output",
	"sourcemap.json",
}, {
	stdio = "forward",
})

process.exec("wally-package-types", {
	"--sourcemap",
	"sourcemap.json",
	"Packages/",
}, {
	stdio = "forward",
})
