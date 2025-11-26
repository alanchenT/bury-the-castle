local DebugFolder = workspace:WaitForChild("Debug") :: Folder

local DEFAULT_CLEANUP_TIME = 10

local VisualDebug = {}

function VisualDebug.Box(cFrame: CFrame, size: Vector3, cleanupTime: number?): ()
	local visualizer = Instance.new("Part")
	visualizer.Size = size
	visualizer.CFrame = cFrame
	visualizer.Anchored = true
	visualizer.CanCollide = false
	visualizer.CanQuery = false
	visualizer.CanTouch = false
	visualizer.Transparency = 0.8
	visualizer.CastShadow = false
	visualizer.TopSurface = Enum.SurfaceType.Smooth
	visualizer.Parent = DebugFolder

	task.delay(cleanupTime or DEFAULT_CLEANUP_TIME, function()
		visualizer:Destroy()
	end)
end

function VisualDebug.Sphere(position: Vector3, radius: number, cleanupTime: number?): ()
	local visualizer = Instance.new("Part")
	visualizer.Size = 2 * Vector3.new(radius, radius, radius)
	visualizer.Position = position
	visualizer.Anchored = true
	visualizer.CanCollide = false
	visualizer.CanQuery = false
	visualizer.CanTouch = false
	visualizer.Transparency = 0.8
	visualizer.CastShadow = false
	visualizer.TopSurface = Enum.SurfaceType.Smooth
	visualizer.Shape = Enum.PartType.Ball
	visualizer.Parent = DebugFolder

	task.delay(cleanupTime or DEFAULT_CLEANUP_TIME, function()
		visualizer:Destroy()
	end)
end

function VisualDebug.CFrame(cFrame: CFrame, cleanupTime: number?): ()
	local visualizer = Instance.new("Part")
	visualizer.Size = Vector3.new(1, 1, 6)
	visualizer.CFrame = cFrame
	visualizer.Anchored = true
	visualizer.CanCollide = false
	visualizer.CanQuery = false
	visualizer.CanTouch = false
	visualizer.Transparency = 0.5
	visualizer.CastShadow = false
	visualizer.TopSurface = Enum.SurfaceType.Smooth
	visualizer.FrontSurface = Enum.SurfaceType.Glue
	visualizer.Parent = DebugFolder

	task.delay(cleanupTime or DEFAULT_CLEANUP_TIME, function()
		visualizer:Destroy()
	end)
end

return VisualDebug
