//! the pole and the spyglass in his hands, the fire his swing writes into the air

const std = @import("std");
const Lookout = @import("Lookout.zig");
const RowPen = @import("../RowPen.zig");
const PoleInHands = @import("../../../../system/weapon/Captain/PoleInHands.zig");
const stored = @import("../../../../art/base/stored.zig");
const pirate_pack = @import("../../../../art/form/pirate/pack.zig");
const player_form_pirate = @import("../../../../player/form/pirate.zig");
const eyeglass = @import("../../../../art/form/pirate/captain/eyeglass.zig");
const fire_pole = @import("../../../../art/form/pirate/captain/fire_pole.zig");
const pole_smear = @import("../../../../art/form/pirate/captain/pole_smear.zig");

const under_him: f64 = 2 * Lookout.nudge;
const before_him: f64 = Lookout.nudge;
const over_pole = 5 * Lookout.nudge;

/// nearest first
pub const Piece = enum { smear, before, behind };

/// the line of the field it is drawn at
pub fn line_of(seen: *const Lookout, piece: Piece) f64 {
    return seen.man() + switch (piece) {
        .smear => over_pole,
        .before => before_him,
        .behind => -under_him,
    };
}

pub fn draw(seen: *const Lookout, piece: Piece) void {
    const held = &(seen.held orelse return);
    if (piece == .smear) return smear(seen);
    const behind = piece == .behind;
    const tube = if (held.spyglass) |*own| if (own.behind == behind) own else null else null;
    if (held.behind != behind and tube == null) return;
    const pen = seen.begin_on_him();
    if (held.behind == behind) pole(pen, seen, held);
    if (tube) |own| {
        eyeglass.draw(pen, own.hand, own.degrees, own.left, own.seen);
        if (!behind) fist(pen, seen, own.hand, .other);
    }
    seen.put_over(line_of(seen, piece));
}

fn pole(pen: RowPen, seen: *const Lookout, held: *const PoleInHands) void {
    var grip = held.grip;
    const captain = seen.captain;
    grip.fires = captain.fires.high;
    // his way turned over with his body
    grip.sway = if (grip.left) -captain.goes else captain.goes;
    // it is drawn up with him, the ground is not
    grip.soles = held.soles + seen.up;
    fire_pole.draw(pen, grip);
    if (!held.behind) fist(pen, seen, grip.hand, if (sword_holds(seen)) .sword else .other);
}

// at rest the pole stands in his other hand
fn sword_holds(seen: *const Lookout) bool {
    const table = &pirate_pack.table;
    const frame = player_form_pirate.shown(&seen.game.player).frame();
    return table.angle[frame] != pirate_pack.empty and
        !std.mem.eql(i8, &table.hand[frame], &pirate_pack.gone);
}

// closed over what it holds: taken from his own body, its middle at `at`
fn fist(pen: RowPen, seen: *const Lookout, at: [2]f64, which: enum { sword, other }) void {
    const table = &pirate_pack.table;
    const one = player_form_pirate.shown(&seen.game.player);
    const frame = one.frame();
    const own = if (which == .sword) table.hand[frame] else table.off[frame];
    var px: stored.Px = undefined;
    px.read(table.body[frame], table.foot[frame]);
    const lit = pen.in_light(&.{});
    var y: i32 = -1;
    while (y <= 1) : (y += 1) {
        for ([2]i32{ -1, 0 }) |x| {
            const across: f64 = @floatFromInt(if (one.dir == .left) -x - 1 else x);
            const color = px.at(own[0] + x, own[1] + y);
            lit.put(at[0] + across, at[1] + @as(f64, @floatFromInt(y)), color);
        }
    }
}

fn smear(seen: *const Lookout) void {
    const captain = seen.captain;
    if (captain.pasts < 2) return;
    var ways: [pole_smear.ways_shown]pole_smear.Way = undefined;
    var degrees: f64 = captain.past[0].degrees;
    for (ways[0..captain.pasts], captain.past[0..captain.pasts]) |*way, *past| {
        // the marks write an angle 360 apart now and then: the short way from one to the next
        const on = past.degrees - degrees;
        degrees += on - 360 * @round(on * (1.0 / 360.0));
        const at = Lookout.ground(past.at);
        way.* = .{
            // with his height over the ground, as put_over() adds it again
            .hand = .{ at[0], at[1] - past.up + seen.up },
            .degrees = degrees,
            .long = past.long,
            .tears = past.tears,
        };
    }
    const pen = seen.begin_on_him();
    seen.layer.floats = seen.ground_seen.has_water;
    pole_smear.draw(pen, seen.level, ways[0..captain.pasts], seen.feet[1] + seen.up);
    seen.put_over(line_of(seen, .smear));
}
