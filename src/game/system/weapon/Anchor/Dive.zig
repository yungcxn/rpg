//! the anchor under the grass: how deep, how fast, whom it holds

/// ticks since it went in
held: u32 = 0,
/// 1 earth, 2 water, 3 the black sea; 0: not in yet
stage: u2 = 0,
/// the tick the newest stage opened
staged_at: u32 = 0,
/// px a tick on the field
speed: [2]f32 = .{ 0, 0 },
/// the way it swims, `one` long
way: [2]f32 = .{ 1, 0 },
/// how much of the hump is up, 0 to 1, and how far it swells over that
hump: f32 = 0,
swell: f32 = 0,
/// the big one it stands under and tips back
tips: ?u8 = null,
/// ticks it stands still already
still: u16 = 0,
/// the tick of the last jerk through the chain
jerked_at: ?u32 = null,
/// how hard he leans against it, -1 to 3
strain: f32 = 0,
/// a big one was under him already: the first alone stops it, and it stood so long on it
tipped: bool = false,
tipping: u16 = 0,
/// he is at the chain's end
taut: bool = false,
/// plane px it has swum, and how many of them as the last slab broke
swum: f32 = 0,
slab_at: f32 = 0,
/// the small ones over it, `lifts` px at the hump's middle
riders: Mobs.Set = .empty,

const Mobs = @import("../../../entity/Mobs.zig");
