//! the Shard's hunter as he stands, runs, leaps, strikes: which strip is shown, which hangs on him

const std = @import("std");
const Player = @import("../../../Player.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const alien_shard_numbers = @import("../../../art/form/alien/shard_numbers.zig");
const fight_form_alien_shard = @import("../../../fight/form/alien/shard.zig");
const player_form_alien = @import("../alien.zig");

const Tables = alien_pack.Tables;
const Own = fight_form_alien_shard.Own;

/// a strip and the tick of it
pub const Pose = struct {
    strip: *const alien_shard_numbers.Strip,
    tick: u32,
    /// the deed it belongs to
    deed: ?fight_form_alien_shard.Now = null,
    /// it holds only him: what is in his hand hangs on it
    own: ?Own = null,
};

pub fn pose(player: *const Player) Pose {
    const carried = &player.alien.shard;
    if (player.grip != null) return self(carried, .hurt, 0);
    if (player.flinching()) return self(carried, .hurt, player.reeled -| 1);
    const baked: u32 = carried.baked;
    return switch (player.mode) {
        .idle => rests(player),
        .walk => self(carried, .walk, baked % walk_ticks),
        .run => self(carried, .run, (baked * 5 / 6) % run_ticks),
        .roll => self(carried, .dodge, player.mode_ticks),
        .attack => strikes(player),
        .swap => self(carried, .idle, baked % idle_ticks),
        .morph => self(carried, .idle, player_form_alien.stood(player, idle_ticks)),
    };
}
const idle_ticks = fight_form_alien_shard.own_strips.get(.idle).long(.right);
const walk_ticks = fight_form_alien_shard.own_strips.get(.walk).long(.right);
const run_ticks = fight_form_alien_shard.own_strips.get(.run).long(.right);
const dodge_ticks = fight_form_alien_shard.own_strips.get(.dodge).long(.down);
const call_ticks = fight_form_alien_shard.Strips.ticks;

fn strikes(player: *const Player) Pose {
    const carried = &player.alien.shard;
    const ticks = player.mode_ticks;
    const facing = player_form_alien.facing(player);
    if (fight_form_alien_shard.now(carried, player.move, ticks, facing)) |now| {
        if (now.rests()) return self(carried, .idle, @as(u32, carried.baked) % idle_ticks);
        // some moves are over a tick after their strip
        const last = now.part.strip.long(facing) - 1;
        return .{ .strip = &now.part.strip, .tick = @min(now.tick, last), .deed = now };
    }
    const act = fight_form_alien_shard.act_of(player.move) orelse return rests(player);
    const level = player_form_alien.level(player);
    return switch (act) {
        .learns => if (ticks < fight_form_alien_shard.learn_ticks)
            self(carried, .learn, ticks)
        else
            self(carried, .idle, (ticks - fight_form_alien_shard.learn_ticks) % idle_ticks),
        // drawn up he waits for the key
        .calls => self(carried, .call, @min(ticks, call_ticks(.call, level, .right) - 1)),
        .first, .second, .third, .heavy, .all => unreachable,
    };
}

// the dodge comes to rest in frames of its own as long as he then stands
fn rests(player: *const Player) Pose {
    const carried = &player.alien.shard;
    const landed = @as(u32, player.since_roll) + player.rolling.ticks;
    if (landed < dodge_ticks) return self(carried, .dodge, landed);
    return self(carried, .idle, @as(u32, carried.baked) % idle_ticks);
}

fn self(carried: *const fight_form_alien_shard.Carried, own: Own, tick: u32) Pose {
    const newest = carried.newest();
    const grown = !carried.out and fight_form_alien_shard.shapes.row(newest).grown;
    const without = if (grown) fight_form_alien_shard.tailless.getPtrConst(own) else null;
    if (without) |strip| if (strip.*) |*other| return .{
        .strip = other,
        .tick = @min(tick, other.long(.up) - 1),
        .own = own,
    };
    const strip = fight_form_alien_shard.own_strips.getPtrConst(own);
    return .{ .strip = strip, .tick = @min(tick, strip.long(.up) - 1), .own = own };
}

pub fn shown(player: *const Player) player_form_alien.Shown {
    const now = pose(player);
    const level = player_form_alien.level(player);
    const facing = player_form_alien.facing(player);
    const strip = now.strip.pictures(level, facing);
    return .{
        .set = .shard,
        .limbed = null,
        .level = level,
        .facing = facing,
        .strip = strip,
        .at = Tables.frame_at(strip, now.tick),
        .body = now.strip.body,
    };
}

test "shard: with nothing and with every shape he shows himself all the while" {
    const t = std.testing;
    const Dir = @FieldType(Player, "dir");
    const shapes = std.enums.values(fight_form_alien_shard.Shape);
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(Dir)) |dir| {
        for (0..shapes.len + 1) |held| {
            var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
            player.form = .alien;
            player.alien.held.set = .shard;
            player.alien.held.levels.set(.shard, @intCast(worn));
            player.gain = @intCast(worn - 1);
            player.dir = dir;
            if (held > 0) player.alien.shard.takes(shapes[held - 1], 1);
            for ([_]Player.Mode{ .idle, .walk, .run, .roll, .attack }) |mode| {
                player.mode = mode;
                player.since_roll = std.math.maxInt(@TypeOf(player.since_roll));
                for (0..120) |tick| {
                    player.mode_ticks = @intCast(tick);
                    player.alien.shard.step(false);
                    const now = shown(&player);
                    try t.expect(now.strip.count > now.at);
                    try t.expect(player_form_alien.body_of(now) != null);
                }
            }
        }
    };
}
