local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local MathUtil = require(Shared.MathUtil)
local SteeringService = {}
SteeringService.__index = SteeringService
function SteeringService.new(Dependencies)
    local Parameters = RaycastParams.new()
    Parameters.FilterType = Enum.RaycastFilterType.Exclude
    Parameters.FilterDescendantsInstances = { Workspace.EcosystemWorld.Creatures }
    Parameters.IgnoreWater = true
    return setmetatable({ Spatial = Dependencies.Spatial, Parameters = Parameters, SeparationRadius = 24, AlignmentRadius = 58, AvoidanceDistance = 18 }, SteeringService)
end
function SteeringService:_Flock(Creature, Nearby)
    local Separation = Vector3.zero
    local Alignment = Vector3.zero
    local Cohesion = Vector3.zero
    local Count = 0
    for _, Entry in Nearby do
        local Other = Entry.Value
        if Other.Id ~= Creature.Id and Other.Species == Creature.Species then
            local Difference = Creature.Position - Other.Position
            local Distance = Difference.Magnitude
            if Distance > 0.01 and Distance < self.SeparationRadius then
                Separation += Difference.Unit / math.max(1, Distance)
            end
            if Distance < self.AlignmentRadius then
                Alignment += Other.Velocity
                Cohesion += Other.Position
                Count += 1
            end
        end
    end
    if Count > 0 then
        Alignment /= Count
        Cohesion = MathUtil.Direction(Creature.Position, Cohesion / Count)
    end
    return Separation, Alignment, Cohesion
end
function SteeringService:_ObstacleAvoidance(Creature, Desired)
    if Desired.Magnitude < 0.001 then return Vector3.zero end
    local Origin = Creature.Position + Vector3.new(0, 2.2, 0)
    local Avoidance = Vector3.zero
    local Angles = { -0.62, -0.31, 0, 0.31, 0.62 }
    for _, Angle in Angles do
        local Direction = CFrame.fromAxisAngle(Vector3.yAxis, Angle):VectorToWorldSpace(Desired.Unit)
        local Hit = Workspace:Raycast(Origin, Direction * self.AvoidanceDistance, self.Parameters)
        if Hit then
            local Urgency = 1 - Hit.Distance / self.AvoidanceDistance
            Avoidance += Hit.Normal * Urgency
            Avoidance += Vector3.new(-Direction.Z, 0, Direction.X) * Urgency * (Angle == 0 and 0.4 or 0.12)
        end
    end
    return Avoidance
end
function SteeringService:Compute(Creature, Destination)
    local Desired = MathUtil.Direction(Creature.Position, Destination)
    if Desired.Magnitude < 0.001 then return Vector3.zero end
    local Nearby = self.Spatial:Query(Creature.Position, self.AlignmentRadius)
    local Separation, Alignment, Cohesion = self:_Flock(Creature, Nearby)
    local Avoidance = self:_ObstacleAvoidance(Creature, Desired)
    local GoalWeight = Creature.State == "Flee" and 1.8 or 1.25
    local SeparationWeight = Creature.State == "Flee" and 1.2 or 2.6
    local Combined = Desired * GoalWeight + Separation * SeparationWeight + Alignment * 0.16 + Cohesion * 0.38 + Avoidance * 2.3
    if Combined.Magnitude < 0.001 then return Desired end
    return Combined.Unit
end
function SteeringService:Destroy()
    self.Parameters.FilterDescendantsInstances = {}
end
return SteeringService
