//! what the held class makes of a blow before it lands: its damage, a back hit, its own sound

damage: u16,
back: bool = false,
/// null: the class's own hit (fight/hit.zig sounds_of)
sound: ?@import("recipe").Id = null,
/// the move is heard already, whoever it meets
quiet: bool = false,
