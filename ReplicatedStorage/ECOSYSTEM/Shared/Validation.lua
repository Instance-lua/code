local Validation = {}
function Validation.IsFinite(Number: number): boolean
    return Number == Number and Number > -math.huge and Number < math.huge
end
function Validation.IsVector3(Value): boolean
    return typeof(Value) == "Vector3" and Validation.IsFinite(Value.X) and Validation.IsFinite(Value.Y) and Validation.IsFinite(Value.Z)
end
function Validation.IsBounded(Number: number, Minimum: number, Maximum: number): boolean
    return Validation.IsFinite(Number) and Number >= Minimum and Number <= Maximum
end
function Validation.HasKeys(Value, Keys: {string}): boolean
    if type(Value) ~= "table" then return false end
    for _, Key in Keys do if Value[Key] == nil then return false end end
    return true
end
function Validation.IsInstanceOf(Value, ClassName: string): boolean
    return typeof(Value) == "Instance" and Value:IsA(ClassName)
end
return Validation
