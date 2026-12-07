local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("ECOSYSTEM"):WaitForChild("Shared")
local Configuration = require(Shared.Catalogs.ConfigurationCatalog)
local Constants = require(Shared.Constants)
local RandomUtil = require(Shared.RandomUtil)
local EventBus = require(Shared.EventBus)
local SpatialHash = require(Shared.SpatialHash)
local Services = script.Parent.Services
local Runtime = require(script.Parent.Runtime)
local Generator = RandomUtil.Create(Configuration.Seed)
local Events = EventBus.new()
local Spatial = SpatialHash.new(Constants.World.CellSize)
local Dependencies = { Generator = Generator, Events = Events, Spatial = Spatial, Configuration = Configuration }
local function Load(Name)
    return require(Services:WaitForChild(Name))
end
Dependencies.Creatures = Load("CreatureService").new(Dependencies)
Dependencies.Climate = Load("ClimateService").new(Dependencies)
Dependencies.Resources = Load("ResourceService").new(Dependencies)
Dependencies.Resources:SetClimate(Dependencies.Climate)
Dependencies.Genetics = Load("GeneticsService").new(Dependencies)
Dependencies.Territories = Load("TerritoryService").new(Dependencies)
Dependencies.Population = Load("PopulationService").new(Dependencies)
Dependencies.Habitat = Load("HabitatService").new(Dependencies)
Dependencies.Migration = Load("MigrationService").new(Dependencies)
Dependencies.Social = Load("SocialService").new(Dependencies)
Dependencies.EnvironmentalPressure = Load("EnvironmentalPressureService").new(Dependencies)
Dependencies.Decisions = Load("DecisionService").new(Dependencies)
Dependencies.Steering = Load("SteeringService").new(Dependencies)
Dependencies.Movement = Load("MovementService").new(Dependencies)
Dependencies.Behavior = Load("BehaviorService").new(Dependencies)
Dependencies.Interactions = Load("InteractionService").new(Dependencies)
Dependencies.Reproduction = Load("ReproductionService").new(Dependencies)
Dependencies.Disease = Load("DiseaseService").new(Dependencies)
Dependencies.Lifecycle = Load("LifecycleService").new(Dependencies)
Dependencies.Networking = Load("NetworkingService").new(Dependencies)
local function RandomPosition(Radius)
    local Angle = Generator:NextNumber(0, math.pi * 2)
    local Distance = math.sqrt(Generator:NextNumber()) * Radius
    return Vector3.new(math.cos(Angle) * Distance, 0, math.sin(Angle) * Distance)
end
for Kind, Count in Configuration.ResourceCounts do
    for _ = 1, Count do Dependencies.Resources:Create(Kind, RandomPosition(Configuration.WorldRadius)) end
end
for Species, Count in Configuration.InitialPopulation do
    for _ = 1, Count do Dependencies.Creatures:Spawn(Species, RandomPosition(Constants.World.SpawnRadius)) end
end
local Simulation = Load("SimulationService").new(Dependencies)
Dependencies.Simulation = Simulation
if RunService:IsStudio() then
    local TestRunner = require(script.Parent.Tests.TestRunner)
    local Results = TestRunner.Run(Dependencies)
    print("ECOSYSTEM tests passed", Results.Passed, "assertions in", Results.Duration, "seconds")
end
Runtime.Set(Dependencies, Simulation)
Simulation:Start()
game:BindToClose(function()
    Simulation:Destroy()
    Dependencies.Creatures:Destroy()
    Dependencies.Resources:Destroy()
    Dependencies.Steering:Destroy()
    Events:Destroy()
    Spatial:Clear()
    Runtime.Clear()
end)
