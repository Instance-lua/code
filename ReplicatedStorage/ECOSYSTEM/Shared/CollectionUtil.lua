local CollectionUtil = {}
function CollectionUtil.Count(Values): number
    local Count = 0
    for _ in Values do Count += 1 end
    return Count
end
function CollectionUtil.Values<T>(Values: {[any]: T}): {T}
    local Result = {}
    for _, Value in Values do table.insert(Result, Value) end
    return Result
end
function CollectionUtil.Keys<T>(Values: {[T]: any}): {T}
    local Result = {}
    for Key in Values do table.insert(Result, Key) end
    return Result
end
function CollectionUtil.ShallowCopy<T>(Values: {[any]: T}): {[any]: T}
    local Result = {}
    for Key, Value in Values do Result[Key] = Value end
    return Result
end
function CollectionUtil.Filter<T>(Values: {T}, Predicate: (T) -> boolean): {T}
    local Result = {}
    for _, Value in Values do if Predicate(Value) then table.insert(Result, Value) end end
    return Result
end
function CollectionUtil.Map<T, U>(Values: {T}, Transform: (T, number) -> U): {U}
    local Result = table.create(#Values)
    for Index, Value in Values do Result[Index] = Transform(Value, Index) end
    return Result
end
function CollectionUtil.RemoveWhere<T>(Values: {T}, Predicate: (T) -> boolean): number
    local Removed = 0
    for Index = #Values, 1, -1 do
        if Predicate(Values[Index]) then table.remove(Values, Index) Removed += 1 end
    end
    return Removed
end
function CollectionUtil.Merge<T>(First: {T}, Second: {T}): {T}
    local Result = table.create(#First + #Second)
    for _, Value in First do table.insert(Result, Value) end
    for _, Value in Second do table.insert(Result, Value) end
    return Result
end
return CollectionUtil
