local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local Catalog = require(Shared.Catalogs.ResourceCatalog)
local Constants = require(Shared.Constants)
local Cleanup = require(Shared.Cleanup)
local ResourceService = {}
ResourceService.__index = ResourceService
function ResourceService.new(Dependencies)
    local self = setmetatable({}, ResourceService)
    self.Generator = Dependencies.Generator
    self.Events = Dependencies.Events
    self.Climate = nil
    self.Resources = {}
    self.NextId = 0
    self.ResourceCount = 0
    self.Cleanup = Cleanup.new()
    self.Cleanup:Add(self.Events:Subscribe("CreatureDied", function(Creature, Cause)
        if Cause ~= "Shutdown" then self:Create("Carrion", Creature.Position, 8 + Creature.MaximumHealth * 0.14) end
    end))
    self.Folder = Workspace.EcosystemWorld:FindFirstChild("Resources") or Instance.new("Folder")
    self.Folder.Name = "Resources"
    self.Folder.Parent = Workspace.EcosystemWorld
    return self
end
function ResourceService:SetClimate(Climate)
    self.Climate = Climate
end
function ResourceService:Create(Kind: string, Position: Vector3, Amount: number?)
    local Definition = Catalog[Kind]
    if not Definition or self.ResourceCount >= Constants.World.MaximumResources then return nil end
    self.NextId += 1
    local Id = self.NextId
    local Part = Instance.new("Part")
    Part.Name = Kind .. "Node_" .. tostring(Id)
    Part.Anchored = true
    Part.CanCollide = false
    Part.Size = Vector3.new(2.4, 0.7, 2.4)
    Part.Position = Position + Vector3.new(0, 0.35, 0)
    Part.Material = Kind == "Water" and Enum.Material.Glass or Enum.Material.Grass
    local Colors = { Vegetation = Color3.fromRGB(76, 139, 65), Water = Color3.fromRGB(63, 143, 190), Fruit = Color3.fromRGB(183, 74, 54), Carrion = Color3.fromRGB(107, 81, 69), Mineral = Color3.fromRGB(148, 144, 132) }
    Part.Color = Colors[Kind] or Color3.new(1, 1, 1)
    Part.Parent = self.Folder
    local Resource = { Id = Id, Kind = Kind, Position = Position, Amount = Amount or Definition.Capacity * self.Generator:NextNumber(0.55, 1), Capacity = Definition.Capacity, Regeneration = Definition.Regeneration, Quality = Definition.Quality, FoodValue = Definition.FoodValue, Part = Part, LastConsumed = os.clock(), DepletionPublished = false }
    self.Resources[Id] = Resource
    self.ResourceCount += 1
    self:_UpdateVisual(Resource)
    return Resource
end
function ResourceService:_UpdateVisual(Resource)
    if not Resource.Part then return end
    local Ratio = math.clamp(Resource.Amount / Resource.Capacity, 0, 1)
    Resource.Part.Transparency = 0.12 + (1 - Ratio) * 0.68
    Resource.Part.Size = Vector3.new(1.2 + Ratio, 0.25 + Ratio * 0.9, 1.2 + Ratio)
    Resource.Part:SetAttribute("Amount", math.floor(Resource.Amount * 10) / 10)
    Resource.Part:SetAttribute("ResourceKind", Resource.Kind)
end
function ResourceService:FindNearest(Position: Vector3, Kinds: {string}, MaximumDistance: number)
    local Best, BestDistance = nil, MaximumDistance * MaximumDistance
    for _, Resource in self.Resources do
        if Resource.Amount > Constants.Resource.MinimumAmount and table.find(Kinds, Resource.Kind) then
            local Difference = Resource.Position - Position
            local Distance = Difference:Dot(Difference)
            if Distance < BestDistance then Best, BestDistance = Resource, Distance end
        end
    end
    return Best, math.sqrt(BestDistance)
end
function ResourceService:Get(ResourceId: number)
    return self.Resources[ResourceId]
end
function ResourceService:Remove(ResourceId: number, Cause: string)
    local Resource = self.Resources[ResourceId]
    if not Resource then return false end
    if Resource.Part then Resource.Part:Destroy() end
    self.Resources[ResourceId] = nil
    self.ResourceCount -= 1
    self.Events:Publish("ResourceRemoved", Resource, Cause)
    return true
end
function ResourceService:Consume(ResourceId: number, Requested: number)
    local Resource = self.Resources[ResourceId]
    if not Resource or Requested <= 0 then return 0 end
    local Taken = math.min(Resource.Amount, Requested)
    Resource.Amount -= Taken
    Resource.LastConsumed = os.clock()
    self:_UpdateVisual(Resource)
    if Resource.Amount <= Resource.Capacity * Constants.Resource.DepletionEventThreshold and not Resource.DepletionPublished then
        Resource.DepletionPublished = true
        self.Events:Publish("ResourceDepleted", Resource)
    elseif Resource.Amount > Resource.Capacity * Constants.Resource.DepletionEventThreshold then
        Resource.DepletionPublished = false
    end
    return Taken * Resource.Quality * (Resource.FoodValue / 24)
end
function ResourceService:Step(DeltaTime: number, ClimateState)
    ClimateState = ClimateState or (self.Climate and self.Climate.Current) or { Humidity = 0.5, Rainfall = 0.5, ResourceMultiplier = 1 }
    for Id, Resource in self.Resources do
        local Definition = Catalog[Resource.Kind]
        if Resource.Regeneration > 0 and Resource.Amount < Resource.Capacity then
            local Moisture = 0.45 + ClimateState.Humidity * Definition.MoistureFactor
            local Seasonal = ClimateState.ResourceMultiplier or 1
            local Rain = 0.5 + ClimateState.Rainfall * Definition.SeasonalFactor
            local Growth = Resource.Regeneration * Moisture * Seasonal * Rain * DeltaTime
            Resource.Amount = math.min(Resource.Capacity, Resource.Amount + Growth)
            if Resource.Amount > Resource.Capacity * Constants.Resource.DepletionEventThreshold then Resource.DepletionPublished = false end
            self:_UpdateVisual(Resource)
        elseif Resource.Kind == "Carrion" and os.clock() - Resource.LastConsumed > 95 then
            Resource.Amount = math.max(0, Resource.Amount - DeltaTime * 0.18)
            self:_UpdateVisual(Resource)
        end
        if Resource.Amount <= 0.01 and Resource.Kind == "Carrion" then self:Remove(Id, "Decay") end
    end
end
function ResourceService:Destroy()
    self.Cleanup:Destroy()
    for _, Resource in self.Resources do if Resource.Part then Resource.Part:Destroy() end end
    table.clear(self.Resources)
    self.ResourceCount = 0
end
return ResourceService
