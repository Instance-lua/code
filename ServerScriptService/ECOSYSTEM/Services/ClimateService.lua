local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.ECOSYSTEM.Shared
local ClimateCatalog = require(Shared.Catalogs.ClimateCatalog)
local MathUtil = require(Shared.MathUtil)
local Constants = require(Shared.Constants)
local ClimateService = {}
ClimateService.__index = ClimateService
function ClimateService.new(Dependencies)
    return setmetatable({ Generator = Dependencies.Generator, Events = Dependencies.Events, Enabled = not Dependencies.Configuration or Dependencies.Configuration.EnableWeather, Time = 0, Tick = 0, SeasonNames = { "Spring", "Summer", "Autumn", "Winter" }, Current = { Temperature = 17, Rainfall = 0.6, Humidity = 0.6, Wind = Vector3.zero, Season = "Spring", ResourceMultiplier = 1, Tick = 0 } }, ClimateService)
end
function ClimateService:Step(DeltaTime: number)
    if not self.Enabled then return self.Current end
    self.Time += DeltaTime
    self.Tick += 1
    local SeasonPosition = (self.Time / 240) % 4
    local Index = math.floor(SeasonPosition) + 1
    local Name = self.SeasonNames[Index]
    local Definition = ClimateCatalog[Name]
    local Phase = SeasonPosition % 1
    local Variation = math.sin(self.Time * 0.017) * 3.4 + self.Generator:NextNumber(-0.45, 0.45)
    local PreviousSeason = self.Current.Season
    self.Current.Temperature = MathUtil.Clamp(Definition.Temperature + Variation, Constants.Climate.TemperatureMinimum, Constants.Climate.TemperatureMaximum)
    self.Current.Rainfall = MathUtil.Clamp(Definition.Rainfall + math.sin(self.Time * 0.009) * 0.16, Constants.Climate.RainfallMinimum, Constants.Climate.RainfallMaximum)
    self.Current.Humidity = MathUtil.Clamp(Definition.Humidity + self.Current.Rainfall * 0.18 - math.max(0, self.Current.Temperature - 24) * 0.009, 0.08, 0.98)
    self.Current.Wind = Vector3.new(math.sin(self.Time * 0.021), 0, math.cos(self.Time * 0.016)) * (2 + Phase * 5)
    self.Current.Season = Name
    self.Current.ResourceMultiplier = Definition.ResourceMultiplier
    self.Current.Tick = self.Tick
    if PreviousSeason ~= Name or self.Tick % 5 == 0 then self.Events:Publish("ClimateChanged", self.Current) end
    return self.Current
end
function ClimateService:GetStress(SpeciesDefinition)
    local Temperature = self.Current.Temperature
    local Minimum, Maximum = SpeciesDefinition.TemperatureRange[1], SpeciesDefinition.TemperatureRange[2]
    if Temperature < Minimum then return math.clamp((Minimum - Temperature) / 18, 0, 1) end
    if Temperature > Maximum then return math.clamp((Temperature - Maximum) / 16, 0, 1) end
    return 0
end
return ClimateService
