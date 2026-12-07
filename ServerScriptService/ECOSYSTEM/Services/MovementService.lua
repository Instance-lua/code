local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local MovementService = {}
MovementService.__index = MovementService
function MovementService.new(Dependencies)
    return setmetatable({ Creatures = Dependencies.Creatures, Steering = Dependencies.Steering, Climate = Dependencies.Climate }, MovementService)
end
function MovementService:Step(Creature, DeltaTime)
    if not Creature.Alive or not Creature.Model or not Creature.Model.PrimaryPart then return end
    local Destination = Creature.TargetPosition
    if Creature.State == "Flee" and Destination then
        local Difference = Creature.Position - Destination
        local Direction = Difference.Magnitude > 0.001 and Difference.Unit or Vector3.xAxis
        Destination = Creature.Position + Direction * 105
    end
    if not Destination then
        Creature.Velocity = Creature.Velocity:Lerp(Vector3.zero, math.clamp(DeltaTime * 2, 0, 1))
        return
    end
    local Definition = SpeciesCatalog[Creature.Species]
    local Direction = self.Steering:Compute(Creature, Destination)
    local Speed = Definition.BaseSpeed * Creature.Genetics.Speed
    if Creature.State == "Flee" then Speed *= 1.32 end
    if Creature.State == "Rest" then Speed *= 0.12 end
    if Creature.Energy < 15 then Speed *= 0.62 end
    local Wind = self.Climate.Current.Wind * 0.035
    local DesiredVelocity = Direction * Speed + Wind
    Creature.Velocity = Creature.Velocity:Lerp(DesiredVelocity, math.clamp(DeltaTime * 2.8, 0, 1))
    local NextPosition = Creature.Position + Creature.Velocity * DeltaTime
    Creature.Position = Vector3.new(math.clamp(NextPosition.X, -620, 620), 0, math.clamp(NextPosition.Z, -620, 620))
    local Facing = Creature.Velocity.Magnitude > 0.1 and Creature.Velocity.Unit or Direction
    local Pivot = Creature.Position + Vector3.new(0, 1.4, 0)
    Creature.Model:PivotTo(CFrame.lookAt(Pivot, Pivot + Facing))
end
function MovementService:StepAll(DeltaTime)
    for _, Creature in self.Creatures:GetAll() do self:Step(Creature, DeltaTime) end
end
return MovementService
