//! the werewolf's change as drawn: the man in his own coat, what flies off him, his skin, the hide

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const daylight = @import("engine:daylight.zig");
const ease = @import("engine:ease.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const stored = @import("../../../art/base/stored.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_pack = @import("../../../art/player/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Player = @import("../../../Player.zig");
const SystemFormWolfChange = @import("../../../system/form/wolf/Change.zig");
const system_form_wolf = @import("../../../system/form/wolf.zig");
const key_bias = @import("../../key_bias.zig");

const Fx = wolf_pack.Of(.morphfx);

// the layers of his frames that show the man, a coat each, and what lies before the man
const men = blk: {
    var out: [player_pack.levels]u8 = undefined;
    for (&out, 1..) |*layer, coat| layer.* = wolf_pack.layer_named(
        .morph,
        std.fmt.comptimePrint("man{d}", .{coat}),
    ).?;
    break :blk out;
};
const front = wolf_pack.layer_named(.morph, "front").?;

/// how far before the wolf a layer of his change is drawn; null: the man in another coat
pub fn layer_key(player: *const Player, layer: u8) ?f32 {
    if (layer == front) return key_bias.sword_front;
    return if (layer == men[player.level -| 1]) key_bias.carried else null;
}

// what a change leaves, from the back: behind him, before him, flat on the ground
const Strips = struct {
    behind: []const Fx.Move,
    before: []const Fx.Move,
    leaves: Fx.Move,
    ground: Fx.Move,
    turf: Fx.Move,
    rags: ?[3]Fx.Move = null,
    cloth: ?[3]Fx.Move = null,
};
const into: Strips = .{
    .behind = &.{.in_far},
    .before = &.{.in_air},
    .leaves = .in_leaves,
    .ground = .in_ground,
    .turf = .in_turf,
    .rags = .{ .in_rags1, .in_rags2, .in_rags3 },
    .cloth = .{ .in_cloth1, .in_cloth2, .in_cloth3 },
};
const back: Strips = .{
    .behind = &.{ .hide, .back_far },
    .before = &.{.back_air},
    .leaves = .back_leaves,
    .ground = .back_ground,
    .turf = .back_turf,
};
const dust = [player_pack.levels]Fx.Move{ .dust1, .dust2, .dust3, .dust4, .dust5 };
const skins = [player_pack.levels]Fx.Move{ .skin1, .skin2, .skin3, .skin4, .skin5 };

// a wide picture lies in two pieces
const pieces_most = 2;
pub const max_sprites = 2 * 8 * pieces_most;
pub const max_ground = 2 * 2 * pieces_most;

/// the row of the hide and of what flies behind him
const behind_key = -4;

pub fn add(sorted: *Sorted, change: *const SystemFormWolfChange) void {
    if (change.back.live()) {
        add_run(sorted, &change.back, back);
        if (!change.back.left) put(sorted, &change.back, .breath, key_bias.shot);
    }
    if (!change.into.live()) return;
    add_run(sorted, &change.into, into);
    const run = &change.into;
    put(sorted, run, dust[run.coat - 1], behind_key);
    add_skin(sorted, run);
}

fn add_run(sorted: *Sorted, run: *const SystemFormWolfChange.Run, strips: Strips) void {
    if (run.earth) lay(sorted, run, strips.ground);
    if (run.grass) lay(sorted, run, strips.turf);
    for (strips.behind) |strip| put(sorted, run, strip, behind_key);
    const cloth = cloth_of(run.coat);
    if (strips.rags) |rags| put(sorted, run, rags[cloth], behind_key);
    if (strips.cloth) |torn| put(sorted, run, torn[cloth], key_bias.shot);
    if (run.grass) put(sorted, run, strips.leaves, key_bias.shot);
    for (strips.before) |strip| put(sorted, run, strip, key_bias.shot);
}

// the red cape, brown lined red, red lined brown
fn cloth_of(coat: u3) usize {
    return switch (coat) {
        0, 1 => 0,
        2, 3, 4 => 1,
        5, 6, 7 => 2,
    };
}

fn at_of(run: *const SystemFormWolfChange.Run) [2]f32 {
    return .{ @floatFromInt(run.at[0]), @floatFromInt(run.at[1]) };
}

fn put(sorted: *Sorted, run: *const SystemFormWolfChange.Run, strip: Fx.Move, nudge: f32) void {
    const frame = run.frame(strip) orelse return;
    const at = at_of(run);
    for (wolf_pack.pieces(frame)) |piece| {
        sorted.add_keyed(player_form_wolf.placed_piece(piece, at, run.flip), at[1] + nudge);
    }
}

fn lay(sorted: *Sorted, run: *const SystemFormWolfChange.Run, strip: Fx.Move) void {
    const frame = run.frame(strip) orelse return;
    for (wolf_pack.pieces(frame)) |piece| {
        const torn = player_form_wolf.placed_piece(piece, at_of(run), run.flip);
        sorted.add_ground(cell.flat(torn));
    }
}

fn add_skin(sorted: *Sorted, run: *const SystemFormWolfChange.Run) void {
    const throw = if (SystemFormWolfChange.throws[run.level - 1]) |*throw| throw else return;
    const shown = throw.at(run.age) orelse return;
    const strip = Fx.strip(skins[run.coat - 1], run.level, .right);
    const from = at_of(run);
    const row = @round(from[1] + shown.y);
    const x = @round(if (run.flip) from[0] - shown.x else from[0] + shown.x);
    for (wolf_pack.pieces(&wolf_pack.frames[strip.first + shown.quarter])) |piece| {
        // turned over it still lies on its lowest px
        const sunk: f32 = if (shown.lies) @floatFromInt(piece.foot[1] - 1) else 0;
        const at = [2]f32{ x, row - @round(shown.up) - sunk };
        const drawn = player_form_wolf.placed_piece(piece, at, run.flip);
        sorted.add_keyed(drawn, row + key_bias.shot);
    }
}

// what comes out of the torn back is hot and wet: by night it gives the light the change is seen
// by, up with the blows from inside, down as he stands
const heat_color = 0xa87860;
const heat_radius = [wolf_pack.levels]f32{ 38, 44, 52 };
const heat_up = 14;
const kindles = 54;
const cools = 40;

pub fn light(player: *const Player, sun: [3]f32, sprite: layout.Sprite) ?layout.Light {
    if (!system_form_wolf.own_change(player)) return null;
    const passed: f32 = @floatFromInt(player.mode_ticks);
    const left: f32 = @floatFromInt(player.morph_len() -| player.mode_ticks);
    const share = @min(1, passed / kindles, left / cools);
    const at = stored.stand(sprite);
    return .{
        .x = at[0],
        .y = at[1] - 1,
        .radius = heat_radius[player_form_wolf.body_level(player) - 1] * ease.smoothstep(share),
        .color = daylight.by_night(heat_color, sun),
        .height = heat_up,
    };
}

test "each coat shows its own man, its own cloth, and never another's" {
    const t = std.testing;
    const Game = @import("../../../Game.zig");
    var player = Game.init_plain().player;
    for (1..player_pack.levels + 1) |coat| {
        player.level = @intCast(coat);
        var shown: usize = 0;
        for (men) |layer| shown += @intFromBool(layer_key(&player, layer) != null);
        try t.expectEqual(1, shown);
        try t.expect(layer_key(&player, front).? > layer_key(&player, men[coat - 1]).?);
    }
}

test "a change draws no more than it has room for, on its ground and over it" {
    const t = std.testing;
    var most = [2]usize{ 0, 0 };
    for (1..wolf_pack.levels + 1) |level| for (0..400) |age| {
        const run: SystemFormWolfChange.Run = .{
            .age = @intCast(age),
            .level = @intCast(level),
            .grass = true,
        };
        const change: SystemFormWolfChange = .{ .into = run, .back = run };
        var room: Sorted.Buffers(max_sprites + 1, max_ground + 1) = .{};
        var sorted = room.sorted();
        add(&sorted, &change);
        most = .{ @max(most[0], sorted.n), @max(most[1], sorted.n_ground) };
    };
    try t.expect(most[0] > 0 and most[0] <= max_sprites);
    try t.expect(most[1] > 0 and most[1] <= max_ground);
}
