//! moving and changing sprites with the y they sort by

const std = @import("std");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

const Sorted = @This();
pub const Keyed = struct { s: engine_shaders_layout.Sprite, key: f32 };

// the room is the caller's (scene.zig sizes the frame's by every drawer's most)
items: []Keyed,
n: usize = 0,
ground: []engine_shaders_layout.Sprite,
n_ground: usize = 0,

/// room for `most` sorted and `ground_most` ground sprites
pub fn Buffers(comptime most: usize, comptime ground_most: usize) type {
    return struct {
        items: [most]Keyed = undefined,
        ground: [ground_most]engine_shaders_layout.Sprite = undefined,

        pub fn sorted(buffers: *@This()) Sorted {
            return .{ .items = &buffers.items, .ground = &buffers.ground };
        }
    };
}

/// a flat sprite lying on the ground or standing for it: drawn with the flat props, under
/// every standing sprite, whatever its y
pub fn add_ground(sorted: *Sorted, sprite: engine_shaders_layout.Sprite) void {
    std.debug.assert(@as(engine_shaders_layout.Size, @bitCast(sprite.size)).flat);
    if (sorted.n_ground == sorted.ground.len) return;
    sorted.ground[sorted.n_ground] = sprite;
    sorted.n_ground += 1;
}

pub fn add(sorted: *Sorted, sprite: engine_shaders_layout.Sprite) void {
    sorted.add_keyed(sprite, engine_cull.bottom(sprite));
}

pub fn add_keyed(sorted: *Sorted, sprite: engine_shaders_layout.Sprite, key: f32) void {
    if (sorted.n == sorted.items.len) return;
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
