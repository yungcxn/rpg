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
// FIXME perf: std.sort.insertion swaps neighbours (mem.swap per step) instead of holding one item
//   and shifting: Keyed is 20 B and llvm splits each swap into byte and word moves whose next
//   compare reloads what was just stored, a store forward stall per inversion; measured
//   (probe/micro-engine/ sortbench.zig, random keys, release): n=100 13.0 us against 0.82 us hold
//   and shift, n=400 210 against 12 us (~5.3 against ~0.3 ns an inversion), debug 7-8x; particles
//   (pool order) and mob blocks (body, poise and hp dots in mob order) bring the inversions: big
//   fights are the worst frames
//   fix: the hold and shift loop cull.sort_by_bottom already uses (stable, same order, goldens
//   unchanged, no more code); kb/decided-against's "no sort change can show" is about choosing
//   another algorithm, not this shape: update it
//   gain: ~5 ns an inversion; the inversion count a frame is unmeasured: ctl perf scene part max
//   and p99 on a fight scene
pub fn sort(sorted: *Sorted) void {
    std.sort.insertion(Keyed, sorted.items[0..sorted.n], {}, by_key);
}

fn by_key(_: void, left: Keyed, right: Keyed) bool {
    return left.key < right.key;
}
