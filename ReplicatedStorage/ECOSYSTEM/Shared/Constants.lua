local Constants = {
    Simulation = { Step = 0.25, ClimateStep = 12, ResourceStep = 8, PopulationStep = 18, DecisionStep = 1.2, ReplicationStep = 0.5, MaximumDelta = 0.5 },
    World = { CellSize = 48, QueryRadius = 135, SpawnRadius = 400, MaximumCreatures = 260, MaximumResources = 420 },
    Creature = { HungerRate = 0.42, ThirstRate = 0.58, EnergyRecovery = 2.8, RestThreshold = 24, CriticalHealth = 18, StressDecay = 0.7, ReproductionCooldown = 85, MinimumReproductionHealth = 68, MinimumReproductionEnergy = 62 },
    Resource = { MinimumAmount = 0.05, DepletionEventThreshold = 0.12 },
    Climate = { TemperatureMinimum = -12, TemperatureMaximum = 38, RainfallMinimum = 0, RainfallMaximum = 1 },
    Network = { MaximumBatch = 70, MaximumDistance = 90 },
    Territory = { MinimumRadius = 42, MaximumRadius = 210, PressureScale = 0.025 },
}
return Constants
