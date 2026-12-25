//! what is left of an arm's sprites in a frame, spent in the order of what counts most

sorted: *Sorted,
layer: *Layer,
left: usize,
/// sprites cut for want of what is left, beside what a layer's own `most` cuts
short: usize = 0,

const Purse = @This();

const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const Layer = @import("../../fight/Layer.zig");
const thin = @import("thin.zig");

/// sprites of an earlier frame that are the same in this one
pub fn again(purse: *Purse, sprites: []const layout.Sprite, key: f32) void {
    const from = purse.sorted.n;
    for (sprites[0..@min(sprites.len, purse.left)]) |sprite| purse.sorted.add_keyed(sprite, key);
    purse.left -= purse.sorted.n - from;
}

/// the layer goes out at `key`, of at most `most` sprites, and is clean again
pub fn pay(purse: *Purse, key: f32, most: usize, kept: thin.Kept) void {
    const layer = purse.layer;
    const whole = thin.runs(layer);
    const room = @min(purse.left, most);
    if (whole > room) thin.to(layer, room, kept);
    purse.short += @min(whole, most) -| purse.left;
    const from = purse.sorted.n;
    layer.put(purse.sorted, key);
    purse.sorted.n = @min(purse.sorted.n, from + purse.left);
    purse.left -= purse.sorted.n - from;
    layer.begin(.{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) });
}
