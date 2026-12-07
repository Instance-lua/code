local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local SpeciesCatalog = require(Shared.Catalogs.SpeciesCatalog)
local HabitatService = {}
HabitatService.__index = HabitatService
function HabitatService.new(Dependencies)
    return setmetatable({ Resources = Dependencies.Resources, Climate = Dependencies.Climate, Territories = Dependencies.Territories, Cache = {}, CacheDuration = 7 }, HabitatService)
end
function HabitatService:_Cell(Position)
    return tostring(math.floor(Position.X / 64)) .. ":" .. tostring(math.floor(Position.Z / 64))
end
function HabitatService:Evaluate(Species, Position)
    local Key = Species .. ":" .. self:_Cell(Position)
    local Cached = self.Cache[Key]
    if Cached and os.clock() - Cached.Time < self.CacheDuration then return Cached.Score end
    local Definition = SpeciesCatalog[Species]
    local Food, Water, Minerals, Competition = 0, 0, 0, 0
    for _, Resource in self.Resources.Resources do
        local Distance = (Resource.Position - Position).Magnitude
        if Distance < 145 then
            local Influence = 1 - Distance / 145
            if table.find(Definition.PreferredResources, Resource.Kind) then Food += Resource.Amount * Influence end
            if Resource.Kind == "Water" then Water += Resource.Amount * Influence end
            if Resource.Kind == "Mineral" then Minerals += Resource.Amount * Influence end
        end
    end
    for OtherSpecies, Territory in self.Territories.Territories do
        if OtherSpecies ~= Species then
            local Distance = (Territory.Center - Position).Magnitude
            if Distance < Territory.Radius then Competition += Territory.Pressure * (1 - Distance / Territory.Radius) * 0.12 end
        end
    end
    local Temperature = self.Climate.Current.Temperature
    local Minimum, Maximum = Definition.TemperatureRange[1], Definition.TemperatureRange[2]
    local Thermal = Temperature < Minimum and 1 - math.clamp((Minimum - Temperature) / 20, 0, 1) or Temperature > Maximum and 1 - math.clamp((Temperature - Maximum) / 18, 0, 1) or 1
    local Score = math.clamp(Food / 230, 0, 1) * 0.44 + math.clamp(Water / 115, 0, 1) * 0.31 + math.clamp(Minerals / 55, 0, 1) * 0.08 + Thermal * 0.17 - Competition
    Score = math.clamp(Score, 0, 1)
    self.Cache[Key] = { Score = Score, Time = os.clock() }
    return Score
end
function HabitatService:BestNearby(Species, Origin, Radius, Generator)
    local Best, BestScore = nil, -math.huge
    for Index = 1, 18 do
        local Angle = (Index / 18) * math.pi * 2
        local Distance = Radius * (0.3 + Generator:NextNumber() * 0.7)
        local Candidate = Origin + Vector3.new(math.cos(Angle) * Distance, 0, math.sin(Angle) * Distance)
        local Score = self:Evaluate(Species, Candidate)
        if Score > BestScore then Best, BestScore = Candidate, Score end
    end
    return Best, BestScore
end
function HabitatService:Invalidate()
    table.clear(self.Cache)
end
return HabitatService
