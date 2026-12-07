local Signal = require(script.Parent.Signal)
local EventBus = {}
EventBus.__index = EventBus
function EventBus.new()
    return setmetatable({ Channels = {}, Destroyed = false }, EventBus)
end
function EventBus:Get(EventName: string)
    assert(not self.Destroyed, "Event bus is destroyed")
    if not self.Channels[EventName] then self.Channels[EventName] = Signal.new() end
    return self.Channels[EventName]
end
function EventBus:Subscribe(EventName: string, Callback)
    return self:Get(EventName):Connect(Callback)
end
function EventBus:Publish(EventName: string, ...)
    local Channel = self.Channels[EventName]
    if Channel then Channel:Fire(...) end
end
function EventBus:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    for _, Channel in self.Channels do Channel:Destroy() end
    table.clear(self.Channels)
end
return EventBus
