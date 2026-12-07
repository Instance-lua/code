local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local DiseaseService = {}
DiseaseService.__index = DiseaseService
function DiseaseService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Spatial = Dependencies.Spatial, Climate = Dependencies.Climate, Events = Dependencies.Events, Generator = Dependencies.Generator, Timer = 0, Outbreaks = 0 }, DiseaseService)
end
function DiseaseService:_Initialize(Creature)
    if Creature.Immunity == nil then Creature.Immunity = self.Generator:NextNumber(0.08, 0.42) * Creature.Genetics.Resilience end
    if Creature.Infection == nil then Creature.Infection = 0 end
    if Creature.InfectionAge == nil then Creature.InfectionAge = 0 end
    if Creature.InfectionStrain == nil then Creature.InfectionStrain = 0 end
end
function DiseaseService:_Spread(Source, Target)
    if Source.Infection < 0.12 or Target.Infection > 0.1 then return end
    local Distance = (Source.Position - Target.Position).Magnitude
    local Contact = 1 - math.clamp(Distance / 24, 0, 1)
    local Humidity = self.Climate.Current.Humidity
    local Exposure = Source.Infection * Contact * (0.04 + Humidity * 0.035)
    local Resistance = Target.Immunity * Target.Genetics.Resilience
    local Chance = Exposure * (1 - Resistance)
    if self.Generator:NextNumber() < Chance then
        Target.Infection = math.max(Target.Infection, self.Generator:NextNumber(0.2, 0.38))
        Target.InfectionStrain = Source.InfectionStrain
        Target.Stress = math.min(100, Target.Stress + 5)
        self.Events:Publish("InfectionSpread", Source, Target)
    end
end
function DiseaseService:_Update(Creature, DeltaTime)
    self:_Initialize(Creature)
    if Creature.Infection > 0 then
        Creature.InfectionAge += DeltaTime
        local Severity = Creature.Infection
        local Recovery = Creature.Immunity * 0.012 + (Creature.Energy / 100) * 0.002
        Creature.Infection = math.max(0, Creature.Infection - Recovery * DeltaTime)
        Creature.Health = math.max(0, Creature.Health - Severity * 0.18 * DeltaTime)
        Creature.Energy = math.max(0, Creature.Energy - Severity * 0.09 * DeltaTime)
        Creature.Stress = math.min(100, Creature.Stress + Severity * 0.035 * DeltaTime)
        if Creature.Infection <= 0.01 then
            Creature.Immunity = math.clamp(Creature.Immunity + 0.12, 0, 0.95)
            Creature.Infection = 0
            self.Events:Publish("InfectionRecovered", Creature)
        end
    else
        Creature.Immunity = math.max(0.04, Creature.Immunity - 0.000015 * DeltaTime)
    end
end
function DiseaseService:Step(DeltaTime)
    self.Timer += DeltaTime
    for _, Creature in self.Creatures:GetAll() do self:_Update(Creature, DeltaTime) end
    if self.Timer < 1.4 then return end
    self.Timer = 0
    local Current = self.Creatures:GetAll()
    for _, Creature in Current do
        if Creature.Infection and Creature.Infection > 0.15 then
            local Nearby = self.Spatial:Query(Creature.Position, 24)
            for _, Entry in Nearby do
                local Other = Entry.Value
                if Other.Id ~= Creature.Id then self:_Spread(Creature, Other) end
            end
        end
    end
end
function DiseaseService:SeedOutbreak(Species, Position, Radius, Severity)
    local Affected = 0
    for _, Creature in self.Creatures:GetAll() do
        if (not Species or Creature.Species == Species) and (Creature.Position - Position).Magnitude <= Radius then
            self:_Initialize(Creature)
            Creature.Infection = math.max(Creature.Infection, math.clamp(Severity, 0.1, 1))
            Creature.InfectionStrain = self.Outbreaks + 1
            Affected += 1
        end
    end
    self.Outbreaks += 1
    self.Events:Publish("OutbreakStarted", Species, Position, Affected)
    return Affected
end
function DiseaseService:GetPrevalence(Species)
    local Total, Infected = 0, 0
    for _, Creature in self.Creatures:GetAll() do
        if not Species or Creature.Species == Species then
            Total += 1
            if Creature.Infection and Creature.Infection > 0.1 then Infected += 1 end
        end
    end
    return Total > 0 and Infected / Total or 0
end
return DiseaseService
