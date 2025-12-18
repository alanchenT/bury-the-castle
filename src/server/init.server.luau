require("@entities")

local engine = require("@engine")

local bomb = require("@entities/projectiles/impl/bomb")
local projectile = require("@entities/projectiles/projectile")

local new_bomb = projectile.new()
new_bomb.name = "bomb"
new_bomb.cframe = CFrame.new(0, 50, 0)

task.wait(1)
engine.insert(new_bomb)
