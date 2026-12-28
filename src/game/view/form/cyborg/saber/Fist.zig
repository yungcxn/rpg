//! what the saber's drawings share in a frame: his feet, his fist, the pen, what lies over what

game: *const Game,
saber: *const Saber,
purse: *Purse,
body: layout.Sprite,
// the body's px at the level he wears
px: *const WornPx,
// his feet on the grass as drawn
feet: [2]f64,
feet_key: f32,
dir: SheetStrip.Dir,
level: usize,
// nothing is thinned
whole: bool = false,

const Fist = @This();

const SheetStrip = @import("engine:sheet/Strip.zig");
pub const Dir = SheetStrip.Dir;
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const WornPx = @import("../../../../art/form/cyborg/WornPx.zig");
const Game = @import("../../../../Game.zig");
const Layer = @import("../../../fight/Layer.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const bite_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig");
const Hands = @import("../../../../art/form/cyborg/Hands.zig");
const arm_band = @import("../../../../art/form/cyborg/arm_band.zig");
const art_form_cyborg_saber = @import("../../../../art/form/cyborg/saber.zig");
const hands_saber = @import("../../../../art/form/cyborg/hands/saber.zig");
const hand_grip = @import("../hand_grip.zig");
const Purse = @import("../Purse.zig");
const tones = @import("tones.zig");

/// ticks a frame of the strips lasts
pub const frame_ticks = 2;
/// a layer before or behind a body
pub const over = 0.02;
/// a mob's sprite is keyed this far below its feet
pub const mob_key = 8;
/// facing down the blade lies over every foe it reaches
pub const before_him = 60;

/// px from his fist to the blade's point as it is in the light, by level
pub const reaches = bite_ticks.blades;

/// all is drawn as he faces right; to the left it is mirrored as his cells are
pub fn pen_of(fist: Fist, dir: SheetStrip.Dir, feet_x: f64) Layer.Pen {
    var out = fist.purse.layer.pen();
    if (dir == .left) out.mirror = feet_x - 0.5;
    return out;
}

pub fn pen(fist: Fist) Layer.Pen {
    return fist.pen_of(fist.dir, fist.feet[0]);
}

/// a point of the world where the pen of that facing draws it
pub fn own(dir: SheetStrip.Dir, feet_x: f64, at: [2]f64) [2]f64 {
    if (dir != .left) return at;
    return .{ 2 * feet_x - 1 - at[0], at[1] };
}

/// an angle of the strips where the pen of that facing draws it
pub fn turned(dir: SheetStrip.Dir, deg: f64) f64 {
    return hand_grip.turned(if (dir == .left) .right else dir, deg);
}

/// px from the middle of his feet's box down to the last row of his soles
pub const soles = 3;

/// the last row light may cover: his soles from the side, else it lies over the grass
pub fn floor(dir: SheetStrip.Dir, feet_y: f64) f64 {
    return switch (dir) {
        .right, .left => feet_y + soles,
        .down, .up => feet_y + 90,
    };
}

/// his fist as the body shown has it, null: the body is none of this arm's
pub fn hand(fist: Fist) ?[2]f64 {
    // in the turn he shows another side than the one he strikes to
    const shows = fist.game.player.arms.looks orelse fist.dir;
    const at = hand_grip.at(.saber, &hands_saber.hands, .fist, fist.body, shows) orelse
        return null;
    return own(fist.dir, fist.feet[0], at);
}

/// his fist in a frame of a pose, from feet at 0, 0; as he faces right for left
pub fn fist_of(pose: usize, frame: usize, dir: SheetStrip.Dir) [2]f64 {
    const spot = arm_band.bands.get(.saber).spot_of(art_form_cyborg_saber.poses, pose) + frame;
    const at = hands_saber.hands.at(Hands.Which.fist, if (dir == .left) .right else dir, spot);
    return .{ at[0], at[1] };
}

/// what the pen drew goes out at `key`, of at most `most` sprites
pub fn pay(fist: Fist, key: f64, most: usize) void {
    fist.purse.pay(@floatCast(key), if (fist.whole) fist.purse.left else most, .{});
}

/// as `pay` for a light laid in `edge`: it gives up tones, never its shape
pub fn pay_light(fist: Fist, key: f64, most: usize, edge: palette.Color) void {
    tones.pay(fist.purse, @floatCast(key), if (fist.whole) fist.purse.left else most, edge);
}

/// px along and across his way from a point of the world, as the pen of that facing draws it
pub fn along(dir: SheetStrip.Dir, at: [2]f64, px: f64, aside: f64) [2]f64 {
    return switch (dir) {
        .right, .left => .{ at[0] + px, at[1] + aside },
        .down => .{ at[0] + aside, at[1] + px },
        .up => .{ at[0] + aside, at[1] - px },
    };
}

/// a sprite of the game all in one colour; `burns`: whatever the hour
pub fn tinted(
    fist: Fist,
    one: layout.Sprite,
    tone: palette.Color,
    key: f64,
    burns: bool,
) void {
    if (fist.purse.left == 0) return;
    var out = one;
    var size: layout.Size = @bitCast(one.size);
    size.tint = @intCast(@backingInt(tone));
    size.unlit = burns;
    out.size = @bitCast(size);
    fist.purse.sorted.add_keyed(out, @floatCast(key));
    fist.purse.left -= 1;
}

/// frames since `tick`; the picture runs on through the `stop` ticks the world stood for it
pub fn frames_since(fist: Fist, tick: u32, stop: u8) usize {
    const ticks = fist.game.tick - tick;
    const held = if (ticks <= 1) stop -| fist.game.juice.hit_stop else stop;
    return (ticks + held) / frame_ticks;
}

/// a pen that leaves his body free: what is drawn lies over a foe yet under him
pub const Under = struct {
    to: Layer.Pen,
    body: layout.Sprite,
    px: *const WornPx,

    pub fn put(self: Under, x: f64, y: f64, color: palette.Color) void {
        const across = if (self.to.mirror) |middle| 2 * middle - x else x;
        if (!inked(self.px, self.body, across, y)) self.to.put(x, y, color);
    }

    pub fn kept(self: Under, x: f64, y: f64, share: f64) bool {
        return self.to.kept(x, y, share);
    }
};

pub fn under(fist: Fist, to: Layer.Pen) Under {
    return .{ .to = to, .body = fist.body, .px = fist.px };
}

/// a pen for one side of a line: a round drawn whole has no edge where he stands between its halves
pub fn Half(comptime Pen: type) type {
    return struct {
        to: Pen,
        // 0: left or right of `at`, 1: over or under it
        axis: u1,
        at: f64,
        after: bool,

        pub fn put(self: @This(), x: f64, y: f64, color: palette.Color) void {
            const along_it = if (self.axis == 0) x else y;
            if ((along_it >= self.at) == self.after) self.to.put(x, y, color);
        }
    };
}

/// `px` are the body's, wherever it stands
pub fn inked(px: *const WornPx, body: layout.Sprite, x: f64, y: f64) bool {
    const box = arm_band.cell * layout.tile_px;
    const column = @floor(x - @round(body.x));
    const row = @floor(y - @round(body.y));
    if (column < 0 or row < 0 or column >= box or row >= box) return false;
    return px.at(@intFromFloat(column), @intFromFloat(row)) != .clear;
}
