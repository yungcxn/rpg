//! the zombie with his gallows: the picture of him, and how the post stands on that tick

const std = @import("std");
const form_pack = @import("form_pack");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const gibbet = @import("../../../art/form/zombie/gibbet.zig");
const zombie_gibbet_places = @import("../../../art/form/zombie/gibbet_places.zig");
const number = @import("../../../art/base/number.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const fight_form_zombie_gallows = @import("../../../fight/form/zombie/gallows.zig");
const player_form_zombie = @import("../zombie.zig");
const player_form_zombie_shovel = @import("shovel.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_gallows.Strips;
const Pose = fight_form_zombie_gallows.Pose;
const Shown = player_form_zombie.Shown;
const ticks_of = fight_form_zombie_gallows.ticks_of;

/// the gallows' own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.gallows));
}

// each level is carried its own way
const Carried = enum { idle, walk, run, halt };
fn carried(comptime what: Carried, level: u2) Body.Move {
    return switch (level) {
        0, 1 => @field(Body.Move, @tagName(what) ++ "1"),
        2 => @field(Body.Move, @tagName(what) ++ "2"),
        3 => @field(Body.Move, @tagName(what) ++ "3"),
    };
}

fn pose_of(player: *const Player) Pose {
    if (player.grip != null) return .{ .move = .hurt, .tick = 0 };
    const level = level_of(player);
    const falls = fight_form_zombie.lurch.falls;
    const own = &player.zombie.gallows;
    return switch (player.mode) {
        .attack => fight_form_zombie_gallows.pose(player.move, player.mode_ticks, .{
            .held = player.niche.held_ticks,
            .phase = own.phase,
            .phase_ticks = own.phase_ticks,
            .pull = own.pull,
        }),
        .walk => looped(carried(.walk, level), player.mode_ticks),
        .run => looped(carried(.run, level), player.mode_ticks),
        .roll => if (player.mode_ticks < falls)
            .{ .move = .dash, .tick = player.mode_ticks }
        else
            .{ .move = .land, .tick = player.mode_ticks - falls },
        .idle, .swap, .morph => stands(player, level),
    };
}

// what brought him to a stand plays out as long as he then stands
fn stands(player: *const Player, level: u2) Pose {
    const risen = @as(u32, player.since_roll) + fight_form_zombie.lurch.rises;
    if (risen < ticks_of(.land)) return .{ .move = .land, .tick = risen };
    const since_struck = player.zombie.since_struck;
    if (since_struck < ticks_of(.hurt)) return .{ .move = .hurt, .tick = since_struck };
    const halt = carried(.halt, level);
    const halting = player.zombie.halts and player.since_run <= ticks_of(halt);
    if (halting) return .{ .move = halt, .tick = player.since_run -| 1 };
    return looped(if (player.tired) .tired else carried(.idle, level), player.mode_ticks);
}

fn looped(move: Body.Move, ticks: u32) Pose {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const length: f64 = @floatFromInt(ticks_of(move));
    const all: f64 = @floatFromInt(ticks);
    return .{ .move = move, .tick = @intFromFloat(all - @floor(all / length) * length) };
}

pub fn shown(player: *const Player) Shown {
    const pose = pose_of(player);
    const own = player_form_zombie.body_level(player);
    const side = player_form_zombie.facing(player);
    const strip = Body.strip(pose.move, own, side);
    return .{
        .move = null,
        .sheet = .gallows,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
        .tick = pose.tick,
    };
}

/// how he has the post on this tick, px round his feet
pub fn post(player: *const Player) zombie_gibbet_places.Stands {
    const pose = pose_of(player);
    const strip = Body.strip(pose.move, 1, player_form_zombie.facing(player));
    const at = strip.first + Tables.frame_at(strip, pose.tick);
    const nth = at - player_form_zombie.first_of(Body, 1);
    var own = zombie_gibbet_places.stands(level_of(player), nth);
    if (player.dir != .left) return own;
    own.points = number.past(180 - own.points, 360);
    own.at[0] = -own.at[0];
    return own;
}

/// where on the post's way round him it is, 36 places from his right on, clockwise; null: he does
/// not turn with it
fn turned_to(player: *const Player) ?u8 {
    if (player.mode != .attack) return null;
    const act = fight_form_zombie_gallows.act_of(player.move) orelse return null;
    const ticks = switch (act) {
        .rounds => player.mode_ticks,
        .runs_out => if (player.zombie.gallows.phase == .rounds)
            player.zombie.gallows.phase_ticks
        else
            return null,
        .nooses, .nooses_again, .drags, .sways, .steadies, .takes_home => return null,
    };
    const winds = fight_form_zombie_gallows.winds;
    const settles = fight_form_zombie_gallows.round_ticks - 16;
    if (ticks < winds or ticks >= settles) return null;
    return @intFromFloat(number.past(number.half_even(post(player).points / 10), 36));
}

/// as he goes round with it he looks after it
pub fn looks(player: *const Player) form_pack.Facing {
    const place = turned_to(player) orelse return player_form_zombie.facing(player);
    return player_form_zombie_shovel.looks_at(place);
}

pub fn looks_left(player: *const Player) bool {
    const place = turned_to(player) orelse return player.dir == .left;
    return player_form_zombie_shovel.is_left(place);
}

test "gallows: the post is in his hands on every tick, every way he looks, at every level" {
    const t = std.testing;
    const SheetStrip = @import("engine:sheet/Strip.zig");
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .gallows;
    const all = [_]@TypeOf(player.move){
        .light1,
        .heavy,
        fight_form_zombie_gallows.throws_again,
        fight_form_zombie_gallows.drags,
        fight_form_zombie_gallows.sways,
        fight_form_zombie_gallows.steadies,
        fight_form_zombie_gallows.runs_out,
        fight_form_zombie_gallows.takes_home,
    };
    for (1..zombie_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.zombie.held.levels.set(.gallows, @intCast(level));
        player.dir = dir;
        for (all) |move| for (std.enums.values(@FieldType(Player, "mode"))) |mode| {
            for (0..110) |tick| {
                player.mode = mode;
                player.move = move;
                player.mode_ticks = @intCast(tick);
                player.zombie.gallows.phase_ticks = @intCast(tick);
                const own = post(&player);
                try t.expect(own.hold > 0);
                try t.expect(@abs(own.at[0]) < 24 and own.at[2] < 34);
                const seen = gibbet.picture(@intCast(level), own);
                try t.expect(seen.nth < seen.strip.count);
                try t.expect(shown(&player).frame().ticks > 0);
            }
        };
    };
}
