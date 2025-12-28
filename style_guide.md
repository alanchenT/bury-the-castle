# Style Guide

## Casing
The way of the Rustacean is the way of the vocation
- `PascalCase` for types and Roblox game services (e.g., `ReplicatedStorage`)
- `SCREAMING_SNAKE_CASE` for constants
- `snake_case` for everything else

## File Format
From top to bottom,
1. Roblox game services
2. Module imports
3. Third-party package imports
4. Types
    - Place forwarded types before local ones (e.g., `type MyType = module.MyType`)
5. Constants
    - Place forwarded constants before local ones (e.g., `local NUMBER = constants.NUMBER`)
6. Mutable global variables
    - Place forwarded variables before local ones (e.g., `local x = module.x`)
7. Connections or bindings to Roblox signals (e.g., `RunService.PostSimulation`)
8. Run anything else needed to "initialize" the module
9. If applicable, OOP class definition and implementation
    - If not defined in an external `types.luau` file, the `Identity` type should be defined immediately after the metatable's declaration

## Type forwarding
Types do not have to be forwarded if they are used only to define another type.

```luau
local types = require("../types")

type MyType = types.Type<number> -- fine

local function foo(bar: types.Kind) end -- not fine
```