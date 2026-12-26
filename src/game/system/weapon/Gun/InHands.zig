//! the gun as his hands hold it now: for what is drawn of it, what leaves its mouth, its breath

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const fight_form_pirate_gun = @import("../../../fight/form/pirate/gun.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const barrel = @import("../../../art/form/pirate/gun/barrel.zig");
const Player = @import("../../../Player.zig");
const Gun = @import("../Gun.zig");

const InHands = @This();

gun: barrel.Gun,
/// his sword hand, world px: the gun may stand apart from it
fist: [2]f64,
/// the ground under him, world px
feet: [2]f64,
/// how high over it he is
lift: f64,
/// the row of the field the gun is on: it may stand before him or behind him
ground: f64,
behind: bool,
/// its angle were the leap not slant: what the slant adds lies along the field, not up from it
straight: f64,
one: player_form_pirate.Shown,

const fresh_ticks = barrel.fresh_frames * 2;
// facing a side the turn's four bodies hold it a little towards us or away
const turn_long = [4]f64{ 0.81, 0.96, 0.99, 0.8 };
// his hem hangs this many px over his soles
const hem_px = 2;
// px of its length the field shows as it points up or down
const pitched = 0.62;
// degrees it turns with a slant leap, were that leap straight up or down
const slants = 38;
const Moves = std.EnumSet(pirate_pack.Move);
const Stamp = fight_form_pirate_gun.Stamp;
const Ride = fight_form_pirate_gun.Ride;
const Leap = fight_form_pirate_gun.Leap;
// the leap's, from before him over his shoulder and back
const over_shoulder: Moves = .initMany(&.{ .swing, .leap, .skid, .bring });
// down the field a shot throws its mouth up towards us
const kicks_up: Moves = .initMany(&.{ .fire, .brace, .kick, .low_kick, .settle, .burst });
// over his shoulder it stands at this angle, from there on it turns
const upended = -96;
// shorter than this its round mouth is seen in place of its jaws
const jaws_seen = 0.45;

/// px he stands on the screen under the field's point of him, the middle of his box
pub const soles_px = 4;

/// where a shot begins: the place on the field, the height over it
pub const Mouth = struct { at: [2]f32, up: f32 };

// px over the ground a shot leaves at, however low its mouth hangs
const lowest = 1;

/// null: he has none, or his body as drawn holds it already
pub fn of(player: *const Player, gun: *const Gun, tick: u32) ?InHands {
    if (!carries(player)) return null;
    const one = player_form_pirate.shown(player);
    const grip = player_form_pirate.gripped(player, one) orelse return null;
    const ground = player_form_pirate.ground(player.pos);
    const feet = [2]f64{ ground[0], ground[1] };
    const lift: f64 = player.hop_lift();
    const left = one.dir == .left;
    const behind_him = lies_back(one);
    const side = left or one.dir == .right;
    const apart = stands_apart(one);
    const stands_px: f64 = if (apart) |place| place.nearer else 0;
    const degrees = angle(player, gun, one, grip.degrees);
    const fist = [2]f64{ feet[0] + grip.fist[0], feet[1] - lift + grip.fist[1] };
    const hand = if (apart) |place| [2]f64{
        feet[0] + if (left) -place.at[0] else place.at[0],
        feet[1] - lift + place.nearer + place.at[1],
    } else fist;
    const own = if (apart) |place| place.degrees else 0;
    const stood = if (left) 180 - own else own;
    const stands_on = one.move == .mount or one.move == .ride or one.move == .burst;
    const foreshortened = grip.long != 1 and !stands_on;
    const free = behind_him or one.move == .turn or foreshortened;
    const carried = side and apart == null and !behind_him and one.move != .turn;
    const kicks_down = one.dir == .up and foreshortened and !behind_him;
    const over_hem = feet[1] - lift - hem_px - hand[1];
    return .{
        .gun = .{
            .level = player_form_pirate.level(player),
            .hand = hand,
            .degrees = if (apart == null) degrees else stood,
            .long = seen_long(one, grip.long, apart != null),
            .left = left,
            .loads = gun.loads,
            .fresh = gun.loads > 0 and tick -% gun.loaded_at < fresh_ticks,
            .jaws = barrel.jaws_at(tick / 2, bite_of(player, gun.stage)),
            .glow = glow_of(player, gun.stage),
            .t = tick / 2,
            .soles = if (free) null else feet[1] + stands_px,
            .tail = !carried,
            .rear = if (kicks_down) @max(over_hem, 0) else std.math.inf(f64),
            .hangs = side and behind_him,
        },
        .fist = fist,
        .feet = feet,
        .lift = lift,
        .ground = feet[1] + stands_px,
        .behind = grip.behind or (side and stands_on and apart != null) or
            (behind_him and slants_down(player, gun)),
        .straight = if (apart == null) grip.degrees else stood,
        .one = one,
    };
}

pub fn carries(player: *const Player) bool {
    return player.form == .pirate and player.hats.set == .bicorn and player.mode != .morph;
}

/// behind him with its butt ahead: the leap, from the end of the swing until it comes back
pub fn lies_back(one: player_form_pirate.Shown) bool {
    if (one.move == .swing) return one.tick >= Leap.swing_lies;
    if (one.move == .bring) return one.tick < Leap.bring_lies;
    return over_shoulder.contains(one.move);
}

// leaping slantwise towards us he lies on it, its mouth beyond him
fn slants_down(player: *const Player, gun: *const Gun) bool {
    const leaps = player.mode == .attack and player.move == .heavy;
    return leaps and gun.way[0] != 0 and gun.way[1] > 0;
}

/// its angle on the screen as he shows `one`: slantwise it turns with the leap, its mouth last
pub fn angle(
    player: *const Player,
    gun: *const Gun,
    one: player_form_pirate.Shown,
    degrees: f64,
) f64 {
    const slants_now = player.mode == .attack and player.move == .heavy and
        gun.way[0] != 0 and gun.way[1] != 0;
    if (!slants_now) return degrees;
    if (!over_shoulder.contains(one.move)) return degrees;
    const left = one.dir == .left;
    const own = if (left) 180 - degrees else degrees;
    const laid = std.math.clamp((upended - own) * (1.0 / 76.0), 0, 1);
    const turned = slants * @as(f64, gun.way[1]) * laid;
    return if (left) degrees - turned else degrees + turned;
}

fn seen_long(one: player_form_pirate.Shown, long: f64, apart: bool) f64 {
    const side = one.dir == .left or one.dir == .right;
    if (side) return if (one.move == .turn) turn_long[@min(one.at, 3)] else long;
    if (apart) return 1;
    if (one.dir != .down) return long;
    // a shot kicks it up for a frame or two: no jaws, disc, jaws
    return if (kicks_up.contains(one.move)) @max(long, jaws_seen) else long;
}

/// `nearer`: px its own ground lies nearer to us than his
const Apart = struct { at: [2]f64, degrees: f64, nearer: f64 = 0 };

// where the breech goes into the turf from his feet, px as he looks right, down and up the field:
// before him at his sword side, his face stays free
const breech_side = [2]f64{ 14, 0 };
const breech_down = [2]f64{ -12, 8 };
const breech_up = [2]f64{ 9, -10 };

/// the field's point its breech is stamped on
pub fn breech(player: *const Player) [2]f32 {
    const feet = fixed.px_float(player.feet_middle());
    const from = breech_from(player.dir);
    const x: f32 = @floatCast(if (player.dir == .left) -from[0] else from[0]);
    return .{ feet[0] + x, feet[1] + @as(f32, @floatCast(from[1])) };
}

fn breech_from(dir: SheetStrip.Dir) [2]f64 {
    return switch (dir) {
        .left, .right => breech_side,
        .down => breech_down,
        .up => breech_up,
    };
}

// it stands by itself: its breech on the ground before him, or to a side under him on its mouth
fn stands_apart(one: player_form_pirate.Shown) ?Apart {
    const rammed: f64 = if (one.tick < Stamp.lands) -11 else -8;
    const from = breech_from(one.dir);
    const side = one.dir == .left or one.dir == .right;
    const leaves: u32 = if (side) Stamp.leaves else Stamp.leaves_upright;
    if (one.move == .stamp) return if (one.tick < leaves) null else .{
        .at = .{ from[0], rammed },
        .degrees = if (one.dir == .down) -98 else -82,
        .nearer = from[1],
    };
    if (!side) return null;
    const stands_on = one.move == .ride or (one.move == .mount and one.tick >= Ride.stands_from);
    return if (stands_on) .{ .at = .{ 1, 1 }, .degrees = 90 } else null;
}

fn bite_of(player: *const Player, stage: u2) ?barrel.Bite {
    if (player.mode != .attack) return null;
    const bite = fight_form_pirate_gun.bites(player.move, player.gain, stage) orelse return null;
    if (player.mode_ticks < bite.from) return null;
    return .{
        .wide = bite.wide,
        .held = bite.held / 2,
        .since = (player.mode_ticks - bite.from) / 2,
    };
}

// dug in it warms slowly, under him by its loads
fn glow_of(player: *const Player, stage: u2) f64 {
    if (player.mode != .attack) return 0;
    if (player.move == fight_form_pirate_gun.digs) {
        return @as(f64, @floatFromInt(@min(player.mode_ticks / 2, 6))) * (1.0 / 9.0);
    }
    if (player.move != fight_form_pirate_gun.mounts) return 0;
    if (player.mode_ticks < fight_form_pirate_gun.Ride.up) return 0;
    return @min(1.5, 0.5 * (@as(f64, @floatFromInt(stage)) + 0.5));
}

/// up and down the field it lies pitched, its mouth further out than it is high
pub fn mouth(held: InHands) Mouth {
    const y: f32 = @floatCast(held.feet[1]);
    const field = y - soles_px;
    const end = barrel.mouth(held.gun);
    const way: f64 = switch (held.one.dir) {
        .left, .right => {
            var straight = held.gun;
            straight.degrees = held.straight;
            const high = barrel.mouth(straight)[1];
            return .{
                .at = .{ @floatCast(end[0]), field + @as(f32, @floatCast(end[1] - high)) },
                .up = y - @as(f32, @floatCast(high)),
            };
        },
        .up => -pitched,
        .down => pitched,
    };
    const out: f32 = @floatCast(held.gun.length() * way);
    // however a shot kicks it, its fire is on the mouth as it is drawn
    return .{
        .at = .{ @floatCast(held.gun.hand[0]), field + out },
        .up = @max(lowest, y + out - @as(f32, @floatCast(end[1]))),
    };
}

test "held: the gun is in his hands in every base move, apart from them where it stands" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    for (1..4) |level| {
        var game = test_gun.gunner(@intCast(level));
        const gun = &game.runs.gun;
        const stood = InHands.of(&game.player, gun, game.tick).?;
        try t.expectEqual(stood.fist, stood.gun.hand);
        try t.expect(stood.mouth().at[0] > stood.feet[0] and !stood.gun.tail);
        test_gun.ticks(&game, test_gun.heavy, 90);
        const rides = InHands.of(&game.player, gun, game.tick).?;
        try t.expectEqual(90, rides.gun.degrees);
        try t.expect(rides.behind and rides.gun.loads == level);
        game.player.hats.set = .tricorn;
        try t.expectEqual(null, InHands.of(&game.player, gun, game.tick));
    }
}

test "held: slantwise the gun turns with the leap, its mouth last, back before him it lies level" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    const Actions = @TypeOf(test_gun.heavy);
    for ([_]Actions{
        .initMany(&.{ .right, .up }), .initMany(&.{ .right, .down }),
        .initMany(&.{ .left, .up }),  .initMany(&.{ .left, .down }),
        .initMany(&.{.right}),
    }) |held| {
        var game = test_gun.gunner(3);
        const gun = &game.runs.gun;
        test_gun.ticks(&game, test_gun.heavy, 1);
        test_gun.ticks(&game, held, 32);
        const flies = InHands.of(&game.player, gun, game.tick).?;
        const end = barrel.mouth(flies.gun);
        const back = [2]f64{ end[0] - flies.gun.hand[0], end[1] - flies.gun.hand[1] };
        try t.expect(back[0] * gun.way[0] < 0);
        if (gun.way[1] != 0) try t.expect(back[1] * gun.way[1] < -6);
        if (gun.way[1] == 0) try t.expect(@abs(back[1]) < 5);
        // what leaves it lies on the field where the gun points, seen it is at its mouth
        const leaves = flies.mouth();
        const far = leaves.at[1] + soles_px - @as(f32, @floatCast(flies.feet[1]));
        try t.expectApproxEqAbs(back[1], far, 5);
        try t.expectApproxEqAbs(end[1], leaves.at[1] + soles_px - leaves.up, 0.01);
        test_gun.ticks(&game, .empty, 60);
        const stood = InHands.of(&game.player, gun, game.tick).?;
        try t.expectEqual(stood.fist, stood.gun.hand);
        try t.expect(@abs(barrel.mouth(stood.gun)[1] - stood.gun.hand[1]) < 6);
    }
}

test "held: stamped it stands with its breech on the field where the ground is torn" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| {
        var game = test_gun.gunner(3);
        const player = &game.player;
        player.dir = dir;
        player.set_mode(.attack);
        player.move = .light3;
        player.mode_ticks = fight_form_pirate_gun.Stamp.lands;
        const held = InHands.of(player, &game.runs.gun, game.tick).?;
        const at = breech(player);
        const end = barrel.point(held.gun, -8, 0);
        try t.expectApproxEqAbs(at[0], end[0], 2.5);
        try t.expectApproxEqAbs(at[1] + soles_px, end[1], 1.5);
        try t.expectEqual(at[1] + soles_px, held.ground);
        const mouth_up = held.ground - barrel.mouth(held.gun)[1];
        try t.expect(mouth_up > 35);
    }
}

test "held: his sole is under the field's point of him, a shot starts on the field" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    var game = test_gun.gunner(2);
    const feet = fixed.px_float(game.player.feet_middle());
    const stood = InHands.of(&game.player, &game.runs.gun, game.tick).?;
    try t.expectEqual(feet[1] + soles_px, stood.feet[1]);
    try t.expectEqual(feet[1], stood.mouth().at[1]);
}

test "held: down the field a shot shows its jaws all through" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    for (1..4) |level| {
        var game = test_gun.gunner(@intCast(level));
        const player = &game.player;
        player.dir = .down;
        player.set_mode(.attack);
        for ([_]@TypeOf(player.move){ .light4, fight_form_pirate_gun.braced }) |move| {
            player.move = move;
            for (0..60) |tick| {
                player.mode_ticks = @intCast(tick);
                const held = InHands.of(player, &game.runs.gun, game.tick).?;
                try t.expect(held.gun.long >= jaws_seen);
            }
        }
    }
}

test "held: up or down the field its fire is on its mouth, no breech hangs under his hem" {
    const t = std.testing;
    const test_gun = @import("../test_gun.zig");
    for ([_]SheetStrip.Dir{ .up, .down }) |dir| for (1..4) |level| {
        var game = test_gun.gunner(@intCast(level));
        const player = &game.player;
        player.dir = dir;
        player.set_mode(.attack);
        for ([_]@TypeOf(player.move){ .light4, fight_form_pirate_gun.braced }) |move| {
            player.move = move;
            for (0..60) |tick| {
                player.mode_ticks = @intCast(tick);
                const held = InHands.of(player, &game.runs.gun, game.tick).?;
                const end = barrel.mouth(held.gun);
                const leaves = held.mouth();
                const seen = leaves.at[1] + soles_px - leaves.up;
                if (leaves.up > lowest) try t.expectApproxEqAbs(end[1], seen, 0.01);
                const hem = held.feet[1] - held.lift;
                if (dir == .up) try t.expect(held.gun.hand[1] + held.gun.rear < hem);
            }
        }
    };
}
