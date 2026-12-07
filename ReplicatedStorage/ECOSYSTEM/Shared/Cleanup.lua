local Cleanup = {}
Cleanup.__index = Cleanup
function Cleanup.new()
    return setmetatable({ Tasks = {}, Destroyed = false }, Cleanup)
end
function Cleanup:Add(TaskValue)
    assert(not self.Destroyed, "Cleanup is destroyed")
    table.insert(self.Tasks, TaskValue)
    return TaskValue
end
function Cleanup:Remove(TaskValue)
    for Index = #self.Tasks, 1, -1 do
        if self.Tasks[Index] == TaskValue then table.remove(self.Tasks, Index) return true end
    end
    return false
end
function Cleanup:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    for Index = #self.Tasks, 1, -1 do
        local TaskValue = self.Tasks[Index]
        if typeof(TaskValue) == "RBXScriptConnection" then
            TaskValue:Disconnect()
        elseif type(TaskValue) == "function" then
            TaskValue()
        elseif type(TaskValue) == "table" and TaskValue.Disconnect then
            TaskValue:Disconnect()
        elseif type(TaskValue) == "table" and TaskValue.Destroy then
            TaskValue:Destroy()
        elseif type(TaskValue) == "thread" then
            task.cancel(TaskValue)
        end
    end
    table.clear(self.Tasks)
end
return Cleanup
