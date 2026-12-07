local Signal = {}
Signal.__index = Signal
function Signal.new()
    return setmetatable({ Connections = {}, Destroyed = false }, Signal)
end
function Signal:Connect(Callback)
    assert(not self.Destroyed, "Signal is destroyed")
    local Connection = { Connected = true, Callback = Callback }
    function Connection:Disconnect()
        self.Connected = false
        self.Callback = nil
    end
    table.insert(self.Connections, Connection)
    return Connection
end
function Signal:Once(Callback)
    local Connection
    Connection = self:Connect(function(...)
        Connection:Disconnect()
        Callback(...)
    end)
    return Connection
end
function Signal:Fire(...)
    if self.Destroyed then return end
    local Arguments = table.pack(...)
    for _, Connection in self.Connections do
        if Connection.Connected and Connection.Callback then
            task.spawn(Connection.Callback, table.unpack(Arguments, 1, Arguments.n))
        end
    end
    self:_Compact()
end
function Signal:_Compact()
    for Index = #self.Connections, 1, -1 do
        if not self.Connections[Index].Connected then table.remove(self.Connections, Index) end
    end
end
function Signal:Wait()
    local Thread = coroutine.running()
    local Connection
    Connection = self:Once(function(...) task.spawn(Thread, ...) end)
    return coroutine.yield()
end
function Signal:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    for _, Connection in self.Connections do Connection:Disconnect() end
    table.clear(self.Connections)
end
return Signal
