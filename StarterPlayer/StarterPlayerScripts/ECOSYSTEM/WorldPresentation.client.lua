local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RemoteFolder = ReplicatedStorage:WaitForChild("EcosystemRemotes")
local StateEvent = RemoteFolder:WaitForChild("WorldState")
local World = Workspace:WaitForChild("EcosystemWorld")
local Creatures = World:WaitForChild("Creatures")
local StateCache = {}
local VisualCache = {}
local ClimateState = nil
local Elapsed = 0
local Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
if not Atmosphere then
    Atmosphere = Instance.new("Atmosphere")
    Atmosphere.Density = 0.24
    Atmosphere.Offset = 0.08
    Atmosphere.Parent = Lighting
end
local Bloom = Lighting:FindFirstChild("EcosystemBloom") or Instance.new("BloomEffect")
Bloom.Name = "EcosystemBloom"
Bloom.Intensity = 0.12
Bloom.Size = 18
Bloom.Threshold = 1.8
Bloom.Parent = Lighting
local function GetVisual(Model)
    local Visual = VisualCache[Model]
    if Visual then return Visual end
    local Root = Model.PrimaryPart
    if not Root then return nil end
    local Highlight = Instance.new("Highlight")
    Highlight.Name = "SpeciesOutline"
    Highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    Highlight.FillTransparency = 1
    Highlight.OutlineTransparency = 0.72
    Highlight.OutlineColor = Root.Color:Lerp(Color3.new(1, 1, 1), 0.2)
    Highlight.Parent = Model
    local Attachment = Instance.new("Attachment")
    Attachment.Name = "AmbientAttachment"
    Attachment.Parent = Root
    local Particles = Instance.new("ParticleEmitter")
    Particles.Name = "AmbientDust"
    Particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    Particles.Rate = 0.8
    Particles.Lifetime = NumberRange.new(0.4, 0.9)
    Particles.Speed = NumberRange.new(0.15, 0.45)
    Particles.SpreadAngle = Vector2.new(180, 180)
    Particles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(1, 0) })
    Particles.Transparency = NumberSequence.new(0.72)
    Particles.Parent = Attachment
    Visual = { Highlight = Highlight, Attachment = Attachment, Particles = Particles, Phase = math.random() * math.pi * 2, BaseSize = Root.Size }
    VisualCache[Model] = Visual
    return Visual
end
StateEvent.OnClientEvent:Connect(function(Kind, First, Second)
    if Kind == "Creatures" then
        for _, Entry in First do StateCache[Entry.Id] = Entry end
    elseif Kind == "Environment" then
        ClimateState = First
    end
end)
RunService.RenderStepped:Connect(function(DeltaTime)
    Elapsed += DeltaTime
    for _, Model in Creatures:GetChildren() do
        local Root = Model.PrimaryPart
        if Root then
            local Visual = GetVisual(Model)
            if Visual then
                local State = StateCache[Model:GetAttribute("CreatureId")]
                local Stress = State and (1 - State.Health / 180) or 0
                Visual.Highlight.OutlineTransparency = 0.8 - math.clamp(Stress, 0, 0.5) * 0.45
                Visual.Particles.Rate = State and State.State == "Rest" and 0 or 0.8
                local Pulse = math.sin(Elapsed * 1.7 + Visual.Phase) * 0.035
                Root.Size = Visual.BaseSize * (1 + Pulse)
            end
        end
    end
    for Model, Visual in VisualCache do
        if not Model.Parent then
            local CreatureId = Model:GetAttribute("CreatureId")
            if CreatureId then StateCache[CreatureId] = nil end
            Visual.Highlight:Destroy()
            Visual.Attachment:Destroy()
            VisualCache[Model] = nil
        end
    end
    if ClimateState then
        local Temperature = ClimateState.Temperature or 17
        Atmosphere.Color = Temperature < 4 and Color3.fromRGB(190, 210, 230) or Temperature > 27 and Color3.fromRGB(255, 222, 184) or Color3.fromRGB(199, 218, 207)
        Atmosphere.Haze = ClimateState.Rainfall * 1.2
        Lighting.Brightness = 2.1 - math.clamp(ClimateState.Rainfall, 0, 1) * 0.3
    end
end)
