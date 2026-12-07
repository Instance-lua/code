local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local CollectionUtil = require(Shared.CollectionUtil)
local Constants = require(Shared.Constants)
local PopulationService = {}
PopulationService.__index = PopulationService
function PopulationService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Resources = Dependencies.Resources, Events = Dependencies.Events, Snapshot = {}, Trends = {}, Timer = 0 }, PopulationService)
end
function PopulationService:Step(DeltaTime)
    self.Timer += DeltaTime
    if self.Timer < Constants.Simulation.PopulationStep then return end
    self.Timer = 0
    local Counts = {}
    local Health = {}
    local Age = {}
    for Species in SpeciesCatalog do Counts[Species] = 0 Health[Species] = 0 Age[Species] = 0 end
    for _, Creature in self.Creatures:GetAll() do
        Counts[Creature.Species] += 1
        Health[Creature.Species] += Creature.Health
        Age[Creature.Species] += Creature.Age
    end
    for Species, Count in Counts do
        local Previous = self.Snapshot[Species] or Count
        self.Trends[Species] = { Count = Count, Change = Count - Previous, AverageHealth = Count > 0 and Health[Species] / Count or 0, AverageAge = Count > 0 and Age[Species] / Count or 0 }
    end
    self.Snapshot = Counts
    self.Events:Publish("PopulationUpdated", self.Trends)
end
function PopulationService:GetPressure(Species)
    local Trend = self.Trends[Species]
    if not Trend then return 0 end
    return math.clamp(Trend.Count / 35 + math.max(0, Trend.Change) * 0.04, 0, 1.5)
end
function PopulationService:GetResourceScarcity(Species)
    local Definition = SpeciesCatalog[Species]
    if not Definition then return 1 end
    local Total, Available = 0, 0
    for _, Resource in self.Resources.Resources do
        if table.find(Definition.PreferredResources, Resource.Kind) then
            Total += Resource.Capacity
            Available += Resource.Amount
        end
    end
    for _, Preferred in Definition.PreferredResources do
        if SpeciesCatalog[Preferred] then
            Total += 120
            Available += self.Creatures:Count(Preferred) * 6
        end
    end
    return Total > 0 and math.clamp(1 - Available / Total, 0, 1) or 1
end
function PopulationService:GetReproductionModifier(Species)
    local Scarcity = self:GetResourceScarcity(Species)
    local Pressure = self:GetPressure(Species)
    return math.clamp(1 - Scarcity * 0.72 - math.max(0, Pressure - 0.8) * 0.3, 0.08, 1.1)
end
function PopulationService:GetSnapshot()
    return CollectionUtil.ShallowCopy(self.Trends)
end
return PopulationService
