local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local Constants = require(Shared.Constants)
local SimulationClock = require(Shared.SimulationClock)
local Cleanup = require(Shared.Cleanup)
local Profiler = require(Shared.Profiler)
local SimulationService = {}
SimulationService.__index = SimulationService
function SimulationService.new(Dependencies)
    local self = setmetatable({}, SimulationService)
    self.Dependencies = Dependencies
    self.Clock = SimulationClock.new(Constants.Simulation.Step, Constants.Simulation.MaximumDelta)
    self.Spatial = Dependencies.Spatial
    self.Profiler = Profiler.new()
    self.Cleanup = Cleanup.new()
    self.Timers = { Climate = 0, Resources = 0 }
    self.Running = false
    return self
end
function SimulationService:_RefreshSpatial()
    self.Spatial:Clear()
    for Id, Creature in self.Dependencies.Creatures:GetAll() do self.Spatial:Insert(Id, Creature.Position, Creature) end
end
function SimulationService:_Step(DeltaTime)
    local D = self.Dependencies
    self.Profiler:Begin("Lifecycle")
    D.Lifecycle:Step(DeltaTime)
    self.Profiler:End("Lifecycle")
    self:_RefreshSpatial()
    self.Profiler:Begin("Behavior")
    D.Behavior:Step(DeltaTime)
    self.Profiler:End("Behavior")
    self.Profiler:Begin("Movement")
    D.Movement:StepAll(DeltaTime)
    self.Profiler:End("Movement")
    self:_RefreshSpatial()
    self.Profiler:Begin("Interactions")
    D.Interactions:Step(DeltaTime)
    self.Profiler:End("Interactions")
    D.Disease:Step(DeltaTime)
    D.Social:Step(DeltaTime)
    D.EnvironmentalPressure:Step(DeltaTime)
    self.Timers.Climate += DeltaTime
    self.Timers.Resources += DeltaTime
    if self.Timers.Climate >= Constants.Simulation.ClimateStep then
        D.Climate:Step(self.Timers.Climate)
        self.Timers.Climate = 0
    end
    if self.Timers.Resources >= Constants.Simulation.ResourceStep then
        D.Resources:Step(self.Timers.Resources, D.Climate.Current)
        self.Timers.Resources = 0
    end
    D.Territories:Step(DeltaTime)
    D.Population:Step(DeltaTime)
    D.Migration:Step(DeltaTime)
    D.Reproduction:Step(DeltaTime)
    D.Networking:Step(DeltaTime)
end
function SimulationService:Start()
    if self.Running then return end
    self.Running = true
    self.Connection = game:GetService("RunService").Heartbeat:Connect(function(DeltaTime)
        self.Clock:Advance(DeltaTime, function(Step) self:_Step(Step) end)
    end)
    self.Cleanup:Add(self.Connection)
end
function SimulationService:Stop()
    self.Running = false
    if self.Cleanup then self.Cleanup:Destroy() self.Cleanup = Cleanup.new() end
    self.Connection = nil
end
function SimulationService:GetMetrics()
    return { Tick = self.Clock.Tick, Time = self.Clock.Time, CreatureCount = self.Dependencies.Creatures:Count(), Profiles = self.Profiler:Snapshot() }
end
function SimulationService:Destroy()
    self:Stop()
end
return SimulationService
