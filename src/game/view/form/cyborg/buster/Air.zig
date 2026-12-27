//! what the buster's drawings share in a frame: his feet and hands, the pens, what lies over whom

game: *const Game,
buster: *const Buster,
purse: *Purse,
body: layout.Sprite,
/// his feet on the grass as drawn
feet: [2]f64,
feet_key: f32,
dir: SheetStrip.Dir,
/// he shows in this frame: hurt he blinks
shown: bool,

const Air = @This();

const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../../Game.zig");
const Layer = @import("../../../fight/Layer.zig");
const Buster = @import("../../../../system/weapon/Buster.zig");
const Hands = @import("../../../../art/form/cyborg/Hands.zig");
const hands_buster = @import("../../../../art/form/cyborg/hands/buster.zig");
const both_ways = @import("../../../../art/form/cyborg/buster/both_ways.zig");
const hand_grip = @import("../hand_grip.zig");
const at_rest = @import("../at_rest.zig");
const turned_pen = @import("../../../fight/turned_pen.zig");
const Purse = @import("../Purse.zig");

/// ticks a frame of the drawings lasts
pub const frame_ticks = 2;
/// a layer before or behind his body or a foe
pub const over = 0.02;
/// a mob's sprite is keyed so far under its feet
const mob_foot = 8;
/// what is flown stands so far over its ground, as the strips have it
pub const height = 11;
const no_ground = 400;

const Pen = turned_pen.Turned(Layer.Pen);
pub const To = both_ways.Of(Pen, Pen);

pub fn pen(air: Air) Layer.Pen {
    return air.purse.layer.pen();
}

/// the pens for what goes along `dir` about `at`
pub fn both(air: Air, at: [2]f64, dir: SheetStrip.Dir) To {
    return pens(air.pen(), at, dir);
}

pub fn pens(on: Layer.Pen, at: [2]f64, dir: SheetStrip.Dir) To {
    const side = is_side(dir);
    return .{
        .pen = turned_pen.mirrored(on, at, dir),
        .way = turned_pen.turned(on, at, dir),
        .floor = at[1] + height,
        .under = at[1] + if (side) @as(f64, height) else no_ground,
        .ahead = switch (dir) {
            .right, .left => .{ 1, 0 },
            .down => .{ 0, 1 },
            .up => .{ 0, -1 },
        },
        .back = switch (dir) {
            .right, .left => 235,
            .down => 270,
            .up => 90,
        },
        .fore = switch (dir) {
            .right, .left => 340,
            .down => 90,
            .up => 270,
        },
    };
}

pub fn is_side(dir: SheetStrip.Dir) bool {
    return dir == .right or dir == .left;
}

/// a point of the world where the upright pen about `at` draws it
pub fn own(at: [2]f64, dir: SheetStrip.Dir, p: [2]f64) [2]f64 {
    return if (dir == .left) .{ 2 * @round(at[0]) - 1 - p[0], p[1] } else p;
}

/// his hand as the body shown has it, else before his chest
pub fn hand(air: Air, which: Hands.Which) [2]f64 {
    if (hand_grip.at(.buster, &hands_buster.hands, which, air.body, air.dir)) |held| return held;
    return at_rest.hand(air.body, air.dir) orelse {
        const ahead = air.dir.ahead();
        return .{ air.feet[0] + 8 * ahead[0], air.feet[1] - 7 + 4 * ahead[1] };
    };
}

/// over his body, or behind it as he turns his back
pub fn by_him(air: Air) f32 {
    return air.feet_key + if (air.dir == .up) @as(f32, -over) else over;
}

/// over whoever stands on this line of the ground
pub fn over_foes(line: f64) f32 {
    return @floatCast(line + mob_foot + over);
}

/// on the grass, under all who stand there
pub fn on_grass(line: f64) f32 {
    return @floatCast(line - 1);
}

pub fn pay(air: Air, key: f32, most: usize) void {
    air.purse.pay(key, most, .{});
}
