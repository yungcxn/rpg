//! the zombie with his candelabra: the picture of him, and where it stands on that tick

const std = @import("std");
const form_pack = @import("form_pack");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const zombie_lamp_places = @import("../../../art/form/zombie/lamp_places.zig");
const number = @import("../../../art/base/number.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const fight_form_zombie_candelabra = @import("../../../fight/form/zombie/candelabra.zig");
const player_form_zombie = @import("../zombie.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_candelabra.Strips;
const Pose = fight_form_zombie_candelabra.Pose;
const Shown = player_form_zombie.Shown;
const ticks_of = fight_form_zombie_candelabra.ticks_of;

/// the candelabra's own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.candelabra));
}

/// ticks he turns round with it as he stands
pub const turn_ticks = ticks_of(.about);

fn pose_of(player: *const Player) Pose {
    if (player.grip != null) return .{ .move = .hurt, .tick = 0 };
    const falls = fight_form_zombie.lurch.falls;
    const own = &player.zombie.candelabra;
    return switch (player.mode) {
        .attack => fight_form_zombie_candelabra.pose(
            player.move,
            player.mode_ticks,
            level_of(player) - 1,
            own.tears_big,
        ),
        .walk => looped(.walk, player.mode_ticks),
        .run => looped(.run, player.mode_ticks),
        .roll => if (player.mode_ticks < falls)
            .{ .move = .dash, .tick = player.mode_ticks }
        else
            .{ .move = .land, .tick = player.mode_ticks - falls },
        .idle, .swap, .morph => stands(player),
    };
}

// what brought him to a stand plays out as long as he then stands
fn stands(player: *const Player) Pose {
    const risen = @as(u32, player.since_roll) + fight_form_zombie.lurch.rises;
    if (risen < ticks_of(.land)) return .{ .move = .land, .tick = risen };
    const since_struck = player.zombie.since_struck;
    if (since_struck < ticks_of(.hurt)) return .{ .move = .hurt, .tick = since_struck };
    const since_turned = player.zombie.candelabra.since_turned;
    if (since_turned < turn_ticks) return .{ .move = .about, .tick = since_turned };
    const halting = player.zombie.halts and player.since_run <= ticks_of(.halt);
    if (halting) return .{ .move = .halt, .tick = player.since_run -| 1 };
    return looped(if (player.tired) .tired else .idle, player.mode_ticks);
}

fn looped(move: Body.Move, ticks: u32) Pose {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const length: f64 = @floatFromInt(ticks_of(move));
    const all: f64 = @floatFromInt(ticks);
    return .{ .move = move, .tick = @intFromFloat(all - @floor(all / length) * length) };
}

/// the way his strip begins: turning round it is the one he looked before
fn strip_dir(player: *const Player) SheetStrip.Dir {
    if (pose_of(player).move != .about) return player.dir;
    return opposite(player.dir);
}

pub fn opposite(dir: SheetStrip.Dir) SheetStrip.Dir {
    return switch (dir) {
        .right => .left,
        .left => .right,
        .down => .up,
        .up => .down,
    };
}

fn side_of(player: *const Player) form_pack.Facing {
    return switch (strip_dir(player)) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

pub fn shown(player: *const Player) Shown {
    const pose = pose_of(player);
    const own = player_form_zombie.body_level(player);
    const side = side_of(player);
    const strip = Body.strip(pose.move, own, side);
    return .{
        .move = null,
        .sheet = .candle,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
        .tick = pose.tick,
    };
}

/// how he has the stand on this tick, px round his feet as seen
pub fn told(player: *const Player) zombie_lamp_places.Told {
    const pose = pose_of(player);
    const strip = Body.strip(pose.move, 1, side_of(player));
    const at = strip.first + Tables.frame_at(strip, pose.tick);
    const nth = at - player_form_zombie.first_of(Body, 1);
    var own = zombie_lamp_places.told(level_of(player), nth);
    if (strip_dir(player) != .left) return own;
    own.way = number.past(180 - own.way, 360);
    own.at[0] = -own.at[0];
    return own;
}

fn sweeping(player: *const Player) bool {
    if (player.mode != .attack) return false;
    const act = fight_form_zombie_candelabra.act_of(player.move) orelse return false;
    return act == .sweeps and player.mode_ticks < fight_form_zombie_candelabra.swept_at;
}

// as it goes round low he turns after it
fn looks_after(player: *const Player) SheetStrip.Dir {
    if (!sweeping(player)) return player.dir;
    const way = told(player).way;
    const across = player.dir == .right or player.dir == .left;
    const front_from: f64 = if (across) 48 else 45;
    if (way >= front_from and way < 180 - front_from) return .down;
    if (!across and way >= 225 and way < 315) return .up;
    return if (way > 90 and way < 270) .left else .right;
}

pub fn looks(player: *const Player) form_pack.Facing {
    return switch (looks_after(player)) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

pub fn looks_left(player: *const Player) bool {
    return looks_after(player) == .left;
}

pub fn flips(player: *const Player) bool {
    return strip_dir(player) == .left;
}

test "candelabra: it stands by him on every tick of every move, every way he looks" {
    const t = std.testing;
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .candelabra;
    for (1..zombie_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.zombie.held.levels.set(.candelabra, @intCast(level));
        player.dir = dir;
        for (std.enums.values(@TypeOf(player.move))) |move| {
            if (fight_form_zombie_candelabra.act_of(move) == null) continue;
            for (std.enums.values(@FieldType(Player, "mode"))) |mode| for (0..140) |tick| {
                player.mode = mode;
                player.move = move;
                player.mode_ticks = @intCast(tick);
                const own = told(&player);
                const far = @abs(own.at[0]) < 24 and @abs(own.at[1]) < 20;
                try t.expect(far and @abs(own.tilt) <= 102 and own.way < 360);
                try t.expect(shown(&player).frame().ticks > 0);
            };
        }
    };
}

test "candelabra: as it sweeps he looks after it, and turning round shows the way he came" {
    const t = std.testing;
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .candelabra;
    for ([_]SheetStrip.Dir{ .right, .left }) |dir| {
        player.dir = dir;
        player.mode = .attack;
        player.move = fight_form_zombie_candelabra.sweeps;
        player.mode_ticks = 0;
        try t.expectEqual(dir == .left, looks_left(&player));
        player.mode_ticks = fight_form_zombie_candelabra.swept_at - 1;
        try t.expectEqual(dir == .right, looks_left(&player));
        player.mode = .idle;
        player.zombie.candelabra.since_turned = 0;
        try t.expectEqual(dir == .right, flips(&player));
        player.zombie.candelabra.since_turned = turn_ticks;
        try t.expectEqual(dir == .left, flips(&player));
    }
}
