return {
    Idle = { Priority = 0.05, EnergyCost = 0, RequiresTarget = false },
    Forage = { Priority = 0.4, EnergyCost = 0.12, RequiresTarget = true },
    Drink = { Priority = 0.7, EnergyCost = 0.08, RequiresTarget = true },
    Flee = { Priority = 1, EnergyCost = 0.7, RequiresTarget = true },
    Hunt = { Priority = 0.65, EnergyCost = 0.8, RequiresTarget = true },
    Rest = { Priority = 0.25, EnergyCost = -0.9, RequiresTarget = false },
    Migrate = { Priority = 0.35, EnergyCost = 0.3, RequiresTarget = true },
    Socialize = { Priority = 0.32, EnergyCost = 0.04, RequiresTarget = true },
    Defend = { Priority = 0.85, EnergyCost = 0.6, RequiresTarget = true },
    Explore = { Priority = 0.1, EnergyCost = 0.16, RequiresTarget = true },
}
