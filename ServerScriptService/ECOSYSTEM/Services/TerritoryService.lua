local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local Catalog = require(Shared.Catalogs.TerritoryCatalog)
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local RuleCatalog = require(Shared.Catalogs.RuleCatalog)
local Constants = require(Shared.Constants)
local TerritoryService = {}
TerritoryService.__index = TerritoryService
function TerritoryService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Resources = Dependencies.Resources, Events = Dependencies.Events, Territories = {}, NextId = 0, Refresh = 0 }, TerritoryService)
end
function TerritoryService:Step(DeltaTime)
    self.Refresh += DeltaTime
    if self.Refresh < 15 then return end
    self.Refresh = 0
    local SpeciesGroups = {}
    for _, Creature in self.Creatures:GetAll() do
        local Group = SpeciesGroups[Creature.Species] or {}
        table.insert(Group, Creature)
        SpeciesGroups[Creature.Species] = Group
    end
    for Species, Group in SpeciesGroups do
        local Definition = Catalog[Species]
        local Center = Vector3.zero
        for _, Creature in Group do Center += Creature.Position end
        Center /= #Group
        local Spread = 0
        for _, Creature in Group do Spread += (Creature.Position - Center).Magnitude end
        Spread /= #Group
        local ResourceTotals = {}
        for _, Resource in self.Resources.Resources do
            local Distance = (Resource.Position - Center).Magnitude
            if Distance < Definition.BaseRadius * 2.2 then ResourceTotals[Resource.Kind] = (ResourceTotals[Resource.Kind] or 0) + Resource.Amount end
        end
        local ResourceScore = 0
        for _, Amount in ResourceTotals do ResourceScore += math.min(1, Amount / 160) end
        local SpeciesTraits = SpeciesCatalog[Species]
        local Territoriality = SpeciesTraits.Territoriality
        local Pressure = math.clamp((#Group / math.max(1, Definition.BaseRadius / 8)) * Definition.PopulationWeight + (Spread / Definition.BaseRadius) * Definition.ResourceWeight * Constants.Territory.PressureScale, 0, 2) * (0.72 + Territoriality * 0.28)
        local Competition = math.max(0, Pressure - RuleCatalog.TerritoryCompetitionLimit)
        local Radius = math.clamp(Definition.BaseRadius * (0.92 + Territoriality * 0.16) + ResourceScore * 16 - (Pressure + Competition) * 18, Constants.Territory.MinimumRadius, Constants.Territory.MaximumRadius)
        local Existing = self.Territories[Species]
        if not Existing then self.NextId += 1 end
        local Territory = { Id = Existing and Existing.Id or self.NextId, OwnerSpecies = Species, Center = Center, Radius = Radius, Pressure = Pressure, Population = #Group, Resources = ResourceTotals }
        self.Territories[Species] = Territory
        for _, Creature in Group do Creature.TerritoryId = Territory.Id end
        self.Events:Publish("TerritoryChanged", Territory)
    end
    for Species in self.Territories do if not SpeciesGroups[Species] then self.Territories[Species] = nil end end
end
function TerritoryService:GetFor(Species)
    return self.Territories[Species]
end
function TerritoryService:GetPressure(Position, Species)
    local Pressure = 0
    for OtherSpecies, Territory in self.Territories do
        if OtherSpecies ~= Species then
            local Distance = (Position - Territory.Center).Magnitude
            if Distance < Territory.Radius then Pressure += Territory.Pressure * (1 - Distance / Territory.Radius) end
        end
    end
    return math.clamp(Pressure, 0, 2)
end
function TerritoryService:MigrationPoint(Species)
    local Territory = self.Territories[Species]
    if not Territory then return nil end
    local Direction = Vector3.new(math.sin(Territory.Id * 7.1), 0, math.cos(Territory.Id * 3.7))
    return Territory.Center + Direction * Territory.Radius * 1.8
end
return TerritoryService
