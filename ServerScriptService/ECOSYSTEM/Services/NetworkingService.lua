local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local Validation = require(Shared.Validation)
local Constants = require(Shared.Constants)
local NetworkingService = {}
NetworkingService.__index = NetworkingService
function NetworkingService.new(Dependencies)
    local self = setmetatable({}, NetworkingService)
    self.Creatures = Dependencies.Creatures
    self.Population = Dependencies.Population
    self.Climate = Dependencies.Climate
    self.Timer = 0
    self.InspectCooldown = {}
    self.Folder = ReplicatedStorage:FindFirstChild("EcosystemRemotes") or Instance.new("Folder")
    self.Folder.Name = "EcosystemRemotes"
    self.Folder.Parent = ReplicatedStorage
    self.StateEvent = self.Folder:FindFirstChild("WorldState") or Instance.new("RemoteEvent")
    self.StateEvent.Name = "WorldState"
    self.StateEvent.Parent = self.Folder
    self.InspectFunction = self.Folder:FindFirstChild("InspectCreature") or Instance.new("RemoteFunction")
    self.InspectFunction.Name = "InspectCreature"
    self.InspectFunction.Parent = self.Folder
    self.InspectFunction.OnServerInvoke = function(Player, CreatureId)
        if not Validation.IsBounded(CreatureId, 1, 100000000) then return nil end
        local Now = os.clock()
        if Now - (self.InspectCooldown[Player.UserId] or 0) < 0.35 then return nil end
        self.InspectCooldown[Player.UserId] = Now
        local Creature = self.Creatures:Get(CreatureId)
        if not Creature or not Creature.Alive then return nil end
        local Character = Player.Character
        local Root = Character and Character:FindFirstChild("HumanoidRootPart")
        if not Root or (Root.Position - Creature.Position).Magnitude > Constants.Network.MaximumDistance then return nil end
        return { Id = Creature.Id, Species = Creature.Species, State = Creature.State, Health = math.floor(Creature.Health), Energy = math.floor(Creature.Energy), Age = math.floor(Creature.Age), Hunger = math.floor(Creature.Hunger), Thirst = math.floor(Creature.Thirst), Stress = math.floor(Creature.Stress) }
    end
    return self
end
function NetworkingService:_Serialize(Creature)
    return { Id = Creature.Id, Species = Creature.Species, Position = Creature.Position, State = Creature.State, Health = math.floor(Creature.Health), Energy = math.floor(Creature.Energy) }
end
function NetworkingService:Step(DeltaTime)
    self.Timer += DeltaTime
    if self.Timer < Constants.Simulation.ReplicationStep then return end
    local Elapsed = self.Timer
    self.Timer = 0
    local Now = os.clock()
    local Batch = {}
    for _, Creature in self.Creatures:GetAll() do
        if Creature.Model and Creature.Model.PrimaryPart then
            table.insert(Batch, self:_Serialize(Creature))
            if #Batch >= Constants.Network.MaximumBatch then
                self.StateEvent:FireAllClients("Creatures", Batch)
                Batch = {}
            end
        end
    end
    if #Batch > 0 then self.StateEvent:FireAllClients("Creatures", Batch) end
    if math.floor(Now * 2) ~= math.floor((Now - Elapsed) * 2) then
        self.StateEvent:FireAllClients("Environment", self.Climate.Current, self.Population:GetSnapshot())
    end
end
return NetworkingService
