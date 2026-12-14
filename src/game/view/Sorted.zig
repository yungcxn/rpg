//! moving and changing sprites with the y they sort by

const std = @import("std");
const particles = @import("../fx/particles.zig");
const tripod = @import("mobs/tripod.zig");
const mobs = @import("mobs.zig");
const fatigue = @import("fight/fatigue.zig");
const vampire = @import("player/vampire.zig");
const zaps = @import("fight/zaps.zig");
const thunder = @import("fight/thunder.zig");
const wellchain = @import("fight/wellchain.zig");
const engine = @import("engine");
const mob_types = @import("../entities/mobs/types.zig");

const Sorted = @This();
pub const Keyed = struct { s: engine.layout.Sprite, key: f32 };

pub const max = 192 + particles.max + mob_types.max * (2 * mobs.bar_w + 2) +
    mob_types.max * fatigue.sprites_most + tripod.max_sprites + vampire.max_sprites +
    zaps.max_sprites + wellchain.max_sprites;

pub const ground_max = 192 + thunder.max_sprites;

items: [max]Keyed = undefined,
n: usize = 0,
ground: [ground_max]engine.layout.Sprite = undefined,
n_ground: usize = 0,

/// a flat sprite lying on the ground or standing for it: drawn with the flat props, under
/// every standing sprite, whatever its y
pub fn add_ground(sorted: *Sorted, sprite: engine.layout.Sprite) void {
    std.debug.assert(@as(engine.layout.Size, @bitCast(sprite.size)).flat);
    if (sorted.n_ground == ground_max) return;
    sorted.ground[sorted.n_ground] = sprite;
    sorted.n_ground += 1;
}

pub fn add(sorted: *Sorted, sprite: engine.layout.Sprite) void {
    sorted.add_keyed(sprite, engine.cull.bottom(sprite));
}

pub fn add_keyed(sorted: *Sorted, sprite: engine.layout.Sprite, key: f32) void {
    if (sorted.n == max) return;
    sorted.items[sorted.n] = .{ .s = sprite, .key = key };
    sorted.n += 1;
}

// an insertion sort: the whole scene build, this sort in it, measured 0.085 ms a frame (perf.txt)
pub fn sort(sorted: *Sorted) void {
    std.sort.insertion(Keyed, sorted.items[0..sorted.n], {}, by_key);
}

fn by_key(_: void, left: Keyed, right: Keyed) bool {
    return left.key < right.key;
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
