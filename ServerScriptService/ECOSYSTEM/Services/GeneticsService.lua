local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local Catalog = require(Shared.Catalogs.GeneticsCatalog)
local RandomUtil = require(Shared.RandomUtil)
local GeneticsService = {}
GeneticsService.__index = GeneticsService
function GeneticsService.new(Dependencies)
    return setmetatable({ Generator = Dependencies.Generator }, GeneticsService)
end
function GeneticsService:Inherit(First, Second)
    local Child = {}
    for Trait, Definition in Catalog do
        local FirstValue = First[ Trait ] or 1
        local SecondValue = Second[ Trait ] or 1
        local Inherited = self.Generator:NextNumber() < 0.5 and FirstValue or SecondValue
        local Blended = Inherited * 0.72 + ((FirstValue + SecondValue) * 0.5) * 0.28
        Child[Trait] = RandomUtil.Mutate(self.Generator, Blended, Definition.Mutation, Definition.Minimum, Definition.Maximum)
    end
    return Child
end
function GeneticsService:Fitness(Genetics, ClimateStress, SpeciesDefinition)
    local Thermal = 1 - ClimateStress * (1 - Genetics.Resilience * 0.25)
    local Metabolic = 1 / math.max(0.35, Genetics.Metabolism * SpeciesDefinition.BaseMetabolism)
    local Mobility = Genetics.Speed * 0.42 + Genetics.Awareness * 0.28 + Genetics.Resilience * 0.3
    return math.clamp((Thermal * 0.45 + Metabolic * 0.2 + Mobility * 0.35), 0.25, 1.5)
end
function GeneticsService:MutationDistance(First, Second)
    local Total, Count = 0, 0
    for Trait in Catalog do Total += math.abs(First[Trait] - Second[Trait]) Count += 1 end
    return Count > 0 and Total / Count or 0
end
return GeneticsService
