local Runtime = {}
Runtime.Dependencies = nil
Runtime.Simulation = nil
function Runtime.Set(Dependencies, Simulation)
    Runtime.Dependencies = Dependencies
    Runtime.Simulation = Simulation
end
function Runtime.Get()
    return Runtime.Dependencies, Runtime.Simulation
end
function Runtime.Clear()
    Runtime.Dependencies = nil
    Runtime.Simulation = nil
end
return Runtime
