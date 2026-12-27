//! the drain's level 3 grip as its mockup drew it: taut threads, burst wounds, the blood home

const std = @import("std");
const Game = @import("../../../Game.zig");
const Talons = @import("../../../system/weapon/Talons.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const DotPen = @import("../../fight/DotPen.zig");
const view_mob = @import("../../mob.zig");

const float = vampire_ink.float;
const tick_frames = 2;
const over: f32 = 0.5;
// the wounds the drain's drops leave and the grip bursts: the mockup's px off a size 32 crab's
// middle and ground (as view/fight/status.zig draws them)
const crab_size = 32.0;
const wound_spots = [3][2]f64{ .{ -7, -8 }, .{ -2, -10 }, .{ 3, -8 } };
// frames the threads take to come tight
const tighten_frames = 7;
// drops of blood that fly home off each burst, the frames one flies
const drops_a_wound = 3;
const flight = 9;

// the most dots a frame: three threads and their beads, or three wounds' spears, sprays and gouts
pub const max_sprites = 2400;

/// a wound the drops leave, as the status view draws it on the mob
pub fn wound_at(game: *const Game, i: u8, source: u8) [2]f64 {
    const scale = game.mobs.size_px(i) / crab_size;
    const ground = cull.feet(view_mob.sprite(game, i));
    const spot = wound_spots[source % wound_spots.len];
    return .{
        fixed.float_of(game.mobs.middle(i)[0]) + spot[0] * scale,
        ground + spot[1] * scale,
    };
}

/// the threads from both palms to the mob's wounds, drawn tight and lit the nearer the full pull
pub fn threads(blood: DotPen, game: *const Game, palms: [2][2]f64) void {
    const talons = &game.runs.talons;
    const i = talons.drained;
    const frame = game.tick / tick_frames;
    const since = (talons.pulled -| Talons.taut_from) / tick_frames;
    const pull = @min(1, float(since) / tighten_frames);
    // held tight they hum a px up and down
    const hum: f64 = if (pull == 1 and frame % 2 == 0) 1 else 0;
    for (0..3) |k| {
        const at = wound_at(game, i, @intCast(k));
        const sag = 7 * (1 - pull) - 2 + hum;
        vampire_ink.thread(blood, palms[k % 2], at, sag, frame * 3, pull > 0.6);
        vampire_ink.disc(blood, at[0], at[1], 1 + pull * 2.2, .red, 1);
        blood.put(at[0] - 1, at[1] - 1, .pink);
    }
}

/// the burst: spears out of each wound in turn, a spray and a gout, a ring over the mob, then
/// the blood home to his chest
pub fn add(sorted: *Sorted, game: *const Game, feet_key: f32) void {
    const burst = game.runs.talons.burst;
    // out of the form mid burst nothing ends it: past its ticks it is over all the same
    if (!burst.live or game.tick -% burst.tick >= Talons.burst_ticks) return;
    const age = (game.tick -% burst.tick) / tick_frames;
    const i = burst.mob;
    const mobs = &game.mobs;
    const alive = i < mobs.n and mobs.alive(i);
    const x: f64 = burst.x;
    const ground: f32 = if (alive) cull.feet(view_mob.sprite(game, i)) else burst.ground;
    const key = @max(ground, feet_key) + over;
    const blood = DotPen.bleeding(sorted, key, burst.bleeds);
    const pen: DotPen = .{ .sorted = sorted, .key = key };
    for (0..burst.wounds) |k| {
        const late = vampire_ink.since(age, k * Talons.burst_every / tick_frames) orelse continue;
        const spot = wound_spots[k];
        const at = [2]f64{ x + spot[0], ground + spot[1] - 3 };
        if (late < 4) vampire_ink.hit(pen, at[0], at[1], late, true);
        if (late < 7) vampire_ink.spikes(blood, at, late, k);
        const way = -std.math.pi / 2.0 + (float(k) - 1) * 0.75;
        vampire_ink.spray(blood, at[0], at[1], ground, late, 61 + k, 13, way, 2.0);
        if (late < 14) vampire_ink.gout(blood, at[0], at[1], ground, late, 23 + k, 1.5);
    }
    if (age < 6) {
        const wide = 6 + float(age) * 5;
        const turn = float(age);
        if (age < 3) {
            vampire_ink.loop(blood, x, ground - 9, wide, wide * 0.7, .pink, 6, turn);
        } else vampire_ink.loop(blood, x, ground - 9, wide, wide * 0.7, .red, 6, turn);
    }
    if (!burst.feeds) return;
    const feet = fixed.to_float(game.player.feet_middle());
    const chest = [2]f64{ feet[0], feet[1] - 14 };
    const first = Talons.home_after / tick_frames - flight;
    for (0..burst.wounds * drops_a_wound) |k| {
        const home = vampire_ink.since(age, first + k * 2 / drops_a_wound) orelse continue;
        if (home > flight) continue;
        const spot = wound_spots[k % wound_spots.len];
        const from = [2]f64{ x + spot[0], ground + spot[1] - 6 };
        const u = vampire_ink.ease_in(float(home) / flight);
        vampire_ink.drop_home(blood, from, chest, u, 12 + float(k) * 2);
    }
}

test "grip: the taut threads and every tick of the burst fit their dots, all gone after" {
    const test_util = @import("../../../system/test_util.zig");
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.skilltree.set_blade_level(.talons, 3);
    game.mobs.hp[0] = 1000;
    _ = test_util.mob_target(&game, 80);
    _ = game.statuses.inflict(0, .wound, 3, 3);
    while (!game.player.niche.taut) game.step(test_util.press(.heavy));
    for (0..20) |_| {
        game.step(test_util.press(.heavy));
        var sorted = buffers.sorted();
        const feet = fixed.to_float(game.player.feet_middle());
        const palms: [2][2]f64 = @splat(.{ feet[0], feet[1] - 16 });
        threads(.{ .sorted = &sorted, .key = 0 }, &game, palms);
        try std.testing.expect(sorted.n > 0 and sorted.n < max_sprites);
    }
    var drew = false;
    for (0..2 * Talons.burst_ticks) |_| {
        game.step(.empty);
        var sorted = buffers.sorted();
        add(&sorted, &game, 0);
        try std.testing.expect(sorted.n < max_sprites);
        drew = drew or sorted.n > 0;
        if (!game.runs.talons.burst.live) try std.testing.expectEqual(@as(usize, 0), sorted.n);
    }
    try std.testing.expect(drew and !game.runs.talons.burst.live);
}

test "grip: changed back mid burst its blood is gone from the ground after its ticks" {
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var game = Game.init_plain();
    game.runs.talons.burst = .{ .tick = game.tick, .live = true, .wounds = 3 };
    for (0..Talons.burst_ticks) |_| game.step(.empty);
    var sorted = buffers.sorted();
    add(&sorted, &game, 0);
    try std.testing.expectEqual(@as(usize, 0), sorted.n);
}
