//! The Load as drawn: the shovel in his hands, what lies on it and flies, the hill, the cut turf

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const quick = @import("engine:quick.zig");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../../Player.zig");
const zombie_spade_places = @import("../../../art/form/zombie/spade_places.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const stored = @import("../../../art/base/stored.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_shovel = @import("../../../player/form/zombie/shovel.zig");
const fight_form_zombie_shovel = @import("../../../fight/form/zombie/shovel.zig");
const Shovel = @import("../../../system/weapon/Shovel.zig");
const dug = @import("dug.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = zombie_pack.Tables;
const Fx = Shovel.Load.Fx;
const Spade = player_form_zombie_shovel.Spade;

// shovel and air before him and behind, a heap; a hill and its boards before it and behind
const held_most = 5;
const hill_most = 4;
pub const max_sprites = held_most + hairs_most + Shovel.carried_most + Shovel.Load.most +
    Shovel.spouts_most + 2 * hill_most;
pub const max_ground = Shovel.cuts_most + 2 * 2;
const hairs_most = 4 * 7;

// between him (0), the thorn that grows out of him (.06) and his hands on it (.14)
const beside = 0.1;
const a_little = 0.01;

pub fn add(sorted: *Sorted, player: *const Player, feet: [2]f32, key: f32, tick: u32) void {
    const held = player_form_zombie_shovel.held(player);
    for (Tables.pieces(held.frame())) |piece| {
        const nudge: f32 = switch (@as(Spade.Layer, @fromBackingInt(@intCast(piece.layer)))) {
            .shovel => beside,
            .ushovel => -beside,
            .air, .airb => beside + 2 * a_little,
            .uair => -beside - 2 * a_little,
        };
        const drawn = player_form_zombie.placed_piece(piece, feet, held.flip);
        sorted.add_keyed(player_form_zombie.flashed(player, drawn), key + nudge);
    }
    const blade = held.blade();
    add_heap(sorted, player, held, feet, key);
    const over: f32 = if (blade.over_him) beside else -beside;
    for (zombie_spade_places.hairs(held.level, held.nth()), 0..) |*hair, nth| {
        add_hair(sorted, hair, .{ feet[0], feet[1] }, held.flip, key + over + a_little, nth, tick);
    }
    if (player_form_zombie_shovel.whirling(player)) add_carried(sorted, player, feet, tick);
}

fn add_heap(
    sorted: *Sorted,
    player: *const Player,
    held: player_form_zombie_shovel.Held,
    feet: [2]f32,
    key: f32,
) void {
    const heap = &held.blade().heap;
    if (player.zombie.heap == 0 or heap.nth == zombie_spade_places.Heap.none) return;
    const moves = [fight_form_zombie_shovel.heap_most]Fx.Move{ .heap1, .heap2, .heap3 };
    const strip = Fx.strip(moves[player.zombie.heap - 1], held.level, .right);
    const x: f32 = @floatFromInt(if (held.flip) -@as(i32, heap.at[0]) else heap.at[0]);
    const at = [2]f32{ feet[0] + x, feet[1] + @as(f32, @floatFromInt(heap.at[1])) };
    const over: f32 = if (heap.over_him) beside else -beside;
    for (Tables.pieces(&Tables.frames[strip.first + heap.nth])) |piece| {
        const shown = if (player.zombie.heap_bare) piece.on_bare_ground() else piece;
        const drawn = player_form_zombie.placed_piece(shown, at, held.flip);
        sorted.add_keyed(player_form_zombie.flashed(player, drawn), key + over + a_little);
    }
}

// what still hangs on the first one's blade, it sways
fn add_hair(
    sorted: *Sorted,
    hair: *const zombie_spade_places.Hair,
    feet: [2]f32,
    flip: bool,
    key: f32,
    nth: usize,
    tick: u32,
) void {
    const at = zombie_spade_places.of_tenths(hair.at);
    const frame: f32 = @floatFromInt(tick / 2 % 65536);
    const turn = frame * 0.11 + @as(f32, @floatFromInt(nth));
    for (0..hair.long) |down| {
        const j: f32 = @floatFromInt(down);
        const x = @as(f32, @floatCast(at[0])) + quick.sin(turn + j * 0.4) * j * 0.2;
        const y = @as(f32, @floatCast(at[1])) + j;
        const spot = [2]f32{ feet[0] + @round(if (flip) -x else x), feet[1] + @round(y) };
        sorted.add_keyed(cell.stiff(cell.block(spot[0], spot[1], 1, 1, hair_color)), key);
    }
}
const hair_color = @backingInt(palette.Color.ink);

fn add_carried(sorted: *Sorted, player: *const Player, feet: [2]f32, tick: u32) void {
    const level = player_form_zombie_shovel.level_of(player);
    for (0..Shovel.carried_count(player.mode_ticks, level - 1)) |nth| {
        const one = Shovel.carried(player, nth, tick);
        const at = [2]f32{ feet[0] + @round(one.at[0]), feet[1] + @round(one.at[1]) };
        const kept: Kept = .{ .kind = one.kind, .level = level, .bare = player.zombie.heap_bare };
        add_thing(sorted, kept, one.quarter, at, one.up);
    }
}

const Kept = struct { kind: Fx.Move, level: u2, bare: bool };

// a thing in the air over `at` on the ground: its shadow stays there
fn add_thing(
    sorted: *Sorted,
    thing: Kept,
    quarter: u8,
    at: [2]f32,
    height: f32,
) void {
    const strip = Fx.strip(thing.kind, thing.level, .right);
    const up = @round(height);
    for (Tables.pieces(&Tables.frames[strip.first + quarter])) |piece| {
        const shown = if (thing.bare) piece.on_bare_ground() else piece;
        const drawn = player_form_zombie.placed_piece(shown, .{ at[0], at[1] - up }, false);
        sorted.add_keyed(stored.aloft(drawn, @intFromFloat(up)), at[1]);
    }
}

/// what lies, flies and stands about: it stays when he holds something else
pub fn add_run(sorted: *Sorted, run: *const Shovel, _: u64) void {
    for (&run.cuts) |*cut| {
        const frame = cut.at_frame() orelse continue;
        const at = [2]f32{ @floatFromInt(cut.at[0]), @floatFromInt(cut.at[1]) };
        for (Tables.pieces(frame)) |piece| {
            const drawn = player_form_zombie.placed_piece(dug.piece(piece, at), at, cut.flip);
            sorted.add_ground(cell.flat(drawn));
        }
    }
    for (&run.spouts) |*spout| {
        const frame = spout.at_frame() orelse continue;
        const at = [2]f32{ @floatFromInt(spout.at[0]), @floatFromInt(spout.at[1]) };
        for (Tables.pieces(frame)) |piece| {
            const drawn = player_form_zombie.placed_piece(piece, at, false);
            sorted.add_keyed(drawn, at[1] + key_bias.shot);
        }
    }
    for (&run.load.lumps) |*lump| {
        if (!lump.shown()) continue;
        const at = [2]f32{ @round(lump.at[0]), @round(lump.at[1]) };
        // lying it stands on its lowest px
        const lies = 2;
        const kept: Kept = .{ .kind = lump.kind, .level = lump.level, .bare = lump.bare };
        add_thing(sorted, kept, lump.quarter(), at, @max(lies, lump.at[2]));
    }
    for (&run.hills) |*hill| add_hill(sorted, hill);
}

fn add_hill(sorted: *Sorted, hill: *const Shovel.Hill) void {
    const shiver: f32 = if (hill.shivers % 4 >= 2) 1 else 0;
    const at = [2]f32{ @floatFromInt(hill.at[0]), @floatFromInt(hill.at[1]) };
    for ([_]?Shovel.Hill.Part{ hill.torn(), hill.rifts() }) |under| {
        const part = under orelse continue;
        for (Tables.pieces(part.frame(hill.level))) |piece| {
            const drawn = player_form_zombie.placed_piece(dug.piece(piece, at), at, false);
            sorted.add_ground(cell.flat(drawn));
        }
    }
    for ([_]?Shovel.Hill.Part{ hill.body(), hill.boards() }, 0..) |shown, over| {
        const part = shown orelse continue;
        const key = at[1] + a_little * @as(f32, @floatFromInt(over));
        for (Tables.pieces(part.frame(hill.level))) |piece| {
            const spot = [2]f32{ at[0] + shiver, at[1] };
            const drawn = player_form_zombie.placed_piece(dug.piece(piece, at), spot, false);
            sorted.add_keyed(drawn, key);
        }
    }
}

test "shovel drawn: every frame of every sheet keeps to its pieces" {
    const t = std.testing;
    for (std.enums.values(Fx.Move)) |move| for (1..zombie_pack.levels + 1) |level| {
        const strip = Fx.strip(move, @intCast(level), .right);
        for (0..strip.count) |nth| {
            try t.expect(Tables.pieces(&Tables.frames[strip.first + nth]).len <= 2);
        }
    };
}
