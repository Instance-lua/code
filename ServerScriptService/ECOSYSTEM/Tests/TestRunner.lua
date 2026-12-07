local Tests = script.Parent
local CatalogTests = require(Tests.CatalogTests)
local IntegrationTests = require(Tests.IntegrationTests)
local TestRunner = {}
function TestRunner.Run(Dependencies)
    local Results = {}
    local Started = os.clock()
    Results.CatalogAssertions = CatalogTests.Run()
    Results.IntegrationAssertions = IntegrationTests.Run(Dependencies)
    Results.Duration = os.clock() - Started
    Results.Passed = Results.CatalogAssertions + Results.IntegrationAssertions
    return Results
end
return TestRunner
