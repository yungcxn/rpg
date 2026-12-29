//! the zombie with his irons: the picture of him as he throws them, his hand and foot they hang on

const form_pack = @import("form_pack");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const fight_form_zombie_irons = @import("../../../fight/form/zombie/irons.zig");
const player_form_zombie = @import("../zombie.zig");
const player_form_zombie_shovel = @import("shovel.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_irons.Strips;
const Shown = player_form_zombie.Shown;

/// the irons' own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.irons));
}

fn pose_of(player: *const Player) ?fight_form_zombie_irons.Pose {
    if (player.mode != .attack) return null;
    return fight_form_zombie_irons.pose(player.move, player.mode_ticks, .{
        .gain = level_of(player) - 1,
        .place = player.zombie.irons.place,
    });
}

/// null: he does as he does without them, they only hang on him
pub fn shown(player: *const Player) ?Shown {
    const pose = pose_of(player) orelse return null;
    const own = player_form_zombie.body_level(player);
    const side = if (pose.move == .round) .right else player_form_zombie.facing(player);
    const strip = Body.strip(pose.move, own, side);
    return .{
        .move = null,
        .sheet = .irons,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
        .tick = pose.tick,
    };
}

fn whirling(player: *const Player) bool {
    return player.mode == .attack and player.move == fight_form_zombie_irons.whirls;
}

/// as he turns he looks after them
pub fn looks(player: *const Player) form_pack.Facing {
    const place = player.zombie.irons.place;
    if (whirling(player)) return player_form_zombie_shovel.looks_at(place);
    return player_form_zombie.facing(player);
}

pub fn looks_left(player: *const Player) bool {
    const place = player.zombie.irons.place;
    if (whirling(player)) return player_form_zombie_shovel.is_left(place);
    return player.dir == .left;
}

/// the whirl's pictures are drawn all the way round
pub fn flips(player: *const Player) bool {
    return player.dir == .left and !whirling(player);
}

/// he runs by the stick, the strip moves him no step
pub fn stays(player: *const Player) bool {
    return player.mode == .attack and player.move == fight_form_zombie_irons.hauls;
}

/// px on the ground and up where the iron on his wrist is, on his ankle
pub const Held = struct { wrist: [3]f64, ankle: [3]f64 };

pub fn held(player: *const Player, feet: [2]f64) Held {
    const frame = player_form_zombie.shown(player).frame();
    const flip = flips(player);
    return .{
        .wrist = place_of(feet, frame.mark(.wrist), flip, 0.9),
        .ankle = place_of(feet, frame.mark(.ankle), flip, -0.8),
    };
}

fn place_of(feet: [2]f64, mark: [2]i8, flip: bool, nearer: f64) [3]f64 {
    const x: f64 = @floatFromInt(mark[0]);
    const least_up = 0.4;
    return .{
        feet[0] + if (flip) -x else x,
        feet[1] + nearer,
        @max(least_up, @as(f64, @floatFromInt(-@as(i32, mark[1])))),
    };
}

test "irons: wrist and ankle are on him on every tick, to every side" {
    const std = @import("std");
    const t = std.testing;
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .irons;
    const all = [_]@TypeOf(player.move){
        .light1,                            .heavy,
        fight_form_zombie_irons.hauls,      fight_form_zombie_irons.stops,
        fight_form_zombie_irons.jerks_back, fight_form_zombie_irons.taken,
        fight_form_zombie_irons.whirls,     fight_form_zombie_irons.lets_fly,
    };
    for (1..zombie_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.scariness = @intCast(level);
        player.dir = dir;
        const modes = [_]@TypeOf(player.mode){ .attack, .idle, .walk, .run, .roll };
        for (all) |move| for (modes) |mode| {
            for (0..80) |tick| {
                player.mode = mode;
                player.move = move;
                player.mode_ticks = @intCast(tick);
                player.zombie.irons.place = @intCast(tick % 36);
                const own = held(&player, .{ 100, 80 });
                for ([_][3]f64{ own.wrist, own.ankle }) |at| {
                    try t.expect(@abs(at[0] - 100) < 24 and at[2] < 30);
                }
            }
        };
    };
}
