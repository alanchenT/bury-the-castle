local entity_metadata = require("@engine/entity_metadata")

entity_metadata.register_descendants(script.Parent.entities)
entity_metadata.register_descendants(script.Parent.effects)

return nil
