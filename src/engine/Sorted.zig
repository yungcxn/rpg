//! a frame's moving and changing sprites with the y they sort by, and the flat ground ones

const std = @import("std");
const cull = @import("engine:cull.zig");
const shader_layout = @import("engine:shader/layout.zig");

const Sorted = @This();
const Keyed = struct { s: shader_layout.Sprite, key: f32 };

// the room is the caller's, sized by the most every drawer adds
items: []Keyed,
n: usize = 0,
ground: []shader_layout.Sprite,
n_ground: usize = 0,

/// room for `most` sorted and `ground_most` ground sprites
pub fn Buffers(comptime most: usize, comptime ground_most: usize) type {
    return struct {
        items: [most]Keyed = undefined,
        ground: [ground_most]shader_layout.Sprite = undefined,

        pub fn sorted(buffers: *@This()) Sorted {
            return .{ .items = &buffers.items, .ground = &buffers.ground };
        }
    };
}

/// a flat sprite lying on the ground or standing for it: drawn with the flat props, under
/// every standing sprite, whatever its y
pub fn add_ground(sorted: *Sorted, sprite: shader_layout.Sprite) void {
    std.debug.assert(@as(shader_layout.Size, @bitCast(sprite.size)).flat);
    if (sorted.n_ground == sorted.ground.len) return;
    sorted.ground[sorted.n_ground] = sprite;
    sorted.n_ground += 1;
}

pub fn add(sorted: *Sorted, sprite: shader_layout.Sprite) void {
    sorted.add_keyed(sprite, cull.bottom(sprite));
}

// FIXME perf: through the pointer the non inlined drawers (view/mob.zig poise_bar, fight
//   fatigue.add, status.add, wellchain.add_links, numbers.add, glove) reload items, load and store
//   n and load len per add: a ~5 cycle store forward chain per sprite; inlined adds into the local
//   sorted do not pay it
//   fix: drawers take a `sorted.room(k)` slice, write locally and commit n once
//   gain: ~100-300 adds a frame, 0.2-0.3 us
pub fn add_keyed(sorted: *Sorted, sprite: shader_layout.Sprite, key: f32) void {
    if (sorted.n == sorted.items.len) return;
    sorted.items[sorted.n] = .{ .s = sprite, .key = key };
    sorted.n += 1;
}

// insertion: the whole scene build with this sort measured 0.085 ms a frame (kb/perf.txt)
// hold and shift, not std.sort.insertion's swaps: a 20 B swap stalls on store forwarding
pub fn sort(sorted: *Sorted) void {
    const items = sorted.items[0..sorted.n];
    for (1..items.len) |i| {
        const held = items[i];
        var j = i;
        while (j > 0 and items[j - 1].key > held.key) : (j -= 1) items[j] = items[j - 1];
        items[j] = held;
    }
}
