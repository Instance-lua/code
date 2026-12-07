local SimulationClock = {}
SimulationClock.__index = SimulationClock
function SimulationClock.new(Step: number, MaximumDelta: number)
    return setmetatable({ Step = Step, MaximumDelta = MaximumDelta, Accumulator = 0, Tick = 0, Time = 0, Paused = false }, SimulationClock)
end
function SimulationClock:Advance(DeltaTime: number, Callback)
    if self.Paused then return 0 end
    self.Accumulator += math.min(DeltaTime, self.MaximumDelta)
    local Steps = 0
    while self.Accumulator >= self.Step do
        self.Accumulator -= self.Step
        self.Tick += 1
        self.Time += self.Step
        Callback(self.Step, self.Tick, self.Time)
        Steps += 1
        if Steps >= 5 then self.Accumulator = math.min(self.Accumulator, self.Step) break end
    end
    return Steps
end
function SimulationClock:SetPaused(Paused: boolean)
    self.Paused = Paused
end
function SimulationClock:Alpha(): number
    return self.Accumulator / self.Step
end
return SimulationClock
