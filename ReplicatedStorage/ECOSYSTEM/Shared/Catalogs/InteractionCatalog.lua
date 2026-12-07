return {
    Grazer = { Grazer = { Affinity = 0.45, Competition = 0.3 }, Forager = { Affinity = 0.5, Competition = 0.15 }, Stalker = { Affinity = -0.95, Threat = 1 }, Ravager = { Affinity = -1, Threat = 1 } },
    Stalker = { Stalker = { Affinity = 0.35, Competition = 0.4 }, Grazer = { Affinity = -0.9, Predation = 1 }, Forager = { Affinity = -0.75, Predation = 0.8 }, Ravager = { Affinity = -1, Threat = 1 } },
    Ravager = { Ravager = { Affinity = -0.2, Competition = 0.9 }, Grazer = { Affinity = -0.9, Predation = 1 }, Stalker = { Affinity = -0.85, Predation = 0.9 }, Forager = { Affinity = -0.95, Predation = 1 } },
    Forager = { Forager = { Affinity = 0.6, Competition = 0.25 }, Grazer = { Affinity = 0.2, Competition = 0.1 }, Stalker = { Affinity = -0.95, Threat = 1 }, Ravager = { Affinity = -1, Threat = 1 } },
}
