//! a landed blow on a mob, as the held class's cut hook gets it

const engine_fixed = @import("engine:fixed.zig");

mob: u8,
from: engine_fixed.Vec,
back: bool,
/// 0: clinked, rolled or turned off
taken: u16,
breaks: bool,
