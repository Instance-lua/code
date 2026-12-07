local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local Constants = require(Shared.Constants)
local LifecycleService = {}
LifecycleService.__index = LifecycleService
function LifecycleService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Climate = Dependencies.Climate, Population = Dependencies.Population, Genetics = Dependencies.Genetics, Timer = 0 }, LifecycleService)
end
function LifecycleService:_UpdateCreature(Creature, DeltaTime)
    local Definition = SpeciesCatalog[Creature.Species]
    Creature.Age += DeltaTime
    Creature.Hunger = math.min(100, Creature.Hunger + Constants.Creature.HungerRate * Definition.BaseMetabolism * Creature.Genetics.Metabolism * DeltaTime)
    Creature.Thirst = math.min(100, Creature.Thirst + Constants.Creature.ThirstRate * Definition.WaterNeed * Creature.Genetics.Metabolism * DeltaTime)
    local ClimateStress = self.Climate:GetStress(Definition)
    local Scarcity = self.Population:GetResourceScarcity(Creature.Species)
    local AgeStress = math.clamp((Creature.Age / Definition.Lifespan - 0.72) / 0.28, 0, 1)
    local HungerStress = math.clamp((Creature.Hunger - 68) / 32, 0, 1)
    local ThirstStress = math.clamp((Creature.Thirst - 65) / 35, 0, 1)
    Creature.Stress = math.clamp(Creature.Stress + (ClimateStress * 0.9 + Scarcity * 0.42 + HungerStress * 0.55 + ThirstStress * 0.62 + AgeStress * 0.22 - Constants.Creature.StressDecay) * DeltaTime, 0, 100)
    local Fitness = self.Genetics:Fitness(Creature.Genetics, ClimateStress, Definition)
    local Damage = (ClimateStress * 0.12 + HungerStress * 0.22 + ThirstStress * 0.35 + AgeStress * 0.08) / math.max(0.5, Fitness)
    if Creature.Health < Constants.Creature.CriticalHealth then Creature.Stress = math.min(100, Creature.Stress + DeltaTime * 0.4) end
    if Creature.State == "Rest" then Damage *= 0.6 end
    Creature.Health = math.max(0, Creature.Health - Damage * DeltaTime)
    if Creature.Hunger < 25 and Creature.Thirst < 28 and Creature.Stress < 45 and Creature.State == "Rest" then
        Creature.Health = math.min(Creature.MaximumHealth, Creature.Health + 0.18 * DeltaTime)
    end
    if Creature.Health <= 0 or Creature.Age >= Definition.Lifespan * (0.9 + Creature.Genetics.Resilience * 0.2) then
        self.Creatures:Remove(Creature.Id, Creature.Health <= 0 and "EnvironmentalStress" or "OldAge")
    end
end
function LifecycleService:Step(DeltaTime)
    for _, Creature in self.Creatures:GetAll() do self:_UpdateCreature(Creature, DeltaTime) end
end
return LifecycleService
