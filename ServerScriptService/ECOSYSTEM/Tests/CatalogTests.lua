local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local BehaviorCatalog = require(Shared.Catalogs.BehaviorCatalog)
local ResourceCatalog = require(Shared.Catalogs.ResourceCatalog)
local GeneticsCatalog = require(Shared.Catalogs.GeneticsCatalog)
local InteractionCatalog = require(Shared.Catalogs.InteractionCatalog)
local DecisionCatalog = require(Shared.Catalogs.DecisionCatalog)
local ClimateCatalog = require(Shared.Catalogs.ClimateCatalog)
local TerritoryCatalog = require(Shared.Catalogs.TerritoryCatalog)
local ConfigurationCatalog = require(Shared.Catalogs.ConfigurationCatalog)
local RuleCatalog = require(Shared.Catalogs.RuleCatalog)
local CatalogTests = {}
function CatalogTests.Run()
    local Assertions = 0
    local function Check(Condition, Message)
        Assertions += 1
        assert(Condition, Message)
    end
    for Species, Definition in SpeciesCatalog do
        Check(Definition.Name == Species, "Species name mismatch: " .. Species)
        Check(Definition.BaseHealth > 0, "Invalid base health: " .. Species)
        Check(Definition.BaseSpeed > 0, "Invalid base speed: " .. Species)
        Check(Definition.MaturityAge < Definition.Lifespan, "Maturity exceeds lifespan: " .. Species)
        Check(#Definition.PreferredResources > 0, "Species has no resource preference: " .. Species)
        for _, Resource in Definition.PreferredResources do
            Check(ResourceCatalog[Resource] ~= nil or SpeciesCatalog[Resource] ~= nil, "Unknown preference entry: " .. Resource)
        end
        for _, DietEntry in Definition.Diet do
            Check(ResourceCatalog[DietEntry] ~= nil or SpeciesCatalog[DietEntry] ~= nil, "Unknown diet entry: " .. DietEntry)
        end
        for _, Predator in Definition.Predators do
            local Relation = InteractionCatalog[Predator] and InteractionCatalog[Predator][Species]
            Check(Relation ~= nil and (Relation.Threat ~= nil or Relation.Predation ~= nil), "Missing predator relationship: " .. Predator .. " -> " .. Species)
        end
        for _, Prey in Definition.Prey do
            local Relation = InteractionCatalog[Species] and InteractionCatalog[Species][Prey]
            Check(Relation ~= nil and Relation.Predation ~= nil, "Missing prey relationship: " .. Species .. " -> " .. Prey)
        end
    end
    for Behavior, Definition in BehaviorCatalog do
        Check(Definition.Priority >= 0 and Definition.Priority <= 1, "Invalid behavior priority: " .. Behavior)
        Check(type(Definition.EnergyCost) == "number", "Missing behavior energy cost: " .. Behavior)
    end
    for Trait, Definition in GeneticsCatalog do
        Check(Definition.Minimum < Definition.Maximum, "Invalid genetic range: " .. Trait)
        Check(Definition.Mutation > 0, "Missing mutation rate: " .. Trait)
    end
    for Name, Definition in DecisionCatalog do
        Check(BehaviorCatalog[Definition.Behavior] ~= nil, "Decision references an unknown behavior: " .. Name)
        Check(Definition.Weight > 0, "Decision has no positive weight: " .. Name)
        Check(type(Definition.Threshold) == "number", "Decision threshold is missing: " .. Name)
    end
    for Season, Definition in ClimateCatalog do
        Check(Definition.ResourceMultiplier > 0, "Invalid seasonal resource multiplier: " .. Season)
        Check(Definition.Rainfall >= 0 and Definition.Rainfall <= 1, "Invalid seasonal rainfall: " .. Season)
    end
    for Species, Definition in TerritoryCatalog do
        Check(SpeciesCatalog[Species] ~= nil, "Territory references an unknown species: " .. Species)
        Check(Definition.BaseRadius > 0, "Territory radius must be positive: " .. Species)
    end
    for Species in ConfigurationCatalog.InitialPopulation do
        Check(SpeciesCatalog[Species] ~= nil, "Initial population references an unknown species: " .. Species)
    end
    for Resource in ConfigurationCatalog.ResourceCounts do
        Check(ResourceCatalog[Resource] ~= nil, "Initial resources reference an unknown type: " .. Resource)
    end
    Check(RuleCatalog.ReproductionStressLimit > 0, "Reproduction stress limit must be positive")
    for Species, Relations in InteractionCatalog do
        Check(SpeciesCatalog[Species] ~= nil, "Unknown interaction species: " .. Species)
        for OtherSpecies, Relation in Relations do
            Check(SpeciesCatalog[OtherSpecies] ~= nil, "Unknown interaction target: " .. OtherSpecies)
            Check(Relation.Affinity >= -1 and Relation.Affinity <= 1, "Invalid affinity")
        end
    end
    return Assertions
end
return CatalogTests
