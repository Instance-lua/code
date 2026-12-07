local Profiler = {}
Profiler.__index = Profiler
function Profiler.new()
    return setmetatable({ Samples = {}, Active = {} }, Profiler)
end
function Profiler:Begin(Name: string)
    self.Active[Name] = os.clock()
end
function Profiler:End(Name: string)
    local Started = self.Active[Name]
    if not Started then return 0 end
    local Elapsed = os.clock() - Started
    self.Active[Name] = nil
    local Sample = self.Samples[Name] or { Count = 0, Total = 0, Maximum = 0 }
    Sample.Count += 1
    Sample.Total += Elapsed
    Sample.Maximum = math.max(Sample.Maximum, Elapsed)
    self.Samples[Name] = Sample
    return Elapsed
end
function Profiler:Get(Name: string)
    local Sample = self.Samples[Name]
    if not Sample then return nil end
    return { Count = Sample.Count, Average = Sample.Total / Sample.Count, Maximum = Sample.Maximum, Total = Sample.Total }
end
function Profiler:Snapshot()
    local Result = {}
    for Name in self.Samples do Result[Name] = self:Get(Name) end
    return Result
end
return Profiler
