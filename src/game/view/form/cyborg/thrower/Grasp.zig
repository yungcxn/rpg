//! what the thrower's drawings share in a frame: his feet and body, the pen, who is before whom

game: *const Game,
thrower: *const Thrower,
purse: *Purse,
body: layout.Sprite,
// his feet on the grass as drawn
feet: [2]f64,
feet_key: f32,
dir: SheetStrip.Dir,
// the side his body shows: the round blow turns it
shows: SheetStrip.Dir,
ticks: u32,
level: usize,

const Grasp = @This();

const SheetStrip = @import("engine:sheet/Strip.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../../Game.zig");
const Layer = @import("../../../fight/Layer.zig");
const Thrower = @import("../../../../system/weapon/Thrower.zig");
const club = @import("../../../../system/weapon/Thrower/club.zig");
const Hands = @import("../../../../art/form/cyborg/Hands.zig");
const hands_thrower = @import("../../../../art/form/cyborg/hands/thrower.zig");
const view_mob = @import("../../../mob.zig");
const at_rest = @import("../at_rest.zig");
const hand_grip = @import("../hand_grip.zig");
const Purse = @import("../Purse.zig");

/// ticks a frame of the drawings lasts
pub const frame_ticks = 2;
/// a layer before or behind his body
pub const over = 0.02;
/// what one thing drawn may cost
pub const arm_most = 200;
pub const air_most = 260;

/// where a foe stands, px it is off the ground
pub const Foe = struct {
    at: [2]f64,
    up: f64,

    pub fn middle(self: Foe) [2]f64 {
        return .{ self.at[0], self.at[1] - self.up - 8 };
    }
};

/// all is drawn as he faces right; to the left it is mirrored as his cells are
pub fn pen(grasp: Grasp) Layer.Pen {
    var out = grasp.purse.layer.pen();
    if (grasp.dir == .left) out.mirror = grasp.feet[0] - 0.5;
    return out;
}

/// a point of the world where the pen draws it
pub fn own(grasp: Grasp, at: [2]f64) [2]f64 {
    if (grasp.dir != .left) return at;
    return .{ 2 * grasp.feet[0] - 1 - at[0], at[1] };
}

pub fn upright(grasp: Grasp) bool {
    return grasp.dir == .down or grasp.dir == .up;
}

/// where ahead and where down (across, of a flat round) of his round lie on the screen
pub fn axes(grasp: Grasp, flat: bool) [2][2]f64 {
    return switch (grasp.dir) {
        .right, .left => .{ .{ 1, 0 }, .{ 0, 1 } },
        .down => .{ .{ 0, club.depth }, if (flat) .{ -1, 0 } else .{ 0, 1 } },
        .up => .{ .{ 0, -club.depth }, if (flat) .{ 1, 0 } else .{ 0, 1 } },
    };
}

pub fn foe(grasp: Grasp, mob: u8) Foe {
    const feet = fixed.px_float(grasp.game.mobs.feet(mob));
    return .{
        .at = grasp.own(.{ feet[0], feet[1] }),
        .up = @round(grasp.thrower.height(mob, grasp.game.tick)),
    };
}

/// a hand or the shoulder the arm hangs from, as the body shown has it
pub fn hand(grasp: Grasp, which: Hands.Which) [2]f64 {
    const at = hand_grip.at(.thrower, &hands_thrower.hands, which, grasp.body, grasp.shows) orelse
        at_rest.hand(grasp.body, grasp.dir) orelse
        [2]f64{ grasp.feet[0], grasp.feet[1] - 10 };
    return grasp.own(at);
}

/// the key its body is drawn at: what lies on its shell goes just past it
pub fn key_of(grasp: Grasp, mob: u8) f64 {
    return cull.feet(view_mob.sprite(grasp.game, mob));
}

pub fn pay(grasp: Grasp, key: f64, most: usize) void {
    grasp.purse.pay(@floatCast(key), most, .{});
}
