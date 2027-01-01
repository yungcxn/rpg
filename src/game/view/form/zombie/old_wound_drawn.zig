//! the zombie's change as drawn: the blade through him, the man in his coat, what flies and rusts

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const daylight = @import("engine:daylight.zig");
const ease = @import("engine:ease.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../../Player.zig");
const stored = @import("../../../art/base/stored.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_old_wound = @import("../../../player/form/zombie/old_wound.zig");
const OldWound = @import("../../../system/form/zombie/OldWound.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = zombie_pack.Tables;
const Steel = player_form_zombie_old_wound.Steel;
const Fx = OldWound.Fx;
const Way = player_form_zombie_old_wound.Way;

/// the sword stands in the turf so far down the screen from him (morph_wound.py back)
const stands_at = std.EnumArray(@import("form_pack").Facing, f32).init(.{
    .down = 14,
    .up = -9,
    .right = 2,
});

// himself in five pieces, the sword in two; each way's loose things, a wide one in two
pub const max_sprites = 7 + 2 * 4;
pub const max_ground = 2 * 2;

/// the sword, the thorn, and him where the man is still or again there
pub fn add_body(sorted: *Sorted, player: *const Player, at: [2]f32, feet_key: f32) void {
    const flip = player.dir == .left;
    const body = player_form_zombie_old_wound.body(player);
    const first = player_form_zombie_old_wound.himself(player);
    for (Tables.pieces(body)) |*piece| {
        const nudge: f32 = switch (player_form_zombie_old_wound.place(player, piece.layer)) {
            .behind => -0.06,
            .himself => if (piece == first) continue else 0.01,
            .before => 0.06,
            .nowhere => continue,
        };
        const drawn = player_form_zombie.placed_piece(piece.*, at, flip);
        sorted.add_keyed(player_form_zombie.flashed(player, drawn), feet_key + nudge);
    }
    for (Tables.pieces(player_form_zombie_old_wound.steel(player))) |piece| {
        const nudge: f32 = switch (@as(Steel.Layer, @fromBackingInt(@intCast(piece.layer)))) {
            .usteel => -0.03,
            .steel => 0.03,
        };
        const drawn = player_form_zombie.placed_piece(piece, at, flip);
        sorted.add_keyed(player_form_zombie.flashed(player, drawn), feet_key + nudge);
    }
}

/// what flies off him and lies where he changed
pub fn add_field(sorted: *Sorted, wound: *const OldWound) void {
    add_run(sorted, &wound.into, .into);
    add_run(sorted, &wound.back, .back);
}

fn add_run(sorted: *Sorted, run: *const OldWound.Run, way: Way) void {
    const frame = run.frame(way) orelse return;
    const at = [2]f32{ @floatFromInt(run.stood.at[0]), @floatFromInt(run.stood.at[1]) };
    for (Tables.pieces(frame)) |piece| {
        const drawn = player_form_zombie.placed_piece(piece, at, run.flip);
        const key = at[1] + switch (@as(Fx.Layer, @fromBackingInt(@intCast(piece.layer)))) {
            // the water closes over what falls into it
            .lies => {
                if (!run.stood.water) sorted.add_ground(cell.flat(drawn));
                continue;
            },
            .air => if (run.facing == .down) key_bias.sword_front else key_bias.sword_behind,
            .stands => stands_at.get(run.facing),
            .flies, .fliesb => key_bias.shot,
        };
        sorted.add_keyed(drawn, key);
    }
}

// by night: what was warm in him goes out at the wound and comes back to it; in between it is dark
// for a beat, then something cold gets up
const Glow = struct { color: u32, radius: f32 };
const warm: Glow = .{ .color = 0xb87848, .radius = 42 };
const cold: Glow = .{ .color = 0x586898, .radius = 30 };
const glow_up = 9;

/// frames of the clip it comes and goes in
const Burns = struct { from: f32, whole: f32, dims: f32, gone: f32 };
const warmth = std.EnumArray(Way, Burns).init(.{
    .into = .{ .from = 0, .whole = 5, .dims = 14, .gone = 26 },
    .back = .{ .from = 7, .whole = 12, .dims = 22, .gone = 31 },
});
const chill = std.EnumArray(Way, Burns).init(.{
    .into = .{ .from = 37, .whole = 41, .dims = 46, .gone = 51 },
    .back = .{ .from = 0, .whole = 3, .dims = 6, .gone = 9 },
});

fn share_of(burns: Burns, frame: f32) f32 {
    const comes = (frame - burns.from) / (burns.whole - burns.from);
    const goes = (frame - burns.dims) / (burns.gone - burns.dims);
    return ease.smoothstep(std.math.clamp(comes, 0, 1)) *
        (1 - ease.smoothstep(std.math.clamp(goes, 0, 1)));
}

pub fn light(player: *const Player, sun: [3]f32, sprite: layout.Sprite) ?layout.Light {
    if (!player_form_zombie_old_wound.changes(player)) return null;
    const frame = @as(f32, @floatFromInt(player.mode_ticks -| 1)) /
        player_form_zombie_old_wound.frame_ticks;
    const way = player_form_zombie_old_wound.way(player);
    const warms = share_of(warmth.get(way), frame);
    const chills = share_of(chill.get(way), frame);
    if (warms + chills <= 0) return null;
    const glow = if (warms > chills) warm else cold;
    const at = stored.stand(sprite);
    return .{
        .x = at[0],
        .y = at[1] - 1,
        .radius = glow.radius * @max(warms, chills),
        .color = daylight.by_night(glow.color, sun),
        .height = glow_up,
    };
}

test "his warmth is out before he kneels, a cold glow lifts his head, none as he walks off" {
    const t = std.testing;
    try t.expectEqual(1, share_of(warmth.get(.into), 10));
    const kneels = player_form_zombie_old_wound.fettered_at;
    try t.expectEqual(0, share_of(warmth.get(.into), kneels));
    try t.expectEqual(0, share_of(chill.get(.into), kneels));
    try t.expectEqual(1, share_of(chill.get(.into), 43));
    try t.expectEqual(1, share_of(warmth.get(.back), 18));
    for ([_]Burns{ warmth.get(.back), chill.get(.back) }) |burns| {
        try t.expectEqual(0, share_of(burns, 31));
    }
}

test "the change draws no more than it has room for, whatever level, coat and facing" {
    const t = std.testing;
    const Game = @import("../../../Game.zig");
    var player = Game.init_plain().player;
    player.mode = .morph;
    var most = [2]usize{ 0, 0 };
    for ([_]Way{ .into, .back }) |way| for (1..zombie_pack.levels + 1) |level| {
        player.form = if (way == .into) .human else .zombie;
        player.morph_to = if (way == .into) .zombie else .human;
        player.zombie.body = @intCast(level);
        player.zombie.held.levels.set(.sword, @intCast(level));
        for ([_]@TypeOf(player.dir){ .down, .up, .right, .left }) |dir| for (0..200) |age| {
            player.dir = dir;
            player.mode_ticks = @intCast(age);
            const run: OldWound.Run = .{
                .age = @intCast(age),
                .level = @intCast(level),
                .facing = player_form_zombie.facing(&player),
                .flip = dir == .left,
            };
            var room: Sorted.Buffers(max_sprites + 1, max_ground + 1) = .{};
            var sorted = room.sorted();
            add_field(&sorted, &.{ .into = run, .back = run });
            add_body(&sorted, &player, .{ 100, 100 }, 100);
            most = .{ @max(most[0], sorted.n), @max(most[1], sorted.n_ground) };
        };
    };
    try t.expect(most[0] > 0 and most[0] <= max_sprites);
    try t.expect(most[1] > 0 and most[1] <= max_ground);
}
