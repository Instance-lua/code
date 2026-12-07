local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local SimulationScenario = {}
local function Capture(Dependencies)
    local Counts = {}
    local Health = {}
    local Energy = {}
    local Resources = {}
    local Infected = 0
    for Species in SpeciesCatalog do Counts[Species] = 0 Health[Species] = 0 Energy[Species] = 0 end
    for _, Creature in Dependencies.Creatures:GetAll() do
        Counts[Creature.Species] += 1
        Health[Creature.Species] += Creature.Health
        Energy[Creature.Species] += Creature.Energy
        if Creature.Infection and Creature.Infection > 0.1 then Infected += 1 end
    end
    for Kind in require(Shared.Catalogs.ResourceCatalog) do Resources[Kind] = 0 end
    for _, Resource in Dependencies.Resources.Resources do Resources[Resource.Kind] += Resource.Amount end
    local Averages = {}
    for Species, Count in Counts do
        Averages[Species] = { Health = Count > 0 and Health[Species] / Count or 0, Energy = Count > 0 and Energy[Species] / Count or 0 }
    end
    return { Time = Dependencies.Simulation and Dependencies.Simulation.Clock.Time or 0, Counts = Counts, Averages = Averages, Resources = Resources, Infected = Infected, Climate = table.clone(Dependencies.Climate.Current) }
end
function SimulationScenario.Capture(Dependencies)
    return Capture(Dependencies)
end
function SimulationScenario.Run(Dependencies, Duration)
    assert(type(Duration) == "number" and Duration > 0 and Duration <= 1800, "Scenario duration must be between 0 and 1800 seconds")
    local Initial = Capture(Dependencies)
    local Started = os.clock()
    while os.clock() - Started < Duration do task.wait(0.5) end
    local Final = Capture(Dependencies)
    local Changes = {}
    for Species, Count in Final.Counts do Changes[Species] = Count - Initial.Counts[Species] end
    local ResourceChanges = {}
    for Kind, Amount in Final.Resources do ResourceChanges[Kind] = Amount - Initial.Resources[Kind] end
    return { Duration = os.clock() - Started, Initial = Initial, Final = Final, PopulationChanges = Changes, ResourceChanges = ResourceChanges, InfectionChange = Final.Infected - Initial.Infected }
end
function SimulationScenario.SeedStressTest(Dependencies, Species, Center, Radius)
    local Affected = 0
    for _, Creature in Dependencies.Creatures:GetAll() do
        if Creature.Species == Species and (Creature.Position - Center).Magnitude <= Radius then
            Creature.Hunger = math.max(Creature.Hunger, 72)
            Creature.Thirst = math.max(Creature.Thirst, 66)
            Creature.Stress = math.max(Creature.Stress, 38)
            Affected += 1
        end
    end
    return Affected
end
return SimulationScenario
