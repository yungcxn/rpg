//! the zombie before his box: he pulls its chain, else he does as he does without it

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const fight_form_zombie_casket = @import("../../../fight/form/zombie/casket.zig");
const player_form_zombie = @import("../zombie.zig");

const Tables = zombie_pack.Tables;
pub const Body = fight_form_zombie_casket.Strips;
const Shown = player_form_zombie.Shown;

/// the box's own level
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.zombie.held.levels.get(.casket));
}

/// ticks of his pull, null: he does not pull now
fn pulling(player: *const Player) ?u32 {
    const since: u32 = switch (player.mode) {
        .attack => switch (fight_form_zombie_casket.act_of(player.move) orelse return null) {
            .reaches, .takes, .spits => @min(player.mode_ticks, player.zombie.casket.since_pulled),
            .chews => player.zombie.casket.since_pulled,
        },
        .idle => player.zombie.casket.since_pulled,
        .walk, .run, .roll, .swap, .morph => return null,
    };
    const struck = player.zombie.since_struck < player_form_zombie.hurt_ticks(player);
    if (struck and player.mode == .idle) return null;
    return if (since < fight_form_zombie_casket.ticks_of(.pull)) since else null;
}

/// null: he does as he does without it
pub fn shown(player: *const Player) ?Shown {
    if (player.mode == .attack and player.niche.run_ticks > 0) return walks_on(player);
    const tick = pulling(player) orelse {
        if (player.mode != .attack) return null;
        return player_form_zombie.looped(player, if (player.tired) .tired else .idle);
    };
    const own = player_form_zombie.body_level(player);
    const side = player_form_zombie.facing(player);
    const strip = Body.strip(.pull, own, side);
    return .{
        .move = null,
        .sheet = .box,
        .level = own,
        .facing = side,
        .strip = strip,
        .at = Tables.frame_at(strip, tick),
        .tick = tick,
    };
}

/// of his walk's pace: so much slower his strip runs as the lid is at it
const treads = 0.6;

fn walks_on(player: *const Player) Shown {
    const own = player_form_zombie.body_level(player);
    const side = player_form_zombie.facing(player);
    // floats: the release lib takes no runtime integer divide
    const round: f64 = @floatFromInt(player_form_zombie.Him.ticks(.walk, own, side));
    const gone = @as(f64, @floatFromInt(player.niche.run_ticks)) * treads;
    const tick: u32 = @intFromFloat(gone - @floor(gone / round) * round);
    return player_form_zombie.posed(player, .walk, tick);
}

/// where its chain hangs from, px round his feet as seen
pub fn hand(player: *const Player) [2]f64 {
    const mark = player_form_zombie.shown(player).frame().mark(.hand);
    const x: f64 = @floatFromInt(mark[0]);
    return .{ if (player.dir == .left) -x else x, @floatFromInt(mark[1]) };
}

test "casket: he always has its chain in his hand, on every tick, every way he looks" {
    const t = std.testing;
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .casket;
    for (1..zombie_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.zombie.body = @intCast(level);
        player.zombie.held.levels.set(.casket, @intCast(level));
        player.dir = dir;
        for (std.enums.values(@FieldType(Player, "mode"))) |mode| for (0..90) |tick| {
            player.mode = mode;
            player.move = .heavy;
            player.mode_ticks = @intCast(tick);
            player.zombie.casket.since_pulled = @intCast(tick / 2);
            const at = hand(&player);
            // in the lurch he lies
            try t.expect(@abs(at[0]) < 40 and at[1] < 8 and at[1] > -30);
            try t.expect(at[0] != 0 or at[1] != 0);
        };
    };
}

test "casket: he pulls, then stands; walking as it is at work he treads on, slower than he walks" {
    const t = std.testing;
    var player = @import("../../../Game.zig").init_plain().player;
    player.form = .zombie;
    player.zombie.held.set = .casket;
    player.zombie.held.levels.set(.casket, 1);
    player.mode = .attack;
    player.move = .heavy;
    player.zombie.casket.since_pulled = 0;
    try t.expectEqual(.box, shown(&player).?.sheet);
    player.mode_ticks = 90;
    player.zombie.casket.since_pulled = 90;
    try t.expectEqual(.idle, shown(&player).?.move);
    player.niche.run_ticks = 10;
    try t.expectEqual(.walk, shown(&player).?.move);
    try t.expectEqual(6, shown(&player).?.tick);
    player.mode = .walk;
    try t.expectEqual(null, shown(&player));
}
