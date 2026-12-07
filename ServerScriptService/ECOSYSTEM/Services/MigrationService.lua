local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local RuleCatalog = require(Shared.Catalogs.RuleCatalog)
local MigrationService = {}
MigrationService.__index = MigrationService
function MigrationService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Resources = Dependencies.Resources, Territories = Dependencies.Territories, Habitat = Dependencies.Habitat, Population = Dependencies.Population, Events = Dependencies.Events, Generator = Dependencies.Generator, Destinations = {}, DestinationTimes = {}, ActiveDestinations = {}, Timer = 0, Enabled = not Dependencies.Configuration or Dependencies.Configuration.EnableMigration }, MigrationService)
end
function MigrationService:_ScoreLocation(Species, Position)
    local Definition = SpeciesCatalog[Species]
    local Food, Water, Threat, Count = 0, 0, 0, 0
    for _, Resource in self.Resources.Resources do
        local Distance = (Resource.Position - Position).Magnitude
        local Influence = math.clamp(1 - Distance / 125, 0, 1)
        if table.find(Definition.PreferredResources, Resource.Kind) then Food += Resource.Amount * Influence end
        if Resource.Kind == "Water" then Water += Resource.Amount * Influence end
    end
    for _, Preferred in Definition.PreferredResources do
        if SpeciesCatalog[Preferred] then
            for _, Creature in self.Creatures:GetAll() do
                if Creature.Species == Preferred then
                    local Influence = math.clamp(1 - (Creature.Position - Position).Magnitude / 125, 0, 1)
                    Food += Influence * 6
                end
            end
        end
    end
    for OtherSpecies, Territory in self.Territories.Territories do
        if OtherSpecies ~= Species then
            local Distance = (Territory.Center - Position).Magnitude
            if Distance < Territory.Radius then Threat += Territory.Pressure * (1 - Distance / Territory.Radius) end
        end
    end
    for _, Creature in self.Creatures:GetAll() do
        if Creature.Species == Species and (Creature.Position - Position).Magnitude < 95 then Count += 1 end
    end
    local Crowding = math.clamp(Count / math.max(1, Definition.GroupSize * 2), 0, 1)
    local PopulationPressure = math.max(0, self.Population:GetPressure(Species) - 0.8)
    return math.clamp(Food / 180, 0, 1) * 0.42 + math.clamp(Water / 90, 0, 1) * 0.28 - Threat * 0.18 - Crowding * 0.12 - PopulationPressure * 0.06
end
function MigrationService:FindDestination(Species, Origin)
    local Cached = self.Destinations[Species]
    if Cached and os.clock() - (self.DestinationTimes[Species] or 0) < 22 then return Cached.Position, Cached.Score end
    local Best, BestScore = nil, -math.huge
    local Evaluated = 0
    for _, Resource in self.Resources.Resources do
        if Resource.Kind == "Water" or table.find(SpeciesCatalog[Species].PreferredResources, Resource.Kind) then
            local Candidate = Resource.Position + Vector3.new(self.Generator:NextNumber(-35, 35), 0, self.Generator:NextNumber(-35, 35))
            local Distance = (Candidate - Origin).Magnitude
            if Distance > 75 and Distance < 460 then
                local Score = self:_ScoreLocation(Species, Candidate) - Distance / 1600
                if Score > BestScore then Best, BestScore = Candidate, Score end
                Evaluated += 1
                if Evaluated >= 14 then break end
            end
        end
    end
    if not Best then Best, BestScore = self.Habitat:BestNearby(Species, Origin, 240, self.Generator) end
    if Best then
        self.Destinations[Species] = { Position = Best, Score = BestScore }
        self.DestinationTimes[Species] = os.clock()
    end
    return Best, BestScore
end
function MigrationService:Step(DeltaTime)
    if not self.Enabled then return end
    self.Timer += DeltaTime
    if self.Timer < 6 then return end
    self.Timer = 0
    local Groups = {}
    for _, Creature in self.Creatures:GetAll() do
        if Creature.State == "Migrate" or Creature.Stress > 74 then
            local Group = Groups[Creature.Species] or {}
            table.insert(Group, Creature)
            Groups[Creature.Species] = Group
        end
    end
    for Species, Group in Groups do
        local Territory = self.Territories:GetFor(Species)
        local Origin = Territory and Territory.Center or Group[1].Position
        local Destination, Score = self:FindDestination(Species, Origin)
        if Destination and Score > RuleCatalog.MigrationScarcityLimit * 0.45 then
            self.ActiveDestinations[Species] = Destination
            for _, Creature in Group do
                if Creature.Stress > 45 or Creature.State == "Migrate" then
                    Creature.TargetPosition = Destination + Vector3.new(self.Generator:NextNumber(-18, 18), 0, self.Generator:NextNumber(-18, 18))
                    Creature.State = "Migrate"
                end
            end
            self.Events:Publish("MigrationStarted", Species, Origin, Destination, #Group)
        end
    end
end
function MigrationService:GetDestination(Species)
    return self.ActiveDestinations[Species]
end
return MigrationService
