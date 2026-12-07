local RandomUtil = {}
function RandomUtil.Create(Seed: number?): Random
    return Random.new(Seed)
end
function RandomUtil.Range(Generator: Random, Minimum: number, Maximum: number): number
    return Generator:NextNumber(Minimum, Maximum)
end
function RandomUtil.Choose<T>(Generator: Random, Values: {T}): T?
    if #Values == 0 then return nil end
    return Values[Generator:NextInteger(1, #Values)]
end
function RandomUtil.Weighted<T>(Generator: Random, Entries: {{Value: T, Weight: number}}): T?
    local Total = 0
    for _, Entry in Entries do Total += math.max(0, Entry.Weight) end
    if Total <= 0 then return nil end
    local Roll = Generator:NextNumber(0, Total)
    for _, Entry in Entries do
        Roll -= math.max(0, Entry.Weight)
        if Roll <= 0 then return Entry.Value end
    end
    return Entries[#Entries].Value
end
function RandomUtil.Mutate(Generator: Random, Value: number, Amount: number, Minimum: number, Maximum: number): number
    return math.clamp(Value + Generator:NextNumber(-Amount, Amount), Minimum, Maximum)
end
return RandomUtil
