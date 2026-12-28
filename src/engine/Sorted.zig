//! a frame's moving and changing sprites with the y they sort by, and the flat ground ones

const std = @import("std");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");

const Sorted = @This();
pub const Keyed = struct { s: layout.Sprite, key: f32 };

// the room is the caller's, sized by the most every drawer adds
items: []Keyed,
n: usize = 0,
ground: []layout.Sprite,
n_ground: usize = 0,

/// room for `most` sorted and `ground_most` ground sprites
pub fn Buffers(comptime most: usize, comptime ground_most: usize) type {
    return struct {
        items: [most]Keyed = undefined,
        ground: [ground_most]layout.Sprite = undefined,

        pub fn sorted(buffers: *@This()) Sorted {
            return .{ .items = &buffers.items, .ground = &buffers.ground };
        }
    };
}

/// a flat sprite lying on the ground or standing for it: drawn with the flat props, under
/// every standing sprite, whatever its y
pub fn add_ground(sorted: *Sorted, sprite: layout.Sprite) void {
    std.debug.assert(@as(layout.Size, @bitCast(sprite.size)).flat);
    if (sorted.n_ground == sorted.ground.len) return;
    sorted.ground[sorted.n_ground] = sprite;
    sorted.n_ground += 1;
}

pub fn add(sorted: *Sorted, sprite: layout.Sprite) void {
    sorted.add_keyed(sprite, cull.bottom(sprite));
}

pub fn add_keyed(sorted: *Sorted, sprite: layout.Sprite, key: f32) void {
    if (sorted.n == sorted.items.len) return;
    sorted.items[sorted.n] = .{ .s = sprite, .key = key };
    sorted.n += 1;
}

// insertion: the whole scene build with this sort measured 0.085 ms a frame (kb/perf.txt)
// hold and shift, not std.sort.insertion's swaps: a 20 B swap stalls on store forwarding
// a run at one key (an fx layer's hundreds, view/fight/Layer.zig) moves as one block
pub fn sort(sorted: *Sorted) void {
    const items = sorted.items[0..sorted.n];
    var i: usize = 1;
    while (i < items.len) {
        const held = items[i];
        var run: usize = 1;
        while (i + run < items.len and items[i + run].key == held.key) run += 1;
        var j = i;
        if (run == 1) {
            while (j > 0 and items[j - 1].key > held.key) : (j -= 1) items[j] = items[j - 1];
            items[j] = held;
        } else {
            while (j > 0 and items[j - 1].key > held.key) j -= 1;
            if (j < i) std.mem.rotate(Keyed, items[j .. i + run], i - j);
        }
        i += run;
    }
}

test "sort: by key, equal keys in the order added, long runs at one key among single ones" {
    const t = std.testing;
    var buffers: Buffers(600, 0) = .{};
    var rng = std.Random.DefaultPrng.init(7);
    const random = rng.random();
    for (0..200) |_| {
        var sorted = buffers.sorted();
        var added: f32 = 0;
        while (sorted.n + 40 < sorted.items.len) {
            const key: f32 = @floatFromInt(random.uintLessThan(u8, 30));
            const run = if (random.uintLessThan(u8, 6) == 0) random.uintLessThan(usize, 40) else 1;
            for (0..run) |_| {
                sorted.add_keyed(.{ .x = added, .y = 0, .cell = 0, .size = 0 }, key);
                added += 1;
            }
        }
        sorted.sort();
        for (sorted.items[1..sorted.n], sorted.items[0 .. sorted.n - 1]) |after, before| {
            try t.expect(before.key < after.key or
                (before.key == after.key and before.s.x < after.s.x));
        }
    }
}
