//! the vampire's Bloodslash as drawn: the duelling swords, the storm, the forge, the whirl

const std = @import("std");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Bloodslash = @import("../../../system/weapon/Bloodslash.zig");
const Duel = @import("../../../system/weapon/Bloodslash/Duel.zig");
const Forge = @import("../../../system/weapon/Bloodslash/Forge.zig");
const Whirl = @import("../../../system/weapon/Bloodslash/Whirl.zig");
const Flung = @import("../../../system/weapon/Bloodslash/Flung.zig");
const combat = @import("../../../fight/combat.zig");
const Layer = @import("../../fight/Layer.zig");
const DotPen = @import("../../fight/DotPen.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const blades = @import("../../../art/form/vampire/blades.zig");
const duel = @import("../../../art/form/vampire/duel.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const trig = @import("../../../art/form/vampire/trig.zig");
const strips = @import("../../../art/form/vampire/strips.zig");
const player_look = @import("../../../player/look.zig");
const view_mob = @import("../../mob.zig");
const eyes = @import("eyes.zig");

const float = vampire_ink.float;
const tick_frames = Bloodslash.tick_frames;
// px the drawn feet stand under the feet box's middle, the mockups' ground line
const feet_down = 2;
const over: f32 = 0.5;
// a move in front of him sorts over what it passes that far down the screen
const reach_key: f32 = 60;
// the whirl's near half stands this far before him, its far half behind
const orbit_key: f32 = 14;
// the mockups' crab is a size 32 mob
const crab_size = 32.0;

// the most sprites a frame: the full held whirl among six mobs measured 1152
pub const max_sprites = 1250;

/// where he stands and what the moves are drawn from; facing left everything is drawn as if he
/// faced right, turned over
const Stance = struct {
    feet: [2]f64,
    facing: usize,
    body: layout.Sprite,
    feet_key: f32,
    frame: usize,
    mirror: ?f64,

    fn of(game: *const Game, body: layout.Sprite, feet_key: f32) Stance {
        const player = &game.player;
        const feet = fixed.to_float(player.feet_middle());
        return .{
            .feet = .{ @floor(feet[0]), @floor(feet[1]) + feet_down },
            .facing = switch (player.dir) {
                .down => 0,
                .up => 1,
                .right, .left => 2,
            },
            .body = body,
            .feet_key = feet_key,
            .frame = game.tick / tick_frames,
            .mirror = mirror_of(player.dir, feet[0]),
        };
    }

    // a mark of the drawn frame (px in its cell), as if he faced right
    fn mark(self: Stance, px: [2]u8) [2]f64 {
        const middle = strips.cell_px / 2;
        return .{
            self.feet[0] + float(px[0]) - middle,
            @floor(self.body.y) + float(px[1]),
        };
    }
};

// cells turn over about the px edge at their middle
fn mirror_of(dir: SheetStrip.Dir, feet_x: f32) ?f64 {
    return if (dir == .left) @floor(feet_x) - 0.5 else null;
}

fn pen_of(layer: *Layer, mirror: ?f64) Layer.Pen {
    var pen = layer.pen();
    pen.mirror = mirror;
    return pen;
}

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const state = &game.runs.bloodslash;
    if (!state.awake) return;
    const here: Stance = .of(game, body, feet_key);
    const cam = [2]f32{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) };

    whirl_half(layer, state, here, false);
    layer.put(sorted, feet_key - orbit_key);
    layer.begin(cam);
    whirl_half(layer, state, here, true);
    layer.put(sorted, feet_key + orbit_key);

    layer.begin(cam);
    forge(layer, game, state, here);
    swords(layer, game, state, here);
    const ahead = if (game.player.dir == .up) -over else reach_key;
    layer.put(sorted, feet_key + ahead);

    layer.begin(cam);
    great(layer, state, here.frame);
    shot_blades(layer, state, here.frame);
    layer.put(sorted, feet_key + reach_key);

    layer.begin(cam);
    spends(layer, game, state, here);
    if (charging(&game.player)) eyes.flare(layer.pen(), body);
    layer.put(sorted, feet_key + over);
    for (&state.marks) |*mark| {
        if (!mark.live or game.tick -% mark.tick >= Bloodslash.mark_ticks) continue;
        layer.begin(cam);
        const key = landed(layer, game, mark);
        layer.put(sorted, key);
    }
}

fn charging(player: *const Player) bool {
    if (player.mode != .attack or player.fighter() != .bloodslash) return false;
    return player.move == .channel or player.move == .charge;
}

// the motions drawn from each of the set's two strips
const sword_motions = [_]combat.Motion{
    .blood_sword, .blood_sword_back, .blood_thrust, .blood_storm, .blood_last, .forge, .forge_throw,
};
const whirl_motions = [_]combat.Motion{ .whirl_blades, .whirl_hold, .whirl_shot };

// the casting hand of the drawn frame
fn hand_of(game: *const Game, here: Stance) ?[2]f64 {
    const player = &game.player;
    if (player.mode != .attack) return null;
    const frame = player_look.frame(player);
    const set = strips.bloodslash;
    const motion = player.spec().motion;
    if (std.mem.indexOfScalar(combat.Motion, &sword_motions, motion) != null) {
        return here.mark(set.sword_hands[here.facing][frame][0]);
    }
    if (std.mem.indexOfScalar(combat.Motion, &whirl_motions, motion) == null) return null;
    return here.mark(set.whirl_hands[here.facing][frame][0]);
}

// a stack paid flies into his hand out of the shield's rim; asked in vain the empty shield's rim
// blinks cold round him
fn spends(layer: *Layer, game: *const Game, state: *const Bloodslash, here: Stance) void {
    const pen = pen_of(layer, here.mirror);
    const chest = [2]f64{ here.feet[0], here.feet[1] - 9 };
    const hand = hand_of(game, here) orelse chest;
    for (state.spends) |spent| {
        const ticks = game.tick -% spent.tick;
        if (!spent.live or ticks >= Bloodslash.spend_ticks) continue;
        const age = ticks / tick_frames;
        if (!spent.short) {
            blades.spend(pen, .{ here.feet[0] - 9, here.feet[1] - 14 }, hand, age);
            continue;
        }
        if (age % 4 >= 2) continue;
        const color: palette.Color = if (age < 4) .sky else .navy;
        vampire_ink.loop(pen, here.feet[0], here.feet[1] - 11, 10, 12, color, 7, 0);
    }
}

// the two swords before him: the crescents they cut, the storm's strokes still in the air, a star
// where they cross; let go they come apart
fn swords(layer: *Layer, game: *const Game, state: *const Bloodslash, here: Stance) void {
    const state_duel = &state.duel;
    if (!state_duel.live) return;
    var pen = pen_of(layer, mirror_of(state_duel.dir, @floatCast(here.feet[0])));
    if (state_duel.dry) pen.remap = &DotPen.cold;
    const stage: duel.Stage = .{
        .side = state_duel.side(),
        .level = state_duel.level,
        .feet = here.feet,
    };
    const now = [2]duel.Pose{ state_duel.pose(0, 0), state_duel.pose(1, 0) };
    if (state_duel.fading > 0) {
        for (now, 0..) |pose, i| {
            const at = stage.point(pose, pose.r + duel.blade(stage.level).length / 2);
            const age = state_duel.fading / tick_frames;
            blades.blade_burst(pen, at, stage.angle(pose), here.feet[1], age, 5 + i * 8);
            const kept = 1 - float(state_duel.fading) * 2 / Duel.fade_ticks;
            if (kept > 0) stage.sword(pen, pose, here.frame, kept);
        }
        return;
    }
    if (stage.side == .side) for (now) |pose| {
        blades.flight_shadow(pen, stage.point(pose, pose.r + 8)[0], here.feet[1] + 1);
    };
    if (hand_of(game, here)) |hand| for (now) |pose| {
        blades.flight_thread(pen, .{ hand[0] + 2, hand[1] }, stage.hilt(pose), here.frame);
    };
    const k = float(state_duel.k);
    switch (state_duel.act) {
        .storm => {
            const storm = state_duel.storm();
            stage.hanging(pen, storm);
            for (0..2) |i| if (storm.wake(i)) |wake| stage.crescent(pen, wake[0], wake[1]);
        },
        .swing => |swing| {
            const time = state_duel.time();
            const back: u16 = @intFromFloat(std.math.clamp(k - time.windup, 0, duel.trail));
            for (now, 0..) |pose, i| {
                const tail = state_duel.pose(i, back);
                if (swing == .third) stage.streak(pen, tail, pose) else {
                    stage.crescent(pen, tail, pose);
                }
            }
            crossed(pen, stage, swing, k - time.windup - time.active / 2);
        },
    }
    const born = if (state_duel.born) @min(1, k / 5) else 1;
    for (now) |pose| {
        stage.sword(pen, pose, here.frame, born);
        if (born < 0.6) {
            const hilt = stage.hilt(pose);
            blades.twinkle(pen, hilt[0], hilt[1], .pink);
        }
        if (state_duel.level >= 2 and born == 1) {
            const fall = (state_duel.k + @as(usize, @intFromFloat(@abs(pose.a) * 8))) % 14;
            const tip = stage.tip(pose);
            pen.put(tip[0], tip[1] + float(fall * fall) * 0.12, if (fall < 7) .red else .wine);
        }
    }
}

// steel on steel where the two cross, or where both thrusts end; `after` ticks since
fn crossed(pen: Layer.Pen, stage: duel.Stage, swing: duel.Swing, after: f64) void {
    if (swing == .third) stage.bow(pen, after);
    if (swing == .second or after < 0 or after >= 6) return;
    const length = duel.blade(stage.level).length;
    const at = stage.point(.{ .a = 0 }, length + if (swing == .third) @as(f64, 11) else 4);
    const size = float(stage.level) * 1.5 + 5 - after;
    blades.star(pen, at, size, size * 0.8, &.{ .snow, .peach, .pink });
}

// px a flying sword hangs over its ground seen from before or behind him
const sword_height = 14;

fn screen_way(dir: SheetStrip.Dir) [2]f64 {
    return switch (dir) {
        .right, .left => .{ 1, 0 },
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
    };
}

fn angle_of(dir: SheetStrip.Dir) f64 {
    return switch (dir) {
        .right, .left => 0,
        .down => std.math.pi / 2.0,
        .up => -std.math.pi / 2.0,
    };
}

fn forge(layer: *Layer, game: *const Game, state: *const Bloodslash, here: Stance) void {
    const held = &state.forge;
    const shutting = held.shut < Forge.shut_ticks;
    if (!held.open and !shutting) return;
    const dir = game.player.dir;
    const pen = pen_of(layer, here.mirror);
    const way = screen_way(dir);
    const spot = Forge.circle_spot(dir);
    const circle = [2]f64{ here.feet[0] + spot[0], here.feet[1] + spot[1] };
    const shape = held.shape();
    const grow: f64 = held.grow;
    var r = blades.forge_radius(grow) * shape.circle;
    const frame = here.frame;
    if (!held.open) {
        const age = held.shut / tick_frames;
        r *= 1 - vampire_ink.ease_in(float(age) / 5);
        blades.forge_circle(pen, circle, way, r, grow, frame);
        if (!state.great.live) return;
        blades.star(pen, circle, 6 - float(age), 9 - float(age), &.{ .snow, .pink });
        vampire_ink.spray(pen, circle[0], circle[1], here.feet[1], age, 91, 8, -1.6, 1.4);
        return;
    }
    const ticks = game.player.mode_ticks;
    const look = blades.scaled(blades.great_blade, shape.size * blades.forge_size(grow));
    const hilt = blades.along(circle, way, -look.grip * 0.2, 0);
    blades.forge_streams(pen, here.feet, circle, way, r, grow, frame);
    blades.forge_circle(pen, circle, way, r, grow, frame);
    blades.sword(pen, hilt, angle_of(dir), look, frame, 1);
    if (grow < 1) return blades.forge_sparks(pen, hilt, way, look.length, frame);
    // a blow may have cut the move on this very tick, the circle still open: its ticks start over
    const full = (ticks -| Forge.full) / tick_frames;
    blades.forge_bling(pen, hilt, circle, way, look.length, full);
}

// the great sword in flight, its streak, then its drops as it comes apart in the air
fn great(layer: *Layer, state: *const Bloodslash, frame: usize) void {
    const flying = &state.great;
    if (!flying.live) return;
    const pen = pen_of(layer, mirror_of(flying.dir, flying.feet[0]));
    const way = screen_way(flying.dir);
    const spot = Forge.circle_spot(flying.dir);
    const feet = [2]f64{ @floor(flying.feet[0]), @floor(flying.feet[1]) + feet_down };
    const circle = [2]f64{ feet[0] + spot[0], feet[1] + spot[1] };
    const look = blades.scaled(blades.great_blade, flying.shape().size);
    const now = flying.thrown(flying.age);
    const side = way[1] == 0;
    // away from the viewer or toward him it climbs less: up the screen is ahead there
    const climb = now.climb * @as(f64, if (side) 1 else 0.3);
    const out = now.out - Forge.circle_ahead;
    const hilt = [2]f64{
        circle[0] + way[0] * out,
        circle[1] + way[1] * out - climb,
    };
    const angle = angle_of(flying.dir) + if (side) now.tilt else 0;
    const apart = flying.apart;
    if (flying.age < apart + 4) {
        blades.forge_streak(pen, circle, way, out, flying.age / tick_frames);
    }
    if (flying.age < apart) {
        const ground = if (side) feet[1] + 1 else hilt[1] + sword_height;
        const middle = blades.along(hilt, way, look.length / 2, 0);
        for (0..3) |k| {
            const x = middle[0] + (float(k) - 1) * if (side) look.length / 4 else 2;
            blades.flight_shadow(pen, x, ground);
        }
        return blades.sword(pen, hilt, angle, look, frame, 1);
    }
    const age = (flying.age - apart) / tick_frames;
    blades.sword_dissolve(pen, hilt, angle, look, way, age, frame);
}

// the blades of the whirl on one side of him (`near`: before), with the ring on the ground, what
// is drawn into a held one, and the burst it ends in
fn whirl_half(layer: *Layer, state: *const Bloodslash, here: Stance, near: bool) void {
    const turning = &state.whirl;
    const pen = layer.pen();
    const feet = [2]f64{ @floor(turning.feet[0]), @floor(turning.feet[1]) + feet_down };
    const look = blades.whirl_blade(turning.level);
    const shape = turning.shape();
    const s = turning.frames();
    const widen = turning.widen();
    const frame = here.frame;
    if (!turning.live) {
        if (turning.gone >= Whirl.gone_ticks) return;
        for (0..shape.blades) |k| {
            const spot = shape.blade_at(k, s, widen, feet);
            if (spot.near != near) continue;
            const age = turning.gone / tick_frames;
            blades.blade_burst(pen, spot.at, spot.angle, feet[1], age, k * 5 + 3);
        }
        return;
    }
    const charge = turning.charge();
    if (!near) {
        const ring = if (turning.held) 0.6 + charge * 0.4 else @min(1, s / 4);
        if (turning.level >= 2 or turning.held) {
            blades.whirl_ground(pen, feet, shape.radius + 6 + widen * 0.8, s, ring);
        }
        if (turning.held) {
            const haze = 0.15 + charge * 0.25;
            const at = [2]f64{ feet[0], feet[1] + 1 };
            blades.oval(pen, at, 8 + charge * 10, 2 + charge * 2, .wine, haze);
        }
    } else if (turning.held) {
        if (charge < 1) blades.whirl_motes(pen, feet, charge, frame);
        const full = (turning.k -| Whirl.full) / tick_frames;
        if (charge >= 1) blades.whirl_full(pen, feet, full);
    }
    if (turning.held) blades.orbit_threads(pen, shape, s, widen, feet, charge, near);
    for (0..shape.blades) |k| {
        blades.orbit_ribbon(pen, shape, k, s, widen, feet, look, near);
    }
    for (0..shape.blades) |k| {
        const spot = shape.blade_at(k, s, widen, feet);
        if (spot.near != near) continue;
        const age = turning.blade_age(k);
        if (age < 3) {
            blades.twinkle(pen, spot.at[0], spot.at[1], .pink);
            continue;
        }
        for (1..shape.ghosts + 1) |g| {
            const ghost = shape.blade_at(k, s - float(g) * 1.2, widen, feet);
            blades.sword(pen, ghost.at, ghost.angle, look, frame + k, 0.5 - float(g) * 0.15);
        }
        blades.sword(pen, spot.at, spot.angle, look, frame + k, 1);
        blades.orbit_sheds(pen, shape, k, s, widen, feet, look, frame);
        if (turning.held and charge >= 1) {
            blades.orbit_burns(pen, spot.at, spot.angle, look, frame, k);
        }
    }
}

// the blades shot out of the held whirl: tip first with a streak, standing in what they hit, burst
fn shot_blades(layer: *Layer, state: *const Bloodslash, frame: usize) void {
    const pen = layer.pen();
    for (&state.shots, 0..) |*shot, k| {
        if (shot.state == .none) continue;
        const ground = shot.ground(shot.out);
        const at = [2]f64{ ground[0], ground[1] - Flung.orbit_up + feet_down };
        const angle = trig.atan2(shot.way[1], shot.way[0]);
        const look = blades.whirl_blade(shot.level);
        const age = float(shot.ticks) / tick_frames;
        switch (shot.state) {
            .none => unreachable,
            .flying => blades.flung_streak(pen, at, angle, shot.out, age),
            .stuck => if (shot.ticks < 6) blades.flung_streak(pen, at, angle, shot.out, age + 6),
            .burst => {
                const burst_age = shot.ticks / tick_frames;
                const floor = ground[1] + feet_down;
                blades.blade_burst(pen, at, angle, floor, burst_age, k * 7 + 1);
                continue;
            },
        }
        blades.sword(pen, at, angle, look, frame + k, 1);
    }
    const ring = state.ring;
    if (ring.ticks >= Flung.Ring.shown) return;
    const feet = [2]f64{ @floor(ring.feet[0]), @floor(ring.feet[1]) + feet_down };
    blades.whirl_flung(pen, feet, ring.ticks / tick_frames);
}

// a blow on a body as the mockups drew it: a star, drops thrown off the side it was struck on;
// felled it bursts
fn landed(layer: *Layer, game: *const Game, mark: *const Bloodslash.Mark) f32 {
    const mobs = &game.mobs;
    const i = mark.mob;
    const alive = i < mobs.n and mobs.alive(i);
    const scale: f64 = if (alive) mobs.size_px(i) / crab_size else 1;
    const x: f64 = if (alive) fixed.float_of(mobs.middle(i)[0]) else mark.x;
    const ground: f32 = if (alive) cull.feet(view_mob.sprite(game, i)) else mark.ground;
    const gy: f64 = ground;
    const age = (game.tick -% mark.tick) / tick_frames;
    const side: f64 = if (mark.from_left) -1 else 1;
    const pen = layer.pen();
    const blood = layer.bleeding(mark.bleeds);
    const seed: usize = mark.tick % 61;
    const level: usize = mark.level;
    // out of the struck side and up
    const up: f64 = if (mark.from_left) -2.0 else -1.1;
    switch (mark.kind) {
        .cut, .thrust => {
            const at = [2]f64{ x + side * 6 * scale, gy - 11 * scale };
            const thrown: f64 = if (mark.from_left) -1.2 else std.math.pi + 1.2;
            vampire_ink.spray(blood, at[0], at[1] + 1, gy, age, seed, 5 + 2 * level, thrown, 1.8);
            if (age < 3) {
                const size = 4 + float(level) * 2;
                blades.star(pen, at, size, 3, &.{ .snow, .pink, .red });
            }
            vampire_ink.hit(pen, at[0], at[1], age, mark.kind == .thrust or level == 3);
        },
        // many a second: a nick, a few drops, gone before the next few
        .storm => {
            if (age > 7) return ground + over + 1;
            const at = [2]f64{
                x + (vampire_ink.noise(seed, 3) - 0.5) * 14 * scale,
                gy - (5 + vampire_ink.noise(seed, 4) * 12) * scale,
            };
            const thrown: f64 = if (mark.from_left) -1.0 else std.math.pi + 1.0;
            vampire_ink.spray(blood, at[0], at[1], gy, age, seed, 3 + level, thrown, 1.9);
            if (age < 3) blades.star(pen, at, 5 - float(age), 4 - float(age), &.{ .snow, .pink });
        },
        .great => {
            blades.splash(blood, x + side * 4, gy - 14 * scale, gy, age, seed, 1.5);
            const on: f64 = if (mark.from_left) -0.4 else std.math.pi + 0.4;
            vampire_ink.spray(blood, x + side * 2, gy - 14 * scale, gy, age, seed + 9, 12, on, 2.6);
        },
        .whirl => {
            vampire_ink.spray(blood, x, gy - 10 * scale, gy, age, seed, 5, up, 1.6);
            vampire_ink.hit(pen, x, gy - 10 * scale, age, level == 3);
        },
        .shot => {
            vampire_ink.spray(blood, x, gy - 10 * scale, gy, age, seed, 10, up, 2.2);
            if (age < 9) blades.splash(blood, x, gy - 11 * scale, gy, age, seed + 4, 1.2);
        },
    }
    if (mark.felled) {
        blades.splash(blood, x, gy - 8, gy, age, seed + 17, 2);
        vampire_ink.spray(blood, x, gy - 10, gy, age, seed + 23, 14, -1.57, 2.4);
    }
    return ground + over + 1;
}

test "bloodslash: every tick of every move fits its sprites, among mobs all round him" {
    const test_util = @import("../../../system/test_util.zig");
    const input_control = @import("../../../input/control.zig");
    const Case = struct { action: input_control.Action, held: usize, every: usize = 20 };
    const cases = [_]Case{
        .{ .action = .attack, .held = 1 },             .{ .action = .attack, .held = 80 },
        .{ .action = .heavy, .held = 1 },              .{ .action = .heavy, .held = 160 },
        .{ .action = .attack, .held = 1, .every = 8 },
    };
    var most: usize = 0;
    for (cases) |case| {
        var game = Game.init_plain();
        game.player.form = .vampire;
        game.skilltree.set_blade_level(.bloodslash, 3);
        game.player.sets.set = .bloodslash;
        game.player.sets.levels = game.skilltree.vampire_sets();
        const middle = test_util.mob_target(&game, 40);
        const around = [_][2]i32{
            .{ -80, 0 }, .{ -40, 26 }, .{ -40, -26 }, .{ 20, 0 }, .{ 50, 10 },
        };
        for (around, 1..) |off, i| {
            game.mobs.pos[i] = game.mobs.pos[0] + fixed.from_px(off);
            game.mobs.kind[i] = game.mobs.kind[0];
            test_util.still(&game, i);
        }
        game.mobs.n = 1 + around.len;
        for (0..game.mobs.n) |i| game.mobs.hp[i] = 3000;
        const at = fixed.to_float(middle);
        const cam = [2]f32{ at[0] - 190, at[1] - 90 };
        var drew: usize = 0;
        for (0..case.held + 260) |tick| {
            game.player.blood.stacks = 5;
            const again = case.held == 1 and tick % case.every == 0 and tick < 160;
            const pressed = tick < case.held or again;
            game.step(if (pressed) test_util.press(case.action) else .empty);
            var buffers: Sorted.Buffers(max_sprites + 400, 0) = .{};
            var sorted = buffers.sorted();
            var layer: Layer = .{};
            layer.begin(cam);
            const body = player_look.drawn(&game.player, player_look.sprite(&game.player));
            add(&sorted, &layer, &game, body, cull.bottom(body));
            drew = @max(drew, sorted.n);
        }
        errdefer std.debug.print("{t} held {d}: {d}\n", .{ case.action, case.held, drew });
        try std.testing.expect(drew > 60);
        most = @max(most, drew);
    }
    try std.testing.expect(most <= max_sprites);
}
