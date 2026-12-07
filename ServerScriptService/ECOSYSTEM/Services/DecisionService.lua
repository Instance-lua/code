local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local DecisionCatalog = require(Shared.Catalogs.DecisionCatalog)
local InteractionCatalog = require(Shared.Catalogs.InteractionCatalog)
local BehaviorCatalog = require(Shared.Catalogs.BehaviorCatalog)
local RuleCatalog = require(Shared.Catalogs.RuleCatalog)
local Constants = require(Shared.Constants)
local DecisionService = {}
DecisionService.__index = DecisionService
function DecisionService.new(Dependencies)
    return setmetatable({ Resources = Dependencies.Resources, Spatial = Dependencies.Spatial, Climate = Dependencies.Climate, Territories = Dependencies.Territories, Population = Dependencies.Population, Migration = Dependencies.Migration, Habitat = Dependencies.Habitat, Social = Dependencies.Social, EnvironmentalPressure = Dependencies.EnvironmentalPressure, Generator = Dependencies.Generator, EnablePredation = not Dependencies.Configuration or Dependencies.Configuration.EnablePredation, EnableMigration = not Dependencies.Configuration or Dependencies.Configuration.EnableMigration }, DecisionService)
end
function DecisionService:_Threat(Creature, Nearby)
    local Best, Score = nil, 0
    for _, Entry in Nearby do
        local Other = Entry.Value
        if Other.Id ~= Creature.Id then
            local Relation = InteractionCatalog[Creature.Species] and InteractionCatalog[Creature.Species][Other.Species]
            local Threat = Relation and Relation.Threat or 0
            if Threat > 0 then
                local Distance = (Other.Position - Creature.Position).Magnitude
                local Awareness = Creature.Genetics.Awareness
                local Value = Threat * Awareness * (1 - math.clamp(Distance / 125, 0, 1))
                if Value > Score then Best, Score = Other, Value end
            end
        end
    end
    return Best, Score
end
function DecisionService:_FindFood(Creature, Definition)
    local Resource, Distance = self.Resources:FindNearest(Creature.Position, Definition.PreferredResources, 170)
    if Resource then return Resource, 1 - math.clamp(Distance / 170, 0, 1) end
    return nil, 0
end
function DecisionService:_FindPrey(Creature, Definition, Nearby)
    if not self.EnablePredation then return nil, 0 end
    local Best, BestScore = nil, 0
    for _, Entry in Nearby do
        local Other = Entry.Value
        if Other.Id ~= Creature.Id and table.find(Definition.Prey, Other.Species) then
            local Distance = (Other.Position - Creature.Position).Magnitude
            local Vulnerability = (1 - Other.Energy / 150) * 0.25 + (1 - Other.Health / Other.MaximumHealth) * 0.35 + (Other.Stress / 100) * 0.2
            local Reach = math.clamp(1 - Distance / 135, 0, 1)
            local Score = (Reach * 0.55 + Vulnerability) * Creature.Genetics.Awareness
            if Score > BestScore then Best, BestScore = Other, Score end
        end
    end
    return Best, BestScore
end
function DecisionService:_ScoreNeeds(Creature, Definition, Nearby)
    local Scores = {}
    local Threat, ThreatScore = self:_Threat(Creature, Nearby)
    local Food, FoodScore = self:_FindFood(Creature, Definition)
    local Prey, PreyScore = self:_FindPrey(Creature, Definition, Nearby)
    local Water, WaterDistance = self.Resources:FindNearest(Creature.Position, { "Water" }, 190)
    local TemperatureStress = self.Climate:GetStress(Definition)
    local TerritoryPressure = self.Territories:GetPressure(Creature.Position, Creature.Species)
    local Scarcity = self.Population:GetResourceScarcity(Creature.Species)
    local Hunger = math.clamp((Creature.Hunger - DecisionCatalog.Hunger.Threshold) / (100 - DecisionCatalog.Hunger.Threshold), 0, 1)
    local Thirst = math.clamp((Creature.Thirst - DecisionCatalog.Thirst.Threshold) / (100 - DecisionCatalog.Thirst.Threshold), 0, 1)
    local Exhaustion = math.clamp((DecisionCatalog.Exhaustion.Threshold - Creature.Energy) / DecisionCatalog.Exhaustion.Threshold, 0, 1)
    local Danger = math.clamp((ThreatScore - DecisionCatalog.Danger.Threshold) / (1 - DecisionCatalog.Danger.Threshold), 0, 1) * (0.75 + Creature.Stress * 0.004)
    local Isolation = self.Social:GetIsolation(Creature)
    local Cohesion = self.Social:GetCohesion(Creature)
    local GroupThreat = Creature.GroupThreat or 0
    local EnvironmentalPressure = self.EnvironmentalPressure:GetPressure(Creature.Position)
    Danger = math.max(Danger, GroupThreat * 0.48)
    local function Add(Name, Score, Target, Position, Reason)
        local Behavior = DecisionCatalog[Name].Behavior
        local CatalogEntry = BehaviorCatalog[Behavior]
        table.insert(Scores, { Behavior = Behavior, Score = Score * DecisionCatalog[Name].Weight * CatalogEntry.Priority, TargetId = Target and Target.Id, TargetPosition = Position, Reason = Reason })
    end
    Add("Danger", Danger, Threat, Threat and Threat.Position or Creature.AlarmPosition, "Nearby predator pressure")
    Add("Thirst", Thirst * (Water and 0.75 + (1 - math.clamp(WaterDistance / 190, 0, 1)) * 0.25 or 1.2), nil, Water and Water.Position, "Water need")
    Add("Hunger", Hunger * (Food and 0.65 + FoodScore * 0.35 or 1.1), nil, Food and Food.Position, "Food need")
    Add("Exhaustion", Exhaustion * (Creature.Energy < 25 and 1.2 or 0.7), nil, nil, "Energy recovery")
    if Prey then
        table.insert(Scores, { Behavior = "Hunt", Score = PreyScore * (Creature.Hunger / 100) * 0.82 * BehaviorCatalog.Hunt.Priority, TargetId = Prey.Id, TargetPosition = Prey.Position, Reason = "Prey vulnerability and proximity" })
    elseif #Definition.Prey == 0 and Food and FoodScore >= DecisionCatalog.Opportunity.Threshold then
        Add("Opportunity", FoodScore * (Creature.Hunger / 100), nil, Food.Position, "Food opportunity")
    end
    local SocialNeed = Isolation * 100 * Definition.Sociality + Creature.Stress * 0.25 + math.max(0, -(Creature.CrossSpeciesAffinity or 0)) * 12
    local SocialScore = math.clamp((SocialNeed - DecisionCatalog.Social.Threshold) / 75, 0, 1)
    Add("Social", SocialScore * (1 - Cohesion * 0.35), nil, Creature.GroupCenter, "Group cohesion and social isolation")
    local MigrationScore = math.clamp((Scarcity > RuleCatalog.MigrationScarcityLimit and Scarcity or 0) * 0.38 + TerritoryPressure * 0.18 + TemperatureStress * 0.16 + EnvironmentalPressure * 0.18 + (Creature.CrossSpeciesCompetition or 0) * 0.1, 0, 1)
    if self.EnableMigration then
        local MigrationPoint = self.Migration:FindDestination(Creature.Species, Creature.Position)
        MigrationPoint = MigrationPoint or self.Territories:MigrationPoint(Creature.Species)
        table.insert(Scores, { Behavior = "Migrate", Score = MigrationScore * 0.34, TargetPosition = MigrationPoint, Reason = "Local habitat pressure" })
    end
    local HabitatScore = self.Habitat:Evaluate(Creature.Species, Creature.Position)
    table.insert(Scores, { Behavior = "Explore", Score = 0.08 + (1 - HabitatScore) * 0.07 + self.Generator:NextNumber() * 0.04, TargetPosition = Creature.Position + Vector3.new(self.Generator:NextNumber(-80, 80), 0, self.Generator:NextNumber(-80, 80)), Reason = "Environmental exploration" })
    return Scores
end
function DecisionService:Evaluate(Creature)
    local Definition = SpeciesCatalog[Creature.Species]
    local Nearby = self.Spatial:Query(Creature.Position, Constants.World.QueryRadius)
    local Scores = self:_ScoreNeeds(Creature, Definition, Nearby)
    table.sort(Scores, function(First, Second) return First.Score > Second.Score end)
    local Chosen = Scores[1]
    if not Chosen or Chosen.Score < 0.06 then return { Behavior = "Idle", Score = 0, Reason = "No urgent need" } end
    if Creature.State == "Flee" and Creature.Energy > 8 then
        local CurrentThreat = self:_Threat(Creature, Nearby)
        if CurrentThreat then Chosen = { Behavior = "Flee", TargetId = CurrentThreat.Id, TargetPosition = CurrentThreat.Position, Score = 1, Reason = "Threat remains nearby" } end
    end
    return Chosen
end
return DecisionService
