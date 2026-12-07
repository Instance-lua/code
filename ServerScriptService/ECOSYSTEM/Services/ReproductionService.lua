local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local RuleCatalog = require(Shared.Catalogs.RuleCatalog)
local Constants = require(Shared.Constants)
local ReproductionService = {}
ReproductionService.__index = ReproductionService
function ReproductionService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Genetics = Dependencies.Genetics, Climate = Dependencies.Climate, Population = Dependencies.Population, Spatial = Dependencies.Spatial, Events = Dependencies.Events, Generator = Dependencies.Generator, Timer = 0, Configuration = Dependencies.Configuration }, ReproductionService)
end
function ReproductionService:_CanReproduce(Creature, Definition)
    if Creature.Age < Definition.MaturityAge or Creature.Health < Constants.Creature.MinimumReproductionHealth or Creature.Energy < Constants.Creature.MinimumReproductionEnergy then return false end
    if Creature.Hunger > 48 or Creature.Thirst > 46 or Creature.Stress > RuleCatalog.ReproductionStressLimit then return false end
    if os.clock() - Creature.LastReproduced < Constants.Creature.ReproductionCooldown then return false end
    if self.Population:GetReproductionModifier(Creature.Species) < 0.2 then return false end
    if 1 - self.Population:GetResourceScarcity(Creature.Species) < RuleCatalog.ReproductionResourceMinimum then return false end
    local ClimateStress = self.Climate:GetStress(Definition)
    if ClimateStress > 0.68 then return false end
    return true
end
function ReproductionService:_FindMate(Creature)
    local Nearby = self.Spatial:Query(Creature.Position, 30)
    local Best, BestScore = nil, -math.huge
    for _, Entry in Nearby do
        local Other = Entry.Value
        if Other.Id ~= Creature.Id and Other.Species == Creature.Species and Other.Age >= SpeciesCatalog[Other.Species].MaturityAge and os.clock() - Other.LastReproduced > Constants.Creature.ReproductionCooldown and Other.Health > 60 and Other.Energy > 55 then
            local Related = table.find(Creature.Parents, Other.Id) or table.find(Other.Parents, Creature.Id)
            if not Related then
                for _, ParentId in Creature.Parents do
                    if table.find(Other.Parents, ParentId) then Related = true break end
                end
            end
            if not Related then
                local GeneticDistance = self.Genetics:MutationDistance(Creature.Genetics, Other.Genetics)
                local Distance = (Creature.Position - Other.Position).Magnitude
                local Social = Creature.SocialBond[Other.Id] or 0
                local Score = 1 - Distance / 30 + GeneticDistance * 0.3 + Social * 0.25 + self.Generator:NextNumber() * 0.08
                if Score > BestScore then Best, BestScore = Other, Score end
            end
        end
    end
    return Best
end
function ReproductionService:Step(DeltaTime)
    if self.Configuration and not self.Configuration.EnableReproduction then return end
    self.Timer += DeltaTime
    if self.Timer < 4 then return end
    self.Timer = 0
    local Candidates = {}
    for _, Creature in self.Creatures:GetAll() do
        local Definition = SpeciesCatalog[Creature.Species]
        if self:_CanReproduce(Creature, Definition) then table.insert(Candidates, Creature) end
    end
    for _, Creature in Candidates do
        if not Creature.Alive then continue end
        local Mate = self:_FindMate(Creature)
        if Mate and Mate.Alive then
            local SpeciesDefinition = SpeciesCatalog[Creature.Species]
            local Chance = SpeciesDefinition.ReproductionRate * Creature.Genetics.Fertility * Mate.Genetics.Fertility * self.Population:GetReproductionModifier(Creature.Species) * 0.12
            if self.Generator:NextNumber() < math.clamp(Chance, 0, 0.2) then
                local Position = (Creature.Position + Mate.Position) * 0.5 + Vector3.new(self.Generator:NextNumber(-3, 3), 0, self.Generator:NextNumber(-3, 3))
                local Child = self.Creatures:Spawn(Creature.Species, Position, { Creature.Id, Mate.Id })
                if Child then
                    local InitialSize = Child.Genetics.Size
                    Child.Genetics = self.Genetics:Inherit(Creature.Genetics, Mate.Genetics)
                    Child.MaximumHealth = SpeciesDefinition.BaseHealth * Child.Genetics.Size
                    Child.Health = Child.MaximumHealth
                    if Child.Model and Child.Model.PrimaryPart then Child.Model.PrimaryPart.Size = Child.Model.PrimaryPart.Size * (Child.Genetics.Size / InitialSize) end
                    Creature.LastReproduced = os.clock()
                    Mate.LastReproduced = os.clock()
                    Creature.ReproductionCount += 1
                    Mate.ReproductionCount += 1
                    Creature.Energy -= 18
                    Mate.Energy -= 15
                    Creature.Stress = math.max(0, Creature.Stress - 8)
                    self.Events:Publish("Reproduction", Creature, Mate, Child)
                end
            end
        end
    end
end
return ReproductionService
