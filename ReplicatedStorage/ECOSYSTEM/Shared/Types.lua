export type Needs = { Hunger: number, Thirst: number, Energy: number, Safety: number, Social: number }
export type Genetics = { Speed: number, Size: number, Metabolism: number, Resilience: number, Awareness: number, Fertility: number }
export type CreatureState = { Id: number, Species: string, Position: Vector3, Velocity: Vector3, Health: number, Energy: number, Age: number, Hunger: number, Thirst: number, State: string, TargetId: number?, TargetPosition: Vector3?, Genetics: Genetics, TerritoryId: number?, Parents: {number}, LastReproduced: number, Stress: number, Alive: boolean }
export type ResourceState = { Id: number, Kind: string, Position: Vector3, Amount: number, Capacity: number, Regeneration: number, Quality: number, RegionId: number? }
export type ClimateState = { Temperature: number, Rainfall: number, Humidity: number, Wind: Vector3, Season: string, Tick: number }
export type SpeciesDefinition = { Name: string, Diet: {string}, PreferredResources: {string}, Predators: {string}, Prey: {string}, Sociality: number, Territoriality: number, MaturityAge: number, Lifespan: number, ReproductionRate: number, BaseHealth: number, BaseSpeed: number, BaseMetabolism: number, TemperatureRange: {number}, WaterNeed: number, GroupSize: number }
export type Decision = { Behavior: string, Score: number, TargetId: number?, TargetPosition: Vector3?, Reason: string }
export type Territory = { Id: number, OwnerSpecies: string, Center: Vector3, Radius: number, Pressure: number, Population: number, Resources: {[string]: number} }
return {}
