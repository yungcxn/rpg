//! the zombie before his plough: the picture of him, and where its rope leaves him on that tick

const std = @import("std");
const form_pack = @import("form_pack");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const zombie_rope_places = @import("../../../art/form/zombie/rope_places.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const fight_form_zombie_plough = @import("../../../fight/form/zombie/plough.zig");
const player_form_zombie = @import("../zombie.zig");
const opposite = @import("candelabra.zig").opposite;

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_plough.Strips;
const Pose = fight_form_zombie_plough.Pose;
const Shown = player_form_zombie.Shown;
const ticks_of = fight_form_zombie_plough.ticks_of;

/// the plough's own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.plough));
}

/// ticks he turns round and heaves it after him; from this one on he looks there
pub const turn_ticks = ticks_of(.about);
const looks_from = 10;

fn pose_of(player: *const Player) Pose {
    // his crows have it: it hangs as at rest, whatever he does
    if (player.fighter() != .plough) return looped(.idle, player.mode_ticks);
    if (player.grip != null) return .{ .move = .hurt, .tick = 0 };
    const falls = fight_form_zombie.lurch.falls;
    return switch (player.mode) {
        .attack => fight_form_zombie_plough.pose(
            player.move,
            player.mode_ticks,
            level_of(player) - 1,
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
    const since_turned = player.zombie.plough.since_turned;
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
    return if (pose_of(player).move == .about) opposite(player.dir) else player.dir;
}

/// the way he looks in it on this tick
fn looks_to(player: *const Player) SheetStrip.Dir {
    const pose = pose_of(player);
    return if (pose.move == .about and pose.tick < looks_from) opposite(player.dir) else player.dir;
}

fn side_of(dir: SheetStrip.Dir) form_pack.Facing {
    return switch (dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

pub fn shown(player: *const Player) Shown {
    const pose = pose_of(player);
    const own = player_form_zombie.body_level(player);
    const side = side_of(strip_dir(player));
    const strip = Body.strip(pose.move, own, side);
    return .{
        .move = null,
        .sheet = .plough,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
        .tick = pose.tick,
    };
}

/// how he has its rope on this tick, px round his feet as seen
pub fn told(player: *const Player) zombie_rope_places.Told {
    const pose = pose_of(player);
    const strip = Body.strip(pose.move, 1, side_of(strip_dir(player)));
    const at = strip.first + Tables.frame_at(strip, pose.tick);
    var own = zombie_rope_places.told(at - player_form_zombie.first_of(Body, 1));
    if (!looks_left(player)) return own;
    for ([_]*[2]f64{ &own.at, &own.over, &own.fist }) |spot| spot[0] = -spot[0];
    return own;
}

/// px as seen the strip he is in still takes him on
pub fn left_to_go(player: *const Player) f64 {
    const now = shown(player);
    var out: f64 = 0;
    var until: u32 = 0;
    for (Tables.frames[now.strip.first..][0..now.strip.count]) |*frame| {
        until += frame.ticks;
        if (until <= now.tick) continue;
        const share = @as(f64, @floatFromInt(@min(frame.ticks, until - now.tick))) /
            @as(f64, @floatFromInt(frame.ticks));
        out += share * @as(f64, @floatFromInt(frame.go)) / 10;
    }
    return out;
}

/// he treads as slow as it is heavy: the share of his strip's px he goes
pub fn pace(player: *const Player) f32 {
    if (player.mode != .attack or player.move != fight_form_zombie_plough.pulls) return 1;
    return @floatCast(fight_form_zombie_plough.pace[level_of(player) - 1]);
}

pub fn looks(player: *const Player) form_pack.Facing {
    return side_of(looks_to(player));
}

pub fn looks_left(player: *const Player) bool {
    return looks_to(player) == .left;
}

pub fn flips(player: *const Player) bool {
    return strip_dir(player) == .left;
}

test "plough: its rope leaves his shoulder on every tick of every move, every way he looks" {
    const t = std.testing;
    try t.expectEqual(frames_of(1), zombie_rope_places.count());
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .plough;
    for (1..zombie_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.zombie.held.levels.set(.plough, @intCast(level));
        player.dir = dir;
        for (std.enums.values(@TypeOf(player.move))) |move| {
            if (fight_form_zombie_plough.act_of(move) == null) continue;
            for (std.enums.values(@FieldType(Player, "mode"))) |mode| for (0..140) |tick| {
                player.mode = mode;
                player.move = move;
                player.mode_ticks = @intCast(tick);
                const own = told(&player);
                try t.expect(@abs(own.at[0]) < 24 and own.at[1] > -24 and own.at[1] < 6);
                try t.expect(shown(&player).frame().ticks > 0);
            };
        }
    };
}

fn frames_of(level: u2) usize {
    var out: usize = 0;
    for (std.enums.values(Body.Move)) |move| for (std.enums.values(form_pack.Facing)) |side| {
        out += Body.strip(move, level, side).count;
    };
    return out;
}

test "plough: turning round shows him the way he came, and he looks there half way" {
    const t = std.testing;
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .plough;
    player.zombie.held.levels.set(.plough, 1);
    player.mode = .idle;
    for ([_]SheetStrip.Dir{ .right, .left }) |dir| {
        player.dir = dir;
        player.zombie.plough.since_turned = 0;
        try t.expectEqual(dir == .right, flips(&player));
        try t.expectEqual(dir == .right, looks_left(&player));
        player.zombie.plough.since_turned = looks_from;
        try t.expectEqual(dir == .right, flips(&player));
        try t.expectEqual(dir == .left, looks_left(&player));
        player.zombie.plough.since_turned = turn_ticks;
        try t.expectEqual(dir == .left, flips(&player));
    }
}
