//! what the current swing already hit, so a blade out for many ticks hits each thing once

const Mobs = @import("../entity/Mobs.zig");

// Shears' off hand cutting again (system/weapon/Shears.zig)
second: bool = false,
landed: bool = false,
rang: bool = false,
kicked: bool = false,
mobs: Mobs.Set = .empty,
