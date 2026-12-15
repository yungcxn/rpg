//! what the current swing has already hit, so a blade out for many ticks hits each thing once;
// second: Shears' off hand cutting again (system/weapon/Shears.zig)

const EntityMobs = @import("../entity/Mobs.zig");

second: bool = false,
landed: bool = false,
rang: bool = false,
kicked: bool = false,
mobs: EntityMobs.Set = .empty,
