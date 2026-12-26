//! blade and pistols as his hands hold them now, out of the bodies' marks: drawn, fired, tied to

const std = @import("std");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const cutlass_blade = @import("../../../art/form/pirate/pistol/cutlass_blade.zig");
const firearm = @import("../../../art/form/pirate/pistol/firearm.zig");
const Player = @import("../../../Player.zig");
const Cutlass = @import("../Cutlass.zig");
const Swept = @import("Swept.zig");

const BladeInHands = @This();

pub const soles_px = 4;

/// null: it is in the turf, in the air, or not seen
cutlass: ?cutlass_blade.Held,
/// behind him, not before him
cutlass_behind: bool,
/// 0 his sword hand, 1 the other
pistols: [2]?firearm.Held,
pistols_behind: [2]bool,
/// both hands, world px as they are drawn, holding something or not
hands: [2][2]f64,
/// the ground under him, world px, and how high over it he is
feet: [2]f64,
lift: f64,
left: bool,
one: player_form_pirate.Shown,

/// null: another hat is his, or he is no pirate
pub fn of(player: *const Player, cutlass: *const Cutlass, tick: u32) ?BladeInHands {
    if (player.form != .pirate or player.hats.set != .feather) return null;
    return of_shown(player, cutlass, tick, player_form_pirate.shown(player));
}

/// as his body was a strip frame ago: a shot goes off where the barrel pointed before it kicked
pub fn before(player: *const Player, cutlass: *const Cutlass, tick: u32) ?BladeInHands {
    if (player.form != .pirate or player.hats.set != .feather) return null;
    const one = player_form_pirate.fighting(player, player.mode_ticks -| 1);
    return of_shown(player, cutlass, tick, one);
}

fn of_shown(
    player: *const Player,
    cutlass: *const Cutlass,
    tick: u32,
    one: player_form_pirate.Shown,
) BladeInHands {
    const table = &pirate_pack.table;
    const frame = one.frame();
    const flags = table.flags[frame];
    const left = one.dir == .left;
    const ground = player_form_pirate.ground(player.pos);
    const feet = [2]f64{ ground[0], ground[1] };
    const lift: f64 = player.hop_lift();
    const from = [2]f64{ feet[0], feet[1] - lift };
    const level = player_form_pirate.level(player);
    var out: BladeInHands = .{
        .cutlass = null,
        .cutlass_behind = flags & @backingInt(pirate_pack.Flag.behind) != 0,
        .pistols = @splat(null),
        .pistols_behind = .{
            flags & @backingInt(pirate_pack.Flag.behind) != 0,
            flags & @backingInt(pirate_pack.Flag.off_behind) != 0,
        },
        .hands = .{ hand(from, table.hand[frame], left), hand(from, table.off[frame], left) },
        .feet = feet,
        .lift = lift,
        .left = left,
        .one = one,
    };
    const whirls = if (cutlass.volley) |volley| volley.whirls else false;
    const angles = [2]i16{ table.angle[frame], table.off_angle[frame] };
    const longs = [2]u8{ table.long[frame], table.off_long[frame] };
    const seen = [2]bool{ is_seen(table.hand[frame]), is_seen(table.off[frame]) };
    if (!whirls and cutlass.blade.where == .hand and angles[0] != pirate_pack.empty and seen[0]) {
        const degrees = mirrored(angles[0], left);
        const side = one.dir == .left or one.dir == .right;
        out.cutlass = .{
            .level = level,
            .hand = out.hands[0],
            .degrees = degrees,
            .long = if (side) cutlass_blade.seen(degrees, opens(one.move)) else share(longs[0]),
            .left = left,
            .turned = turned(one.move, one.tick),
            .golden = cutlass.blade.golden,
            .t = tick / 2,
        };
    }
    for (&out.pistols, 0..) |*pistol, i| {
        const armed = if (whirls) cutlass.volley.?.armed[i] else i == 1;
        const free = cutlass.aims[i];
        if (!armed or !seen[i] or (angles[i] == pirate_pack.empty and free == null)) continue;
        const since = if (cutlass.fired_at[i]) |fired| (tick -% fired) / 2 else firearm.bite_frames;
        pistol.* = .{
            .kind = if (whirls) firearm.of_coat(level) else firearm.carried(level),
            .hand = out.hands[i],
            .degrees = free orelse mirrored(angles[i], left),
            .long = if (free != null) 1 else share(longs[i]),
            .left = left,
            .bites = since < firearm.bite_frames,
        };
    }
    return out;
}

/// where a blade is on one strip frame, for `Swept`
pub fn way(blade: cutlass_blade.Held) Swept.Way {
    const across: f32 = @floatCast(blade.hand[0]);
    const down: f32 = @floatCast(blade.hand[1] - soles_px);
    return .{
        .hand = .{ across, down },
        .degrees = @floatCast(blade.degrees),
        .long = @floatCast(blade.long),
    };
}

/// halfway through a blow to a side he is seen without his blade, it is its own smear: where it is
/// then, for `Swept`; null: it is in his hand, or not there at all
pub fn halfway(held: *const BladeInHands, level: u2) ?cutlass_blade.Held {
    if (held.cutlass != null) return null;
    const degrees = mirrored(long_way(held.one) orelse return null, held.left);
    return .{
        .level = level,
        .hand = held.hands[0],
        .degrees = degrees,
        .long = cutlass_blade.seen(degrees, opens(held.one.move)),
        .left = held.left,
        .turned = turned(held.one.move, held.one.tick),
    };
}

// between the frame before and the one after: every blow goes the longer way round, the first two
// over him, the low ones under
fn long_way(one: player_form_pirate.Shown) ?i16 {
    if (one.at == 0 or one.at + 1 >= one.strip.count) return null;
    const angles = pirate_pack.table.angle[one.frame() - 1 ..][0..3];
    if (angles[1] != pirate_pack.empty) return null;
    if (angles[0] == pirate_pack.empty or angles[2] == pirate_pack.empty) return null;
    const on = @mod(angles[2] - angles[0], 360);
    return angles[0] + @divTrunc(if (on > 180) on else on - 360, 2);
}

fn hand(from: [2]f64, px: [2]i8, left: bool) [2]f64 {
    const across: f64 = @floatFromInt(px[0]);
    const down: f64 = @floatFromInt(px[1]);
    return .{ from[0] + if (left) -across else across, from[1] + down };
}

fn is_seen(px: [2]i8) bool {
    return !std.mem.eql(i8, &px, &pirate_pack.gone);
}

fn mirrored(degrees: i16, left: bool) f64 {
    const own: f64 = @floatFromInt(degrees);
    return if (left) 180 - own else own;
}

fn share(hundredths: u8) f64 {
    return @as(f64, @floatFromInt(hundredths)) / 100;
}

/// how far a swing opens to the view looking to a side: the throw and the way back out of the turf
/// turn upright, all else lies flat; `Moon.opens` of a blow
pub fn opens(move: pirate_pack.Move) f64 {
    return if (upright.contains(move)) cutlass_blade.low_throw else cutlass_blade.low;
}

const upright: std.EnumSet(pirate_pack.Move) = .initMany(&.{
    .coin_throw, .coin_known, .blade_pull,
});

// the edge turns over half way through the wind up of a blow that cuts back
fn turned(move: pirate_pack.Move, tick: u32) bool {
    if (move == .light2) return tick >= 6;
    if (move == .light3) return tick >= 9;
    // come round from its last cut the edge is still over
    if (move == .light_held) return tick >= 22 or tick < 4;
    return move == .about or move == .light2_end or move == .blade_pull;
}

test "in hands: at rest one blade and one pistol, stuck the blade is gone, the whirl has two" {
    const t = std.testing;
    const Game = @import("../../../Game.zig");
    var game = Game.init_plain();
    const player = &game.player;
    player.form = .pirate;
    player.hats.set = .feather;
    var cutlass: Cutlass = .{};
    for (std.enums.values(@TypeOf(player.dir))) |dir| {
        player.dir = dir;
        const rest = BladeInHands.of(player, &cutlass, 0).?;
        try t.expect(rest.cutlass != null and rest.pistols[0] == null and rest.pistols[1] != null);
        try t.expect(!rest.pistols[1].?.bites and rest.left == (dir == .left));
    }
    player.dir = .right;
    const right = BladeInHands.of(player, &cutlass, 0).?;
    player.dir = .left;
    const left = BladeInHands.of(player, &cutlass, 0).?;
    try t.expectEqual(180, right.cutlass.?.degrees + left.cutlass.?.degrees);
    cutlass.fired_at[1] = 100;
    try t.expect(BladeInHands.of(player, &cutlass, 109).?.pistols[1].?.bites);
    try t.expect(!BladeInHands.of(player, &cutlass, 110).?.pistols[1].?.bites);
    cutlass.blade.where = .stuck;
    try t.expectEqual(null, BladeInHands.of(player, &cutlass, 0).?.cutlass);
    cutlass.volley = .{ .side = .bones, .whirls = true, .armed = .{ true, true } };
    cutlass.aims = .{ 180, 0 };
    const whirl = BladeInHands.of(player, &cutlass, 0).?;
    try t.expectEqual(180, whirl.pistols[0].?.degrees);
    try t.expectEqual(.coat_flintlock, whirl.pistols[1].?.kind);
    player.hats.set = .tricorn;
    try t.expectEqual(null, BladeInHands.of(player, &cutlass, 0));
}

test "in hands: halfway through a blow to a side it is only its smear, over him or low before him" {
    const t = std.testing;
    const Game = @import("../../../Game.zig");
    var game = Game.init_plain();
    game.player.form = .pirate;
    game.player.hats.set = .feather;
    const cuts = [_]struct { pirate_pack.Move, u32, i16 }{
        .{ .light1, 12, 271 },     .{ .light2, 12, 302 },     .{ .light3, 18, 90 },
        .{ .light_held, 10, 271 }, .{ .light_held, 28, 305 }, .{ .light_held, 54, 91 },
        .{ .about, 12, 91 },
    };
    for (cuts) |cut| {
        const move, const tick, const over = cut;
        const one = player_form_pirate.posed_to(&game.player, move, tick, .right);
        try t.expectEqual(pirate_pack.empty, pirate_pack.table.angle[one.frame()]);
        try t.expectEqual(over, @mod(long_way(one).?, 360));
    }
}
