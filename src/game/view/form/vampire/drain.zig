//! the vampire's drain as the mockups drew it: drops from the wounds into the palm or claws

const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Talons = @import("../../../system/weapon/Talons.zig");
const art_form_vampire = @import("../../../art/form/vampire.zig");
const player_look = @import("../../../player/look.zig");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const DotPen = @import("../../fight/DotPen.zig");
const view_mob = @import("../../mob.zig");

const tick_frames = 2;
const over: f32 = 0.5;
// the wounds the drops leave: the mockup's px off a size 32 crab's middle and ground (as
// view/fight/status.zig draws them)
const crab_size = 32.0;
const wound_spots = [3][2]f64{ .{ -7, -8 }, .{ -2, -10 }, .{ 3, -8 } };
// frames a cup shows its catch
const catch_frames = 4;

// the most dots a frame: sixteen drops home, two claws or a ring, the catches
pub const max_sprites = 520;

pub fn add(sorted: *Sorted, game: *const Game, body: layout.Sprite, feet_key: f32) void {
    const player = &game.player;
    // the palms are the drain strip's: its drops show only while it does
    if (player.mode != .attack or player.spec().motion != .drain) return;
    const talons = &game.runs.talons;
    const level = Talons.drain_level(player);
    const level_index = @min(player.gain, Talons.drain_levels.len - 1);
    const frame = game.tick / tick_frames;
    const pen: DotPen = .{ .sorted = sorted, .key = feet_key + over };
    const draining = player.move == .charge;
    const mobs = &game.mobs;
    const target = talons.drained;
    const flowing = draining and target != Talons.none_drained and mobs.alive(target);
    const toward: [2]f64 = if (flowing) mob_point(game, target) else .{ 0, 0 };

    var palms: [2][2]f64 = undefined;
    for (0..level.hands) |hand| palms[hand] = palm(player, body, level_index, hand);

    for (talons.drops) |drop| {
        if (!drop.live or !mobs.alive(drop.mob)) continue;
        const age = game.tick -% drop.born;
        if (age > level.flight) continue;
        const blood = DotPen.bleeding(sorted, feet_key + over, mobs.row(drop.mob).bleeds);
        const from = wound_at(game, drop.mob, drop.source);
        const to = cup(palms[drop.hand], drop.hand, toward, level_index, flowing);
        const u = vampire_ink.float(age) / vampire_ink.float(level.flight);
        const seed: usize = drop.born;
        const lift = if (level_index == 0)
            3 + vampire_ink.noise(seed, drop.hand) * 7
        else
            6 - vampire_ink.float(drop.hand) * 9 + vampire_ink.noise(seed, drop.hand) * 2;
        const eased = if (level_index == 0) vampire_ink.ease_in(u) else u;
        vampire_ink.drop_home(blood, from, to, eased, lift);
    }
    if (!flowing) return;
    for (0..level.hands) |hand| {
        const at = palms[hand];
        if (level_index == 0) {
            const beat = vampire_ink.float(frame % 4);
            const turn = vampire_ink.float(frame) * 0.4;
            vampire_ink.loop(pen, at[0], at[1], 2.5 + beat * 0.6, 2.0 + beat * 0.5, .red, 3, turn);
            pen.put(at[0], at[1], .snow);
            pen.put(at[0] + 1, at[1], .pink);
            continue;
        }
        const root = claw_root(at, hand);
        const caught = caught_ago(game, talons, level, hand);
        vampire_ink.blood_claw(pen, root, toward, frame + hand * 3, caught);
        if (caught) |ago| vampire_ink.catch_splash(pen, vampire_ink.claw_cup(root, toward), ago);
    }
}

// the hand's palm this frame in world px (the export's marks), mirrored facing left
fn palm(player: *const Player, body: layout.Sprite, level: usize, hand: usize) [2]f64 {
    const facing: usize = switch (player.dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const frame = player_look.frame(player);
    const px = art_form_vampire.drain_hands[level][facing][frame][hand];
    const cell_w = art_form_vampire.drain_cell_px;
    const x: f64 = @floatFromInt(if (player.dir == .left) cell_w - 1 - px[0] else px[0]);
    const lead: f64 = if (player.dir == .left) -2 else 2;
    return .{ body.x + x + lead, body.y + @as(f64, @floatFromInt(px[1])) };
}

// level 2's talons grow out of the palm, the left hand's a little lower
fn claw_root(at: [2]f64, hand: usize) [2]f64 {
    return .{ at[0] + 2, at[1] + vampire_ink.float(hand) * 5 - 2 };
}

// where a drop lands: the palm (level 1) or the cup between level 2's talons
fn cup(at: [2]f64, hand: usize, toward: [2]f64, level: usize, flowing: bool) [2]f64 {
    if (level == 0 or !flowing) return at;
    return vampire_ink.claw_cup(claw_root(at, hand), toward);
}

// the mob's point the claws reach for: its near middle, a little up
fn mob_point(game: *const Game, i: u8) [2]f64 {
    const ground = cull.feet(view_mob.sprite(game, i));
    return .{ fixed.float_of(game.mobs.middle(i)[0]) - 2, ground - 9 };
}

// a wound the drops leave, as the status view draws it on the mob
fn wound_at(game: *const Game, i: u8, source: u8) [2]f64 {
    const scale = game.mobs.size_px(i) / crab_size;
    const ground = cull.feet(view_mob.sprite(game, i));
    const spot = wound_spots[source % wound_spots.len];
    return .{
        fixed.float_of(game.mobs.middle(i)[0]) + spot[0] * scale,
        ground + spot[1] * scale,
    };
}

// frames since this hand's last drop landed, null past a catch's frames
fn caught_ago(
    game: *const Game,
    talons: *const Talons,
    level: Talons.DrainLevel,
    hand: usize,
) ?usize {
    var best: ?usize = null;
    for (talons.drops) |drop| {
        if (drop.hand != hand or drop.born == 0) continue;
        const age = game.tick -% drop.born;
        if (age < level.flight or age >= level.flight + catch_frames * tick_frames) continue;
        const ago = (age - level.flight) / tick_frames;
        best = if (best) |b| @min(b, ago) else ago;
    }
    return best;
}

test "drain: its look draws through every frame of the bite and the drain without a stray palm" {
    const std = @import("std");
    const test_util = @import("../../../system/test_util.zig");
    const Status = @import("../../../entity/Status.zig");
    var buffers: Sorted.Buffers(max_sprites + 64, 0) = .{};
    for ([_]bool{ false, true }) |second| {
        var game = Game.init_plain();
        game.player.form = .vampire;
        game.mobs.hp[0] = 1000;
        if (second) game.skilltree.owned.insert(.vampire_drain);
        _ = test_util.mob_target(&game, 40);
        _ = game.statuses.inflict(0, .wound, Status.max_for(game.mobs.kind[0], .wound), 3);
        var drew = false;
        for (0..200) |tick| {
            game.step(if (tick < 120) test_util.press(.heavy) else .empty);
            var sorted = buffers.sorted();
            const body = player_look.sprite(&game.player);
            add(&sorted, &game, body, 0);
            try std.testing.expect(sorted.n <= max_sprites);
            drew = drew or sorted.n > 0;
        }
        try std.testing.expect(drew);
        game = Game.init_plain();
        game.player.form = .vampire;
        game.mobs.hp[0] = 1000;
        _ = test_util.mob_target(&game, 30);
        game.step(test_util.press(.heavy));
        for (0..80) |_| {
            game.step(.empty);
            var sorted = buffers.sorted();
            add(&sorted, &game, player_look.sprite(&game.player), 0);
        }
    }
}
