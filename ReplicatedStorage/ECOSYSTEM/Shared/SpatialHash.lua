local SpatialHash = {}
SpatialHash.__index = SpatialHash
function SpatialHash.new(CellSize: number)
    assert(CellSize > 0, "Cell size must be positive")
    return setmetatable({ CellSize = CellSize, Cells = {}, Membership = {} }, SpatialHash)
end
function SpatialHash:_Coordinates(Position: Vector3)
    return math.floor(Position.X / self.CellSize), math.floor(Position.Y / self.CellSize), math.floor(Position.Z / self.CellSize)
end
function SpatialHash:_Key(X: number, Y: number, Z: number): string
    return tostring(X) .. ":" .. tostring(Y) .. ":" .. tostring(Z)
end
function SpatialHash:Insert(Id: number, Position: Vector3, Value)
    self:Remove(Id)
    local X, Y, Z = self:_Coordinates(Position)
    local Key = self:_Key(X, Y, Z)
    self.Cells[Key] = self.Cells[Key] or {}
    self.Cells[Key][Id] = { Position = Position, Value = Value }
    self.Membership[Id] = Key
end
function SpatialHash:Remove(Id: number)
    local Key = self.Membership[Id]
    if not Key then return end
    local Cell = self.Cells[Key]
    if Cell then
        Cell[Id] = nil
        if next(Cell) == nil then self.Cells[Key] = nil end
    end
    self.Membership[Id] = nil
end
function SpatialHash:Query(Position: Vector3, Radius: number)
    local Results = {}
    local MinX, MinY, MinZ = self:_Coordinates(Position - Vector3.one * Radius)
    local MaxX, MaxY, MaxZ = self:_Coordinates(Position + Vector3.one * Radius)
    local RadiusSquared = Radius * Radius
    for X = MinX, MaxX do
        for Y = MinY, MaxY do
            for Z = MinZ, MaxZ do
                local Cell = self.Cells[self:_Key(X, Y, Z)]
                if Cell then
                    for Id, Entry in Cell do
                        if (Entry.Position - Position):Dot(Entry.Position - Position) <= RadiusSquared then
                            table.insert(Results, { Id = Id, Value = Entry.Value, Position = Entry.Position })
                        end
                    end
                end
            end
        end
    end
    return Results
end
function SpatialHash:Clear()
    table.clear(self.Cells)
    table.clear(self.Membership)
end
function SpatialHash:Count(): number
    local Count = 0
    for _ in self.Membership do Count += 1 end
    return Count
end
return SpatialHash
