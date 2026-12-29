//! what the current swing already hit, so a blade out for many ticks hits each thing once

const Mobs = @import("../entity/Mobs.zig");

// Shears' off hand cutting again (system/weapon/Shears.zig)
second: bool = false,
landed: bool = false,
// the ticks a rock last rang: under what flew, under what he holds
rang: [2]?u32 = @splat(null),
kicked: bool = false,
mobs: Mobs.Set = .empty,
