//! what the held class makes of a blow before it lands: its damage, a back hit, its own sound

damage: u16,
back: bool = false,
/// null: the class's own hit (fight_hits.sounds_of)
sound: ?@import("recipes").Id = null,
