//! what is left of an arm's sprites in a frame, spent in the order of what counts most

sorted: *Sorted,
layer: *Layer,
left: usize,

const Purse = @This();

const Sorted = @import("engine:Sorted.zig");
const Layer = @import("../../fight/Layer.zig");
const thin = @import("thin.zig");

/// the layer goes out at `key`, of at most `most` sprites, and is clean again
pub fn pay(purse: *Purse, key: f32, most: usize, kept: thin.Kept) void {
    const layer = purse.layer;
    thin.to(layer, @min(purse.left, most), kept);
    const from = purse.sorted.n;
    layer.put(purse.sorted, key);
    purse.sorted.n = @min(purse.sorted.n, from + purse.left);
    purse.left -= purse.sorted.n - from;
    layer.begin(.{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) });
}
