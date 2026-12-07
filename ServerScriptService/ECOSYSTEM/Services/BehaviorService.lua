local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local BehaviorCatalog = require(Shared.Catalogs.BehaviorCatalog)
local Constants = require(Shared.Constants)
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local BehaviorService = {}
BehaviorService.__index = BehaviorService
function BehaviorService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Decisions = Dependencies.Decisions, Resources = Dependencies.Resources, Events = Dependencies.Events, Timer = 0 }, BehaviorService)
end
function BehaviorService:_Apply(Creature, Decision)
    local Definition = BehaviorCatalog[Decision.Behavior]
    if Definition and Definition.RequiresTarget and not Decision.TargetId and not Decision.TargetPosition then
        Decision = { Behavior = "Explore", TargetPosition = Creature.Position + Vector3.new(24, 0, -18), Score = 0.1, Reason = "No valid behavior target" }
    end
    local Previous = Creature.State
    Creature.State = Decision.Behavior
    Creature.TargetId = Decision.TargetId
    Creature.TargetPosition = Decision.TargetPosition
    Creature.DecisionReason = Decision.Reason
    Creature.DecisionScore = Decision.Score
    if Previous ~= Creature.State then self.Events:Publish("BehaviorChanged", Creature, Previous, Creature.State, Decision.Reason) end
end
function BehaviorService:_Perform(Creature, DeltaTime)
    local State = Creature.State
    local Definition = SpeciesCatalog[Creature.Species]
    if State == "Forage" or State == "Hunt" then
        if State == "Hunt" then
            local Target = Creature.TargetId and self.Creatures:Get(Creature.TargetId)
            if Target and (Target.Position - Creature.Position).Magnitude < 5 then self.Events:Publish("HuntContact", Creature, Target) end
        else
            local Resource = Creature.TargetPosition and self.Resources:FindNearest(Creature.Position, Definition.PreferredResources, 9)
            if Resource then
                local Amount = self.Resources:Consume(Resource.Id, 1.4 * DeltaTime)
                Creature.Hunger = math.max(0, Creature.Hunger - Amount * 1.7)
                Creature.Energy = math.min(100, Creature.Energy + Amount * 0.22)
            end
        end
    elseif State == "Drink" then
        local Water = self.Resources:FindNearest(Creature.Position, { "Water" }, 8)
        if Water then
            local Amount = self.Resources:Consume(Water.Id, 2.1 * DeltaTime)
            Creature.Thirst = math.max(0, Creature.Thirst - Amount * 2.4)
            Creature.Stress = math.max(0, Creature.Stress - Amount * 0.15)
        end
    elseif State == "Rest" or State == "Idle" or State == "Socialize" then
        Creature.Energy = math.min(100, Creature.Energy + (State == "Rest" and Constants.Creature.EnergyRecovery * 1.5 or Constants.Creature.EnergyRecovery * 0.42) * DeltaTime)
        Creature.Stress = math.max(0, Creature.Stress - 1.1 * DeltaTime)
    elseif State == "Flee" or State == "Defend" then
        Creature.Energy = math.max(0, Creature.Energy - 1.3 * DeltaTime)
        Creature.Stress = math.min(100, Creature.Stress + 0.4 * DeltaTime)
    elseif State == "Migrate" or State == "Explore" then
        Creature.Energy = math.max(0, Creature.Energy - 0.28 * DeltaTime)
    end
    local Cost = BehaviorCatalog[State] and BehaviorCatalog[State].EnergyCost or 0
    if Cost > 0 then Creature.Energy = math.max(0, Creature.Energy - Cost * DeltaTime) end
end
function BehaviorService:Step(DeltaTime)
    self.Timer += DeltaTime
    for _, Creature in self.Creatures:GetAll() do
        if self.Timer >= Constants.Simulation.DecisionStep or not Creature.State then
            local Decision = self.Decisions:Evaluate(Creature)
            self:_Apply(Creature, Decision)
            Creature.LastDecision = os.clock()
        end
        self:_Perform(Creature, DeltaTime)
    end
    if self.Timer >= Constants.Simulation.DecisionStep then self.Timer = 0 end
end
return BehaviorService
