//! moving and changing sprites with the y they sort by

const std = @import("std");
const art = @import("../art/art.zig");
const overworld = @import("../world/overworld.zig");
const particles = @import("../fx/particles.zig");
const mobs_mod = @import("../entities/mobs/Mobs.zig");
const tripod = @import("mobs/tripod.zig");
const poise = @import("fight/poise.zig");
const fatigue = @import("fight/fatigue.zig");
const vampire = @import("player/vampire.zig");
const zaps = @import("fight/zaps.zig");
const thunder = @import("fight/thunder.zig");
const wellchain = @import("fight/wellchain.zig");

const Sorted = @This();
pub const Keyed = struct { s: art.Sprite, key: f32 };

pub const max = 192 + particles.max + mobs_mod.max * (2 * poise.bar_w + 2) +
    mobs_mod.max * fatigue.sprites_most + tripod.max_sprites + vampire.max_sprites +
    zaps.max_sprites + wellchain.max_sprites;

pub const ground_max = 192 + thunder.max_sprites;

items: [max]Keyed = undefined,
n: usize = 0,
ground: [ground_max]art.Sprite = undefined,
n_ground: usize = 0,

/// a flat sprite lying on the ground or standing for it: drawn with the flat props, under
/// every standing sprite, whatever its y
pub fn add_ground(d: *Sorted, s: art.Sprite) void {
    std.debug.assert(@as(art.Size, @bitCast(s.size)).flat);
    if (d.n_ground == ground_max) return;
    d.ground[d.n_ground] = s;
    d.n_ground += 1;
}

pub fn add(d: *Sorted, s: art.Sprite) void {
    d.add_keyed(s, overworld.bottom(s));
}

pub fn add_keyed(d: *Sorted, s: art.Sprite, key: f32) void {
    if (d.n == max) return;
    d.items[d.n] = .{ .s = s, .key = key };
    d.n += 1;
}

// FIXME: perf, measure first: an insertion sort over up to ~900 keyed sprites every frame,
// quadratic when particles and overlays arrive out of order (they are appended after the
// actors): time it at a busy scene, std.sort.pdq or a sort by actor group if it shows
pub fn sort(d: *Sorted) void {
    std.sort.insertion(Keyed, d.items[0..d.n], {}, by_key);
}

fn by_key(_: void, a: Keyed, b: Keyed) bool {
    return a.key < b.key;
}

pub const key_bias = struct {
    pub const wade_back: f32 = -0.1;
    pub const wade_front: f32 = 0.3;
    pub const sword_behind: f32 = -0.5;
    pub const sword_front: f32 = 0.5;
    pub const carried: f32 = 0.1;
    pub const ripple: f32 = 0.2;
    pub const shot: f32 = 2;
    pub const poise_bar: f32 = 0.1;
    pub const tripod_head: f32 = 0.01;
    pub const tripod_lens: f32 = 0.02;
};
