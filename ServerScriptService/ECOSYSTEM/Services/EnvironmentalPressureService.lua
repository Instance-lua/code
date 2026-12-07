local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local RuleCatalog = require(Shared.Catalogs.RuleCatalog)
local EnvironmentalPressureService = {}
EnvironmentalPressureService.__index = EnvironmentalPressureService
function EnvironmentalPressureService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Resources = Dependencies.Resources, Climate = Dependencies.Climate, Territories = Dependencies.Territories, Events = Dependencies.Events, Timer = 0, Regional = {} }, EnvironmentalPressureService)
end
function EnvironmentalPressureService:_Region(Position)
    return tostring(math.floor(Position.X / 120)) .. ":" .. tostring(math.floor(Position.Z / 120))
end
function EnvironmentalPressureService:Evaluate(Position)
    local Key = self:_Region(Position)
    local Cached = self.Regional[Key]
    if Cached and os.clock() - Cached.Time < 5 then return Cached end
    local ResourceCapacity, ResourceAmount, Population, Predators = 0, 0, 0, 0
    for _, Resource in self.Resources.Resources do
        if self:_Region(Resource.Position) == Key then
            ResourceCapacity += Resource.Capacity
            ResourceAmount += Resource.Amount
        end
    end
    for _, Creature in self.Creatures:GetAll() do
        if self:_Region(Creature.Position) == Key then
            Population += 1
            if #SpeciesCatalog[Creature.Species].Prey > 0 then Predators += 1 end
        end
    end
    local Availability = ResourceCapacity > 0 and ResourceAmount / ResourceCapacity or 0
    local Density = math.clamp(Population / 24, 0, 1.5)
    local PredatorRatio = Population > 0 and Predators / Population or 0
    local ClimateStress = math.max(0, math.abs(self.Climate.Current.Temperature - 17) / 30)
    local ScarcityPressure = math.max(0, 1 - Availability - RuleCatalog.ScarcityStress.Start) * RuleCatalog.ScarcityStress.Weight
    local CrowdingPressure = math.max(0, Density - RuleCatalog.CrowdingStress.Start) * RuleCatalog.CrowdingStress.Weight
    local PredationPressure = math.max(0, PredatorRatio - RuleCatalog.PredationPressure.Start) * RuleCatalog.PredationPressure.Weight
    local ThermalPressure = math.max(0, ClimateStress - RuleCatalog.TemperatureStress.Start) * RuleCatalog.TemperatureStress.Weight
    local Pressure = math.clamp(ScarcityPressure * 0.34 + CrowdingPressure * 0.24 + PredationPressure * 0.28 + ThermalPressure * 0.14, 0, 1)
    local Result = { Availability = Availability, Density = Density, PredatorRatio = PredatorRatio, ClimateStress = ClimateStress, Pressure = Pressure, Time = os.clock() }
    self.Regional[Key] = Result
    return Result
end
function EnvironmentalPressureService:Step(DeltaTime)
    self.Timer += DeltaTime
    if self.Timer < 10 then return end
    self.Timer = 0
    table.clear(self.Regional)
    for _, Creature in self.Creatures:GetAll() do
        local Pressure = self:Evaluate(Creature.Position)
        Creature.EnvironmentalPressure = Pressure.Pressure
        if Pressure.Pressure > 0.72 then Creature.Stress = math.min(100, Creature.Stress + (Pressure.Pressure - 0.72) * 3) end
    end
    self.Events:Publish("EnvironmentalPressureUpdated", self.Regional)
end
function EnvironmentalPressureService:GetPressure(Position)
    return self:Evaluate(Position).Pressure
end
return EnvironmentalPressureService
