--!nonstrict

local Types = require("@Types")
local Main = require("@UI/Main")
local Styles = require("@UI/Styles")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")

local create = Fluid.create
local source = Fluid.source
local effect = Fluid.effect
local spring = Fluid.spring

type Source<T> = Fluid.Source<T>
type UsedAs<T> = Fluid.UsedAs<T>

local BASE_ZINDEX = 2000000
local CONTAINER_ZINDEX = BASE_ZINDEX + 100
local CONTENTS_ZINDEX = CONTAINER_ZINDEX + 100

local function loadingAnimationDot(properties: {
	Size: UsedAs<UDim2>,
	ZIndex: UsedAs<number>?,
})
	local positionSpring = spring(function()
		return 1
	end, 10, 1)

	return create("Frame")({
		Size = properties.Size,
		BackgroundColor3 = Styles.Colors.DarkGray2,

		create("UICorner")({
			CornerRadius = UDim.new(1, 0),
		}),
	})
end

local function loadingAnimation(properties: {
	Size: UsedAs<UDim2>,
	Position: UsedAs<UDim2>?,
	ZIndex: UsedAs<number>?,
})
	return create("Frame")({
		Name = "LoadingPanel",
		Size = properties.Size,
		Position = properties.Position,
		BackgroundTransparency = 1,
		ZIndex = properties.ZIndex,
	})
end

return function()
	local isVisible = source(false)

	local setVisibleThread: thread? = nil

	effect(function()
		local yieldStatus = Main.ServerYieldStatus()

		if yieldStatus.IsYielding then
			local expectedTime = yieldStatus.ExpectedServerYieldTime
			if expectedTime == "Fast" then
				setVisibleThread = task.delay(0.5, function()
					if yieldStatus.IsYielding then
						isVisible(true) -- Show notification after a delay
					end
				end)
			elseif expectedTime == "Slow" then
				isVisible(true) -- Immediately show notification
			end
		else
			if setVisibleThread then
				task.cancel(setVisibleThread)
			end

			isVisible(false)
		end
	end)

	return create("Frame")({
		Name = "Vignette",
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 0.5,
		Visible = isVisible,
		ZIndex = BASE_ZINDEX,

		create("Frame")({
			Name = "Container",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = usePx(UDim2.fromOffset(400, 250)),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = Styles.Colors.Gray,
			ZIndex = CONTAINER_ZINDEX,

			create("UICorner")({
				CornerRadius = usePx(UDim.new(0, 35)),
			}),

			create("UIStroke")({
				Thickness = usePx(10),
				Color = Styles.Colors.DarkGray,
			}),

			create("UIPadding")({
				PaddingTop = usePx(UDim.new(0, 15)),
			}),

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = usePx(UDim.new(0, 10)),
			}),

			create("TextLabel")({
				Name = "Header",
				LayoutOrder = 1,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0.75, 0.25),
				ZIndex = CONTENTS_ZINDEX,

				FontFace = Styles.Fonts.NormalBold,
				Text = "Waiting for server...",
				TextSize = usePx(32),
				TextColor3 = Styles.Colors.White,

				create("UIStroke")({
					Thickness = usePx(4),
					Color = Styles.Colors.Black,
				}),
			}),

			create("TextLabel")({
				Name = "Message",
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(0.9, 0.45),
				ZIndex = CONTENTS_ZINDEX,

				FontFace = Styles.Fonts.NormalBold,
				Text = "MESSAGE FROM THE SERVER BLAH BLAH BLAH",
				TextSize = usePx(24),
				TextColor3 = Styles.Colors.White,
				TextWrapped = true,
			}),
		}),
	})
end
