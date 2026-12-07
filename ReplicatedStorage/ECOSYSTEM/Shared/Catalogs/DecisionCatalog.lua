local Constants = require(script.Parent.Parent.Constants)
return {
    Hunger = { Behavior = "Forage", Threshold = 35, Weight = 1.1 },
    Thirst = { Behavior = "Drink", Threshold = 32, Weight = 1.3 },
    Exhaustion = { Behavior = "Rest", Threshold = Constants.Creature.RestThreshold, Weight = 0.9 },
    Danger = { Behavior = "Flee", Threshold = 0.2, Weight = 2.2 },
    Opportunity = { Behavior = "Forage", Threshold = 0.55, Weight = 0.8 },
    Social = { Behavior = "Socialize", Threshold = 25, Weight = 0.8 },
    Exploration = { Behavior = "Explore", Threshold = 0, Weight = 0.12 },
}
