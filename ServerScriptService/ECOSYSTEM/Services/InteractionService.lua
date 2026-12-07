local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local InteractionCatalog = require(Shared.Catalogs.InteractionCatalog)
local InteractionService = {}
InteractionService.__index = InteractionService
function InteractionService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Spatial = Dependencies.Spatial, Events = Dependencies.Events, Generator = Dependencies.Generator, Timer = 0, EnablePredation = not Dependencies.Configuration or Dependencies.Configuration.EnablePredation }, InteractionService)
end
function InteractionService:_Predation(Hunter, Prey)
    if not Hunter.Alive or not Prey.Alive then return end
    local Relation = InteractionCatalog[Hunter.Species] and InteractionCatalog[Hunter.Species][Prey.Species]
    if not Relation or not Relation.Predation then return end
    local Success = (Hunter.Genetics.Speed * 0.36 + Hunter.Genetics.Awareness * 0.34 + Hunter.Energy / 300 + self.Generator:NextNumber(0, 0.3)) * Relation.Predation
    local Escape = Prey.Genetics.Speed * 0.42 + Prey.Genetics.Awareness * 0.22 + Prey.Energy / 340
    if Success > Escape then
        Hunter.Hunger = math.max(0, Hunter.Hunger - 52)
        Hunter.Energy = math.min(100, Hunter.Energy + 24)
        Hunter.Health = math.min(Hunter.MaximumHealth, Hunter.Health + 9)
        self.Creatures:Remove(Prey.Id, "Predation")
        self.Events:Publish("Predation", Hunter, Prey, true)
    else
        Hunter.Energy = math.max(0, Hunter.Energy - 8)
        Prey.Stress = math.min(100, Prey.Stress + 24)
        local EscapeDirection = Prey.Position - Hunter.Position
        EscapeDirection = EscapeDirection.Magnitude > 0.001 and EscapeDirection.Unit or Vector3.xAxis
        Prey.TargetPosition = Prey.Position + EscapeDirection * 75
        self.Events:Publish("Predation", Hunter, Prey, false)
    end
end
function InteractionService:_Social(Creature, Nearby)
    local Definition = SpeciesCatalog[Creature.Species]
    if Definition.Sociality < 0.3 then return end
    local Closest, Distance = nil, 18
    for _, Entry in Nearby do
        local Other = Entry.Value
        if Other.Id ~= Creature.Id and Other.Species == Creature.Species then
            local Current = (Other.Position - Creature.Position).Magnitude
            if Current < Distance then Closest, Distance = Other, Current end
        end
    end
    if Closest and os.clock() - Creature.LastInteraction > 12 then
        Creature.LastInteraction = os.clock()
        local Bond = Creature.SocialBond[Closest.Id] or 0
        Creature.SocialBond[Closest.Id] = math.clamp(Bond + 0.08, -1, 1)
        Closest.SocialBond[Creature.Id] = math.clamp((Closest.SocialBond[Creature.Id] or 0) + 0.05, -1, 1)
        Creature.Stress = math.max(0, Creature.Stress - Definition.Sociality * 2)
        self.Events:Publish("Interaction", Creature, Closest, "Social")
    end
end
function InteractionService:Step(DeltaTime)
    self.Timer += DeltaTime
    if self.Timer < 0.4 then return end
    self.Timer = 0
    local Processed = {}
    for _, Creature in self.Creatures:GetAll() do
        if Creature.Alive then
            local Nearby = self.Spatial:Query(Creature.Position, 12)
            self:_Social(Creature, Nearby)
            if self.EnablePredation and Creature.State == "Hunt" and Creature.TargetId then
                local Prey = self.Creatures:Get(Creature.TargetId)
                if Prey and not Processed[Prey.Id] and (Prey.Position - Creature.Position).Magnitude < 4.5 then
                    Processed[Prey.Id] = true
                    self:_Predation(Creature, Prey)
                end
            end
        end
    end
end
return InteractionService
