local MathUtil = {}
function MathUtil.Clamp(Value: number, Minimum: number, Maximum: number): number
    return math.max(Minimum, math.min(Maximum, Value))
end
function MathUtil.Lerp(First: number, Second: number, Alpha: number): number
    return First + (Second - First) * MathUtil.Clamp(Alpha, 0, 1)
end
function MathUtil.InverseLerp(First: number, Second: number, Value: number): number
    if First == Second then return 0 end
    return MathUtil.Clamp((Value - First) / (Second - First), 0, 1)
end
function MathUtil.DistanceSquared(First: Vector3, Second: Vector3): number
    local Delta = First - Second
    return Delta:Dot(Delta)
end
function MathUtil.Direction(Origin: Vector3, Destination: Vector3): Vector3
    local Difference = Destination - Origin
    return Difference.Magnitude > 0.001 and Difference.Unit or Vector3.zero
end
function MathUtil.AngleFactor(First: Vector3, Second: Vector3): number
    if First.Magnitude < 0.001 or Second.Magnitude < 0.001 then return 0 end
    return (First.Unit:Dot(Second.Unit) + 1) * 0.5
end
function MathUtil.WeightedMean(Values: {{Value: number, Weight: number}}): number
    local Total, Weight = 0, 0
    for _, Entry in Values do
        Total += Entry.Value * Entry.Weight
        Weight += Entry.Weight
    end
    return Weight > 0 and Total / Weight or 0
end
function MathUtil.SmoothStep(Value: number): number
    local Clamped = MathUtil.Clamp(Value, 0, 1)
    return Clamped * Clamped * (3 - 2 * Clamped)
end
function MathUtil.RotateToward(Current: Vector3, Desired: Vector3, MaximumRadians: number): Vector3
    if Current.Magnitude < 0.001 then return Desired.Unit end
    if Desired.Magnitude < 0.001 then return Current.Unit end
    local A, B = Current.Unit, Desired.Unit
    local Dot = MathUtil.Clamp(A:Dot(B), -1, 1)
    local Angle = math.acos(Dot)
    if Angle <= MaximumRadians then return B end
    local Alpha = MaximumRadians / Angle
    return (A:Lerp(B, Alpha)).Unit
end
return MathUtil
