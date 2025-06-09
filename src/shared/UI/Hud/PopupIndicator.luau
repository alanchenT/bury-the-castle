local Client = require("@Core/Simulation/Client")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")
local Globals = require("@Shared/Globals")

local Vide = require("@Packages/vide")
local create, source, derive, root = Vide.create, Vide.source, Vide.derive, Vide.root

type Source<T> = Vide.Source<T>

type Properties = {
	Entity: any,
}

return function(properties: Properties) end
