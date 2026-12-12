//! the exhaustive walks: every reachable state of a logic checked, a proof, not a sample

const sim = @import("sim");

pub const center = [2]f32{ 48 * 16, 32 * 16 };
pub const empty: sim.grid.Tiles.Solid = @splat(false);
pub const Fail = error{Invariant};

test {
    _ = @import("walks/player.zig");
    _ = @import("walks/mobs.zig");
    _ = @import("walks/cards.zig");
    _ = @import("walks/worn.zig");
}
