local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local RandomUtil = require(Shared.RandomUtil)
local Enums = require(Shared.Enums)
local Types = require(Shared.Types)
local Constants = require(Shared.Constants)
type CreatureState = Types.CreatureState
local CreatureService = {}
CreatureService.__index = CreatureService
function CreatureService.new(Dependencies)
    local self = setmetatable({}, CreatureService)
    self.Generator = Dependencies.Generator
    self.Events = Dependencies.Events
    self.Creatures = {}
    self.NextId = 0
    self.WorldFolder = Workspace:FindFirstChild("EcosystemWorld") or Instance.new("Folder")
    self.WorldFolder.Name = "EcosystemWorld"
    self.WorldFolder.Parent = Workspace
    self.CreatureFolder = self.WorldFolder:FindFirstChild("Creatures") or Instance.new("Folder")
    self.CreatureFolder.Name = "Creatures"
    self.CreatureFolder.Parent = self.WorldFolder
    return self
end
function CreatureService:_Genetics()
    return {
        Speed = RandomUtil.Range(self.Generator, 0.88, 1.12),
        Size = RandomUtil.Range(self.Generator, 0.9, 1.1),
        Metabolism = RandomUtil.Range(self.Generator, 0.9, 1.1),
        Resilience = RandomUtil.Range(self.Generator, 0.88, 1.12),
        Awareness = RandomUtil.Range(self.Generator, 0.88, 1.12),
        Fertility = RandomUtil.Range(self.Generator, 0.85, 1.15),
    }
end
function CreatureService:_CreateModel(Id, Species, Position, Definition)
    local Model = Instance.new("Model")
    Model.Name = Species .. "_" .. tostring(Id)
    local Root = Instance.new("Part")
    Root.Name = "Root"
    Root.Shape = Enum.PartType.Ball
    Root.Size = Vector3.new(2.2, 2.2, 3.2) * Definition.BaseHealth / 100
    Root.Position = Position + Vector3.new(0, Root.Size.Y * 0.5, 0)
    Root.Anchored = true
    Root.CanCollide = false
    Root.Material = Enum.Material.SmoothPlastic
    local Colors = { Grazer = Color3.fromRGB(151, 126, 91), Stalker = Color3.fromRGB(91, 112, 83), Ravager = Color3.fromRGB(93, 79, 75), Forager = Color3.fromRGB(188, 153, 91) }
    Root.Color = Colors[Species] or Color3.fromRGB(130, 130, 130)
    Root.Parent = Model
    Model.PrimaryPart = Root
    Model:SetAttribute("CreatureId", Id)
    Model:SetAttribute("Species", Species)
    Model.Parent = self.CreatureFolder
    return Model
end
function CreatureService:Spawn(Species: string, Position: Vector3, Parents: {number}?): CreatureState?
    local Definition = SpeciesCatalog[Species]
    if not Definition or self:Count() >= Constants.World.MaximumCreatures then return nil end
    self.NextId += 1
    local Id = self.NextId
    local Genetics = self:_Genetics()
    local Model = self:_CreateModel(Id, Species, Position, Definition)
    Model.PrimaryPart.Size = Model.PrimaryPart.Size * Genetics.Size
    local Creature = {
        Id = Id,
        Guid = HttpService:GenerateGUID(false),
        Species = Species,
        Position = Position,
        Velocity = Vector3.zero,
        Health = Definition.BaseHealth * Genetics.Size,
        MaximumHealth = Definition.BaseHealth * Genetics.Size,
        Energy = 82,
        Age = 0,
        Hunger = self.Generator:NextNumber(5, 24),
        Thirst = self.Generator:NextNumber(5, 22),
        State = "Idle",
        TargetId = nil,
        TargetPosition = nil,
        Genetics = Genetics,
        TerritoryId = nil,
        Parents = Parents or {},
        LastReproduced = -10000,
        Stress = 0,
        Alive = true,
        Model = Model,
        LastDecision = 0,
        LastInteraction = 0,
        SocialBond = {},
        BirthTime = os.clock(),
        ReproductionCount = 0,
    }
    self.Creatures[Id] = Creature
    self.Events:Publish(Enums.Event.CreatureBorn, Creature)
    return Creature
end
function CreatureService:Get(Id: number)
    return self.Creatures[Id]
end
function CreatureService:GetAll()
    return self.Creatures
end
function CreatureService:Remove(Id: number, Cause: string)
    local Creature = self.Creatures[Id]
    if not Creature then return false end
    Creature.Alive = false
    if Creature.Model then Creature.Model:Destroy() end
    self.Creatures[Id] = nil
    self.Events:Publish(Enums.Event.CreatureDied, Creature, Cause)
    return true
end
function CreatureService:Count(Species: string?): number
    local Count = 0
    for _, Creature in self.Creatures do
        if not Species or Creature.Species == Species then Count += 1 end
    end
    return Count
end
function CreatureService:Destroy()
    for Id in self.Creatures do self:Remove(Id, "Shutdown") end
end
return CreatureService
