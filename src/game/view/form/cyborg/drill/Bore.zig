//! what the drill's drawings share in a frame: his feet, his hand, the pen, the layer apart

game: *const Game,
drill: *const Drill,
purse: *Purse,
scratch: *Scratch,
// what lies nearer to us than all on the grass and behind a burst
cover: *Cover,
body: layout.Sprite,
// his feet on the grass as drawn
feet: [2]f64,
feet_key: f32,
dir: SheetStrip.Dir,
ticks: u32,
level: usize,

const Bore = @This();

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../../Game.zig");
const Layer = @import("../../../fight/Layer.zig");
const Drill = @import("../../../../system/weapon/Drill.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const Purse = @import("../Purse.zig");
const loose_earth = @import("../../../../art/form/cyborg/drill/loose_earth.zig");
const game_overworld = @import("../../../../overworld.zig");
const Wet = @import("../../../../overworld/Wet.zig");
const Cover = @import("Cover.zig");
const columns = @import("columns.zig");

/// ticks a frame of the drawings lasts
pub const frame_ticks = 2;
/// a layer before or behind his body
pub const over = 0.02;
/// a blow lies behind the struck one, its chips before it
pub const under = 0.5;
pub const before = 1.5;

const window = [2]usize{ 240, 180 };

/// all is drawn as he faces right; to the left it is mirrored as his cells are
pub fn pen(bore: Bore) Layer.Pen {
    var out = bore.purse.layer.pen();
    if (bore.dir == .left) out.mirror = bore.feet[0] - 0.5;
    return out;
}

/// a point of the world where the pen draws it
pub fn own(bore: Bore, at: [2]f64) [2]f64 {
    if (bore.dir != .left) return at;
    return .{ 2 * bore.feet[0] - 1 - at[0], at[1] };
}

/// what is drawn apart round `at`
pub fn apart(bore: Bore, at: [2]f64) *Scratch {
    bore.scratch.begin(.{ at[0] - window[0] / 2, at[1] - window[1] * 2 / 3 }, window);
    return bore.scratch;
}

pub fn upright(bore: Bore) bool {
    return bore.dir == .down or bore.dir == .up;
}

/// the way he faces in the pen's eyes
pub fn ahead(bore: Bore) [2]f64 {
    return switch (bore.dir) {
        .right, .left => .{ 1, 0 },
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
    };
}

/// back from the blow and up, degrees: what the strips throw at `deg`
pub fn back(bore: Bore, deg: f64) f64 {
    return if (bore.upright()) -90 else deg;
}

pub fn lean(bore: Bore, px: f64) f64 {
    return if (bore.upright()) 0 else px;
}

/// what the ground he breaks open is covered with there
pub fn turf_at(at: [2]f32) loose_earth.Turf {
    const px: @Vector(2, i32) = .{ @intFromFloat(@floor(at[0])), @intFromFloat(@floor(at[1])) };
    return switch (game_overworld.grids.surface[game_overworld.tile_index(px)]) {
        .grass => .grass,
        .sand => .sand,
        .path, .wood => .path,
    };
}

/// at a point as the pen draws it nothing is torn up where water or boards lie
pub fn on_earth(bore: Bore, at: [2]f64) bool {
    const there = bore.own(at);
    const x: i32 = @intFromFloat(@floor(there[0]));
    const px: @Vector(2, i32) = .{ x, @intFromFloat(@floor(there[1])) };
    if (game_overworld.grids.surface[game_overworld.tile_index(px)] == .wood) return false;
    return !Wet.of(&bore.game.counters).is_water(px);
}

/// under all who stand on it
pub fn on_grass(bore: Bore) f64 {
    return @floatFromInt(bore.purse.layer.corner[1]);
}

/// goes out at `key`; what it covers is not paid for again
pub fn pay(bore: Bore, key: f64) void {
    bore.cover.add(bore.purse.layer);
    bore.pays(key);
}

/// on the grass or behind a burst: what lies before it hides it
pub fn pay_under(bore: Bore, key: f64) void {
    bore.cover.hides(bore.purse.layer);
    bore.pays(key);
}

fn pays(bore: Bore, key: f64) void {
    columns.pay(bore.purse, @floatCast(key));
    bore.purse.pay(@floatCast(key), std.math.maxInt(usize), .{});
}
