local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local Validation = require(Shared.Validation)
local BehaviorCatalog = require(Shared.Catalogs.BehaviorCatalog)
local SpatialHash = require(Shared.SpatialHash)
local EventBus = require(Shared.EventBus)
local IntegrationTests = {}
function IntegrationTests.Run(Dependencies)
    local Assertions = 0
    local function Check(Condition, Message)
        Assertions += 1
        assert(Condition, Message)
    end
    local Spatial = SpatialHash.new(24)
    local First = { Id = 1 }
    local Second = { Id = 2 }
    Spatial:Insert(1, Vector3.new(0, 0, 0), First)
    Spatial:Insert(2, Vector3.new(20, 0, 0), Second)
    Check(#Spatial:Query(Vector3.zero, 25) == 2, "Spatial query missed a nearby entry")
    Spatial:Remove(1)
    Check(#Spatial:Query(Vector3.zero, 25) == 1, "Spatial removal failed")
    local Bus = EventBus.new()
    local Received = 0
    local Connection = Bus:Subscribe("Test", function(Value) Received += Value end)
    Bus:Publish("Test", 3)
    task.wait()
    Check(Received == 3, "Event bus did not deliver payload")
    Connection:Disconnect()
    Bus:Destroy()
    Spatial:Clear()
    local Creatures = Dependencies.Creatures
    local Before = Creatures:Count("Grazer")
    local Spawned = Creatures:Spawn("Grazer", Vector3.new(0, 0, 0))
    Check(Spawned ~= nil, "Creature spawn failed")
    Check(Creatures:Count("Grazer") == Before + 1, "Creature count did not update")
    local Climate = Dependencies.Climate:Step(1)
    Check(Climate.Temperature >= -12 and Climate.Temperature <= 38, "Climate escaped valid range")
    local TestPosition = Vector3.new(5000, 0, 5000)
    local Water = Dependencies.Resources:Create("Water", TestPosition, 30)
    local NearestWater = Dependencies.Resources:FindNearest(TestPosition, { "Water" }, 12)
    Check(NearestWater ~= nil and NearestWater.Id == Water.Id, "Resource selection returned the wrong node")
    local PreviousAmount = Water.Amount
    Dependencies.Resources:Consume(Water.Id, 3)
    Check(Water.Amount < PreviousAmount, "Resource consumption did not reduce stock")
    Check(Dependencies.Resources:Remove(Water.Id, "Test"), "Resource removal failed")
    Check(Dependencies.Resources:Get(Water.Id) == nil, "Removed resource remained registered")
    Dependencies.Territories:Step(15)
    local Territory = Dependencies.Territories:GetFor("Grazer")
    Check(Territory ~= nil, "Territory calculation did not produce a Grazer territory")
    Check(Territory.Radius >= 42 and Territory.Radius <= 210, "Territory radius escaped configured bounds")
    Check(not Dependencies.Reproduction:_CanReproduce(Spawned, SpeciesCatalog.Grazer), "An immature creature passed reproduction eligibility")
    local Affected = Dependencies.Disease:SeedOutbreak("Grazer", Spawned.Position, 10, 0.8)
    Check(Affected >= 1 and Spawned.Infection >= 0.8, "Disease outbreak did not initialize infection")
    Check(Dependencies.Disease:GetPrevalence("Grazer") > 0, "Disease prevalence did not include infected creatures")
    Check(not Validation.IsBounded("12", 1, 100), "Validation accepted a numeric string")
    Check(Dependencies.Networking.InspectFunction.OnServerInvoke(nil, -1) == nil, "Networking accepted an invalid creature identifier")
    Dependencies.Spatial:Clear()
    for Id, Creature in Creatures:GetAll() do Dependencies.Spatial:Insert(Id, Creature.Position, Creature) end
    local Decision = Dependencies.Decisions:Evaluate(Spawned)
    Check(BehaviorCatalog[Decision.Behavior] ~= nil, "Behavior selection returned an unknown behavior")
    Check(Validation.IsVector3(Spawned.Position), "Creature position failed vector validation")
    for _, Creature in Creatures:GetAll() do
        Check(Validation.IsBounded(Creature.Health, 0, Creature.MaximumHealth), "Creature health escaped valid bounds")
        Check(Validation.IsBounded(Creature.Energy, 0, 100), "Creature energy escaped valid bounds")
    end
    local ResourceIdBeforeDeath = Dependencies.Resources.NextId
    Check(Creatures:Remove(Spawned.Id, "Test"), "Creature removal failed")
    task.wait()
    Check(Dependencies.Resources.NextId > ResourceIdBeforeDeath, "Creature death did not produce carrion through the event bus")
    Check(Creatures:Count("Grazer") == Before, "Creature removal did not update count")
    local Metrics = Dependencies.Simulation:GetMetrics()
    Check(Metrics.CreatureCount >= 0 and Metrics.Tick == 0, "Simulation metrics were inconsistent before startup")
    local ParentA = { Speed = 1, Size = 1, Metabolism = 1, Resilience = 1, Awareness = 1, Fertility = 1 }
    local ParentB = { Speed = 1.1, Size = 0.9, Metabolism = 1.05, Resilience = 1.08, Awareness = 0.95, Fertility = 1.12 }
    local Child = Dependencies.Genetics:Inherit(ParentA, ParentB)
    Check(Child.Speed >= 0.72 and Child.Speed <= 1.32, "Inherited speed outside range")
    Check(Child.Fertility >= 0.65 and Child.Fertility <= 1.4, "Inherited fertility outside range")
    return Assertions
end
return IntegrationTests
