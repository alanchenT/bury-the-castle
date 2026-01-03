local styles = require("@ui/styles")
local item_schema = require("@entities/characters/items")
local projectile_schema = require("@entities/projectiles")
local throwable_projectile = require("@entities/characters/items/impl/throwable_projectile")
local local_character = require("@client/local_character")
local character_types = require("@entities/characters/types")

local model_viewport = require("@ui/components/model_viewport")
local progress_bar = require("@ui/components/progress_bar")

local fluid = require("@pkg/fluid")
local use_px = require("@ui/use_px")
local create = fluid.create
local source = fluid.source
local effect = fluid.effect
local derive = fluid.derive
local interval = fluid.interval

type InventorySlot = character_types.InventorySlot
type ThrowableProjectile = throwable_projectile.Identity
type ThrowableProjectileDefinition = throwable_projectile.ThrowableProjectileDefinition
type Source<T> = fluid.Source<T>

local TEXT_LABEL_ZINDEX = 10

local function throwable_projectile_slot(properties: {
	size: UDim2?,
	layout_order: number,
	inventory_slot: () -> InventorySlot,
})
	local item_model_source = source(nil) :: Source<Model>
	local is_visible = source(true)

	local item_count = source(0)
	local slot_input = source("")
	local percentage_restored = source(0)

	local get_item_count_text = derive(function()
		return tostring(item_count())
	end)

	local get_camera_view_offset = derive(function()
		local model = item_model_source()
		return Vector3.new(0, 0, model:GetExtentsSize().Z + 1.5)
	end)

	local get_item_name = derive(function()
		return properties.inventory_slot().name
	end)

	effect(function()
		local item = properties.inventory_slot().item :: ThrowableProjectile
		local item_definition = item_schema.definitions[item.name] :: ThrowableProjectileDefinition?

		if not item_definition then
			is_visible(false)
			return
		end

		is_visible(true)

		local projectile_name = item_definition.projectile_name
		-- TODO: Show a different model depending on our team
		local item_model = projectile_schema.models[projectile_name].default
		item_model_source(item_model:Clone())
	end)

	interval(function()
		local character = local_character()

		local slot = character.inventory[properties.inventory_slot().name]
		if not slot then
			return nil
		end

		slot_input(string.upper(slot.input))

		local item = slot.item :: ThrowableProjectile?
		if not item then
			is_visible(false)
			return nil
		end

		item_count(item.count)

		local restore_timer = item.restore_timer
		if restore_timer.is_active then
			percentage_restored(math.clamp(restore_timer:progress_ratio(), 0, 1))
		else
			percentage_restored(1)
		end

		return nil
	end)

	return create("Frame")({
		Name = get_item_name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.size or use_px(UDim2.fromOffset(75, 75)),
		LayoutOrder = properties.layout_order,
		BackgroundColor3 = styles.colors.light_gray,
		BackgroundTransparency = 1,
		Visible = is_visible,

		create("UIStroke")({
			Thickness = use_px(8),
			Color = styles.colors.dark_gray,
		}),

		create("UICorner")({
			CornerRadius = use_px(UDim.new(0, 10)),
		}),

		progress_bar({
			progress = percentage_restored,
			background_color_3 = styles.colors.white,
			background_transparency = 0.5,
			type = "vertical",

			bar_properties = {
				create("UICorner")({
					CornerRadius = use_px(UDim.new(0, 10)),
				}),
			},
		}),

		-- Item count text label
		create("TextLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(1, 0.9),
			Size = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = TEXT_LABEL_ZINDEX,

			Text = get_item_count_text,

			FontFace = styles.fonts.gotham_bold,
			TextScaled = true,
			TextColor3 = styles.colors.white,

			create("UIStroke")({
				Thickness = use_px(4),
			}),
		}),

		-- Input label
		create("TextLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0, 0.1),
			Size = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 0,
			BackgroundColor3 = styles.colors.light_gray,
			ZIndex = TEXT_LABEL_ZINDEX,

			Text = slot_input,

			FontFace = styles.fonts.gotham_bold,
			TextScaled = true,
			TextColor3 = styles.colors.white,

			create("UIStroke")({
				Thickness = use_px(4),
			}),

			create("UICorner")({
				CornerRadius = UDim.new(0.75, 0),
			}),

			create("UIPadding")({
				PaddingBottom = UDim.new(0.1, 0),
				PaddingLeft = UDim.new(0.1, 0),
				PaddingRight = UDim.new(0.1, 0),
				PaddingTop = UDim.new(0.1, 0),
			}),
		}),

		model_viewport({
			model = item_model_source,
			view_offset = get_camera_view_offset,
			background_transparency = 0.6,
			background_color_3 = styles.colors.light_gray,
		}),
	})
end

return throwable_projectile_slot
