local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local InteractionCatalog = require(Shared.Catalogs.InteractionCatalog)
local SocialService = {}
SocialService.__index = SocialService
function SocialService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Spatial = Dependencies.Spatial, Events = Dependencies.Events, Timer = 0 }, SocialService)
end
function SocialService:_Evaluate(Creature)
    local Definition = SpeciesCatalog[Creature.Species]
    local Nearby = self.Spatial:Query(Creature.Position, 72)
    local Members = {}
    local Center = Vector3.zero
    local ThreatPressure = 0
    local CrossSpeciesAffinity = 0
    local CrossSpeciesCompetition = 0
    for _, Entry in Nearby do
        local Other = Entry.Value
        if Other.Id ~= Creature.Id then
            local Distance = (Other.Position - Creature.Position).Magnitude
            local Relation = InteractionCatalog[Creature.Species] and InteractionCatalog[Creature.Species][Other.Species]
            if Other.Species == Creature.Species then
                table.insert(Members, Other)
                Center += Other.Position
            elseif Relation then
                local Influence = math.clamp(1 - Distance / 72, 0, 1)
                ThreatPressure += (Relation.Threat or 0) * Influence
                CrossSpeciesAffinity += (Relation.Affinity or 0) * Influence
                CrossSpeciesCompetition += (Relation.Competition or 0) * Influence
            end
        end
    end
    local Count = #Members + 1
    local Cohesion = 0
    if #Members > 0 then
        Center /= #Members
        local Spread = 0
        for _, Member in Members do Spread += (Member.Position - Center).Magnitude end
        Spread /= #Members
        Cohesion = math.clamp(1 - Spread / 72, 0, 1)
    end
    local Isolation = math.clamp(1 - (#Members / math.max(1, Definition.GroupSize)), 0, 1)
    Creature.GroupCount = Count
    Creature.GroupCohesion = Cohesion
    Creature.GroupIsolation = Isolation
    Creature.GroupThreat = ThreatPressure
    Creature.CrossSpeciesAffinity = math.clamp(CrossSpeciesAffinity, -1, 1)
    Creature.CrossSpeciesCompetition = math.clamp(CrossSpeciesCompetition, 0, 2)
    Creature.GroupCenter = #Members > 0 and Center or Creature.Position
    local Leader = Creature
    for _, Member in Members do
        local Score = Member.Health * 0.35 + Member.Age * 0.08 + Member.Genetics.Awareness * 18
        local LeaderScore = Leader.Health * 0.35 + Leader.Age * 0.08 + Leader.Genetics.Awareness * 18
        if Score > LeaderScore then Leader = Member end
    end
    Creature.GroupLeaderId = Leader.Id
    if ThreatPressure > 0.35 and Definition.Sociality > 0.35 then
        Creature.AlarmUntil = os.clock() + 3.5
        Creature.AlarmPosition = Creature.Position
        self.Events:Publish("GroupAlarm", Creature, ThreatPressure)
    end
    for _, Member in Members do
        local Existing = Creature.SocialBond[Member.Id] or 0
        local DistanceFactor = math.clamp(1 - (Member.Position - Creature.Position).Magnitude / 72, 0, 1)
        local BondChange = (Cohesion * DistanceFactor * Definition.Sociality - 0.12) * 0.012
        Creature.SocialBond[Member.Id] = math.clamp(Existing + BondChange, -1, 1)
    end
end
function SocialService:Step(DeltaTime)
    self.Timer += DeltaTime
    if self.Timer < 2.4 then return end
    self.Timer = 0
    for _, Creature in self.Creatures:GetAll() do self:_Evaluate(Creature) end
end
function SocialService:GetIsolation(Creature)
    return Creature.GroupIsolation or 1
end
function SocialService:GetCohesion(Creature)
    return Creature.GroupCohesion or 0
end
function SocialService:GetLeader(Creature)
    return Creature.GroupLeaderId and self.Creatures:Get(Creature.GroupLeaderId) or Creature
end
return SocialService
