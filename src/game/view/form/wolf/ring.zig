//! the pack as drawn: sunk in the grass that grows before it, its eyes, its ways, what it sheds

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const stored = @import("../../../art/base/stored.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const WeaponRing = @import("../../../system/weapon/Ring.zig");
const key_bias = @import("../../key_bias.zig");

const Hound = WeaponRing.Hound;
const Fx = wolf_pack.Of(.ringfx);

/// a wolf's own layers, the blades before it, the ways' two layers, what flies
pub const max_sprites = Hound.most * (3 + blades_most) + 48 + 24;
pub const max_ground = 2 * 192;
const blades_most = 8;

const own = wolf_pack.layer_named(.hound, wolf_pack.own_layer).?;
const blink = wolf_pack.layer_named(.hound, "blink").?;
const fray = wolf_pack.layer_named(.hound, "fray").?;
const torn = wolf_pack.layer_named(.hound, "torn").?;

/// px of the ground a picture of the blades covers, the places there are pictures for: under its
/// middle, at its ends
const span = 8;
const places = 5;
const end_places = 3;
/// ticks its eyes are shut, and how often about
const blinks = 6;
const blinks_every = 194;

pub fn add(sorted: *Sorted, game: *const Game) void {
    const ring = &game.runs.ring;
    if (!ring.awake) return;
    for (ring.hounds(), 0..) |*hound, nth| {
        if (hound.seen()) add_hound(sorted, game, hound, nth, ring.level);
    }
    for (&ring.tufts) |*tuft| {
        const frame = tuft.frame() orelse continue;
        const at = [2]f32{ @round(tuft.at[0]), @round(tuft.at[1] - tuft.at[2]) };
        for (wolf_pack.pieces(frame)) |piece| {
            const drawn = player_form_wolf.placed_piece(piece, at, tuft.flip);
            sorted.add_keyed(drawn, tuft.at[1] + key_bias.shot);
        }
    }
}

fn add_hound(sorted: *Sorted, game: *const Game, hound: *const Hound, nth: usize, level: u2) void {
    const idle = game.tick +% @as(u32, @intCast(nth)) * 82;
    const frame = hound.frame(nth, level, idle);
    const flip = hound.mirrored();
    const at: [2]f32 = .{ @round(hound.at[0]), @round(hound.at[1]) };
    const up = @round(hound.lift);
    const down = @round(hound.hidden(nth, level));
    const biting: f32 = if (hound.act == .hangs or hound.jaw == .bites) 9 else 0;
    const key = at[1] + biting;
    const flies = hound.in_air() and up >= down;
    const ground = Hound.ground_at(&game.solid, .of(&game.counters), at);

    for (wolf_pack.pieces(frame)) |piece| {
        // its dark licks up out of the turf, it never sinks with the wolf
        if (piece.layer == fray) {
            if (ground == .water) continue;
            sorted.add_keyed(player_form_wolf.placed_piece(piece, at, flip), key - lies_behind);
            continue;
        }
        const feet = [2]f32{ at[0], at[1] + down - up };
        const placed = player_form_wolf.placed_piece(piece, feet, flip);
        const drawn = if (flies)
            stored.aloft(placed, @intFromFloat(up - down))
        else
            sunk(placed, down - up);
        if (piece.layer == torn) {
            sorted.add_keyed(drawn, key - lies_behind);
        } else if (piece.layer == blink) {
            // yellow in the dark, shut now and then
            const shut = (game.tick +% @as(u32, @intCast(nth)) * 58) % blinks_every < blinks;
            const color: palette.Color = if (shut) .ink else .sand;
            const eyes = cell.tinted(drawn, @backingInt(color));
            sorted.add_keyed(if (shut) eyes else cell.unlit(eyes), key + lies_before);
        } else if (piece.layer == own) sorted.add_keyed(drawn, key);
    }
    if (up > 2) return;
    if (ground == .water) return add_wade(sorted, game, at, nth, key);
    add_blades(sorted, game, hound, at, key);
}
const lies_behind = 0.05;
const lies_before = 0.02;

// a body whose feet stand `px` under the ground: nothing of it is drawn below that
fn sunk(placed: layout.Sprite, px: f32) layout.Sprite {
    const size: layout.Size = @bitCast(placed.size);
    const feet_up = @as(i16, size.feet_up) + @as(i16, @intFromFloat(px));
    return cell.buried(cell.feet_up(placed, std.math.lossyCast(i6, feet_up)));
}

// px its body reaches to each side of its feet, by the way it goes
fn half_wide(hound: *const Hound, level: u2) f32 {
    const more: f32 = @floatFromInt(@as(u8, level) - 1);
    return switch (hound.way) {
        .right, .left => 19 + 2 * more,
        .down, .up => 6 + 0.5 * more,
        .down_left, .down_right, .up_left, .up_right => 13 + 1.5 * more,
    };
}

// the grass that grows where it is, bent the way it goes; where none grows its own dark
fn add_blades(
    sorted: *Sorted,
    game: *const Game,
    hound: *const Hound,
    at: [2]f32,
    key: f32,
) void {
    const level = game.runs.ring.level;
    const half = half_wide(hound, level) + 3;
    const from: i32 = @intFromFloat(@floor((at[0] - half) / span));
    const until: i32 = @intFromFloat(@floor((at[0] + half) / span));
    const bent: usize = @intFromFloat(std.math.clamp(@round(hound.speed[0] * 0.95), -2, 2) + 2);
    var x = from;
    while (x <= until) : (x += 1) {
        const left: f32 = @floatFromInt(x * span);
        const here = Hound.ground_at(
            &game.solid,
            .of(&game.counters),
            .{ left + span / 2, at[1] },
        );
        const kind: usize = switch (here) {
            .grass => 0,
            .bare => 1,
            .water, .none => continue,
        };
        const inner: usize = if (x == until) 2 else 1;
        const side = if (x == from) 0 else inner;
        const strip = Fx.strip(rows[kind][side][bent], level, .right);
        const place: usize = @intCast(if (side == 1) @mod(x, places) else @mod(x, end_places));
        const picture = &wolf_pack.frames[strip.first + place];
        for (wolf_pack.pieces(picture)) |piece| {
            const drawn = player_form_wolf.placed_piece(piece, .{ left, at[1] }, false);
            sorted.add_keyed(drawn, key + 2 * lies_before);
        }
    }
}
const rows = blk: {
    @setEvalBranchQuota(20_000);
    var out: [2][3][5]Fx.Move = undefined;
    for (&out, [_][]const u8{ "blades", "rags" }) |*kind, name| {
        for (kind, [_][]const u8{ "left", "mid", "right" }) |*side, which| {
            for (side, 0..) |*move, lean| {
                const strip = name ++ "_" ++ which ++ "_" ++ [1]u8{'0' + lean};
                move.* = @field(Fx.Move, strip);
            }
        }
    }
    break :blk out;
};

// torn rings on the water round where it stands
fn add_wade(sorted: *Sorted, game: *const Game, at: [2]f32, nth: usize, key: f32) void {
    // half on the bank it stirs none
    for ([_]f32{ -14, 14 }) |off| {
        const beside = [2]f32{ at[0] + off, at[1] };
        if (Hound.ground_at(&game.solid, .of(&game.counters), beside) != .water) return;
    }
    const strip = Fx.strip(.wade, game.runs.ring.level, .right);
    const tick = (game.tick +% @as(u32, @intCast(nth)) * 7) % 32;
    const frame = &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, tick)];
    for (wolf_pack.pieces(frame)) |piece| {
        sorted.add_keyed(player_form_wolf.placed_piece(piece, at, false), key + lies_before);
    }
}

// what finds no spot is not drawn: with too many pictures the last ones, him first, were gone
test "seven round him in a fight leave a quarter of the sheet's live spots to all others" {
    const test_util = @import("../../../system/test_util.zig");
    const view_scene = @import("../../scene.zig");
    const Live = @import("engine:sheet/Live.zig");
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 26);
    game.mobs.hp[0] = 10_000;
    game.player.form = .wolf;
    game.player.beast.held.set = .ring;
    game.player.beast.held.levels.set(.ring, 1);
    game.skilltree.set_blade_level(.ring, 3);
    const view = [2]f32{ 427, 180 };
    var buf: [layout.max_sprites]layout.Sprite = undefined;
    var most: usize = 0;
    for (0..400) |tick| {
        game.step(if (tick % 50 == 40) test_util.press(.attack) else .empty);
        if (tick % 9 != 0) continue;
        const cam = view_scene.frame_cam(&game.player, &game.juice, .{}, view);
        var bodies: std.StaticBitSet(layout.max_bodies) = .empty;
        for (view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{})) |sprite| {
            if (layout.body_of(sprite)) |id| bodies.set(id);
        }
        most = @max(most, bodies.count());
    }
    try std.testing.expect(most > 40 and most < Live.spots * 3 / 4);
}
