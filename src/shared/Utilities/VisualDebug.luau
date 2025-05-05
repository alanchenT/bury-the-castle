local DebugFolder = workspace:WaitForChild("Debug") :: Folder

local VisualDebug = {}

function VisualDebug.Box(cFrame: CFrame, size: Vector3): ()
	local visualizer = Instance.new("Part")
	visualizer.Size = size
	visualizer.CFrame = cFrame
	visualizer.Anchored = true
	visualizer.CanCollide = false
	visualizer.CanTouch = false
	visualizer.Transparency = 0.8
	visualizer.CastShadow = false
	visualizer.TopSurface = Enum.SurfaceType.Smooth
	visualizer.Parent = DebugFolder

	task.delay(10, function()
		visualizer:Destroy()
	end)
end

function VisualDebug.Sphere(position: Vector3, radius: number): ()
	local visualizer = Instance.new("Part")
	visualizer.Size = 2 * Vector3.new(radius, radius, radius)
	visualizer.Position = position
	visualizer.Shape = Enum.PartType.Ball
	visualizer.Anchored = true
	visualizer.CanCollide = false
	visualizer.CanTouch = false
	visualizer.Transparency = 0.8
	visualizer.CastShadow = false
	visualizer.TopSurface = Enum.SurfaceType.Smooth
	visualizer.Parent = DebugFolder

	task.delay(10, function()
		visualizer:Destroy()
	end)
end

return VisualDebug
