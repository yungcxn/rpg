// moving and changing sprites with the y they sort by (their feet, unless said otherwise)
const std = @import("std");
const art = @import("../art.zig");
const world_mod = @import("../world.zig");
const particles = @import("../particles.zig");
const robots_mod = @import("../robots.zig");
const tripod = @import("../tripod.zig");
const robot = @import("robot.zig");

const Dynamic = @This();
pub const Keyed = struct { s: art.Sprite, key: f32 };

pub const max = 192 + particles.max + robots_mod.max * (robot.poise_bar_w + 2) +
    tripod.max_sprites;

items: [max]Keyed = undefined,
n: usize = 0,

pub fn add(d: *Dynamic, s: art.Sprite) void {
    d.add_keyed(s, world_mod.bottom(s));
}

pub fn add_keyed(d: *Dynamic, s: art.Sprite, key: f32) void {
    if (d.n == max) return;
    d.items[d.n] = .{ .s = s, .key = key };
    d.n += 1;
}

pub fn sort(d: *Dynamic) void {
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
