//! the vampire's Shadow as its mockups drew it: the jaws, the pools, the coat wings, the abyss

const std = @import("std");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Shadow = @import("../../../system/weapon/Shadow.zig");
const fight_form_vampire_shadow = @import("../../../fight/form/vampire/shadow.zig");
const combat = @import("../../../fight/combat.zig");
const player_look = @import("../../../player/look.zig");
const art_form_vampire = @import("../../../art/form/vampire.zig");
const art_form_vampire_shadow = @import("../../../art/form/vampire/shadow.zig");
const wings = @import("../../../art/form/vampire/shadow/wings.zig");
const abyss = @import("../../../art/form/vampire/shadow/abyss.zig");
const vampire_ink = @import("../../../art/form/vampire/ink.zig");
const swarm = @import("../../../art/form/vampire/swarm.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const lighting = @import("../../../world/lighting.zig");
const trig = @import("engine:trig.zig");
const Layer = @import("../../fight/Layer.zig");
const eyes = @import("eyes.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");

const float = vampire_ink.float;
const at = fight_form_vampire_shadow.abyss;
const tick_frames = 2;
const over: f32 = 0.5;
// the soles over a body cell's bottom row
const sole = 2;
const cell_px = art_form_vampire.cell_px;

// the most sprites a frame: 730 the worst a walk of every move found (the clap on four mobs), more
// mobs and a jaw or a crescent still out on top
pub const max_sprites = 1000;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const out: Out = .{
        .sorted = sorted,
        .layer = layer,
        .game = game,
        .now = game.tick -% 1,
        .t = game.tick / tick_frames,
    };
    const shadow = &game.runs.shadow;
    out.jaws(shadow);
    out.pools(shadow, body, feet_key);
    out.dived(&shadow.abyss, body);
    out.coat(shadow, body, feet_key);
    for (&shadow.crescents) |*crescent| out.crescent(crescent);
    out.marks(shadow);
    if (!shadow.torn.live) return;
    // cut short the wings fall to a burst of night
    const age = (out.now -% shadow.torn.tick) / tick_frames;
    const x, const ground = shadow.torn.at;
    swarm.coat_burst(layer.pen(), x - 7, ground - 14, age, 5);
    swarm.coat_burst(layer.pen(), x + 7, ground - 14, age, 9);
    out.put(feet_key + over);
}

/// what he holds sinks knee deep, what he bites jolts up
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const shadow = &game.runs.shadow;
    if (!game.mobs.alive(i)) return;
    const now = game.tick -% 1;
    for (shadow.pools) |pool| {
        if (pool.live and pool.mob == i) sprite.y += @floatCast(@round(sunk(now, pool)));
    }
    for (shadow.jaws) |jaw| {
        if (!jaw.live or !jaw.bit or jaw.mob != i) continue;
        const age = (vampire_ink.since(now, jaw.tick + jaw.run) orelse continue) / tick_frames;
        if (age < 6) sprite.y -= @floatCast(@round(trig.sin(float(age) / 6 * std.math.pi) * 5));
    }
    for (shadow.marks) |mark| {
        const age = now -% mark.tick;
        if (!mark.live or mark.kind != .slap or age >= thrown_ticks) continue;
        if (@abs(Shadow.ground_of(&game.mobs, i)[0] - mark.x) > 60) continue;
        if (mark.mob != i) continue;
        sprite.y -= @floatCast(@round(trig.sin(float(age) / thrown_ticks * std.math.pi) * 9));
    }
}

const thrown_ticks = 20;
const sink_px = 5;

// px a pool's mob stands in it
fn sunk(tick: u32, pool: Shadow.Pool) f64 {
    if (pool.caught == 0) return 0;
    const deep = @min(sink_px, float(tick -% pool.caught) / tick_frames);
    if (!pool.closing) return deep;
    return @max(0, deep - float(tick -% pool.closed) / tick_frames);
}

// a frame's drawing: each depth filled in the layer, then put at its key
const Out = struct {
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    // the tick shown: the last one stepped (the clock runs on past it)
    now: u32,
    // the mockups' frame
    t: usize,

    fn put(out: Out, key: f64) void {
        out.layer.put(out.sorted, @floatCast(key));
        const corner = out.layer.corner;
        out.layer.begin(.{ @floatFromInt(corner[0]), @floatFromInt(corner[1]) });
    }

    // ---- the jaws

    fn jaws(out: Out, shadow: *const Shadow) void {
        const pen = out.layer.pen();
        for (shadow.jaws) |jaw| {
            if (!jaw.live) continue;
            const spot = [2]f64{ jaw.at[0], jaw.at[1] };
            const from = [2]f64{ jaw.from[0], jaw.from[1] };
            const age = out.now -% jaw.tick;
            const snapped = if (jaw.running) null else (age - jaw.run) / tick_frames;
            const half: f64 = Shadow.jaw_halves[jaw.level - 1][0];
            const runs = (jaw.running or jaw.run > 0) and (snapped orelse 0) < 14;
            if (runs) {
                const tail = float(snapped orelse 0) / 10;
                const start = between(from, spot, tail);
                art_form_vampire_shadow.streak(pen, start, spot, half * 0.4, out.t);
                out.put(@min(from[1], spot[1]) - 6);
            }
            const s = snapped orelse continue;
            if (s >= 16) continue;
            const wide = half + 1;
            const rx = if (s < 12) wide else wide * (1 - float(s - 12) / 4);
            art_form_vampire_shadow.pool(pen, spot[0], spot[1] + 1, rx, out.t);
            const lifting: usize = if (s < 10) 10 else 3;
            art_form_vampire_shadow.motes(pen, spot[0], spot[1], half, out.t, lifting, 3);
            out.put(spot[1] - 5);
            if (s >= 10) continue;
            const shut = if (s < 2) float(s) / 2 else 1 - float(s - 2) / 8;
            art_form_vampire_shadow.jaw(pen, spot[0], spot[1], half, shut, out.t);
            out.put(spot[1] + over);
        }
    }

    // ---- the held palm

    fn pools(out: Out, shadow: *const Shadow, body: layout.Sprite, feet_key: f32) void {
        const pen = out.layer.pen();
        const player = &out.game.player;
        const palm = if (motion_of(player) == .jaws_hold) hand_of(player, body) else null;
        for (shadow.pools) |pool| {
            if (!pool.live) continue;
            const from = palm orelse [2]f64{ pool.from[0], pool.from[1] };
            const root = [2]f64{ from[0], pool.from[1] };
            const spot = [2]f64{ pool.at[0], pool.at[1] };
            const age = out.now -% pool.tick;
            const closing = float(out.now -% pool.closed) / tick_frames;
            const shut = if (pool.closing) closing else 0;
            const share = vampire_ink.ease_out(float(age) / Shadow.spread_ticks);
            art_form_vampire_shadow.streak(pen, root, between(root, spot, share), 3.5, out.t);
            out.put(@min(root[1], spot[1]) - 6);
            if (age + 4 < Shadow.spread_ticks) continue;
            art_form_vampire_shadow.pool(pen, spot[0], spot[1] + 1, 12 - shut * 2, out.t);
            art_form_vampire_shadow.motes(pen, spot[0], spot[1], 10, out.t, 10, 5);
            const holds = pool.caught != 0 and !pool.closing;
            if (holds) art_form_vampire_shadow.held_teeth(pen, spot[0], spot[1], out.t);
            out.put(spot[1] + if (pool.caught != 0) over else -5);
        }
        const hand = palm orelse return;
        if (player.mode_ticks < Shadow.palm_down) return;
        eyes.flare(pen, body);
        pen.put(hand[0], hand[1] + 1, .purple);
        pen.put(hand[0] + 1, hand[1] + 1, .purple);
        out.put(feet_key + over);
    }

    // ---- the coat wings

    fn coat(out: Out, shadow: *const Shadow, body: layout.Sprite, feet_key: f32) void {
        const player = &out.game.player;
        const motion = motion_of(player) orelse return;
        const ticks = player.mode_ticks;
        if (motion == .jaws and sending(ticks)) {
            eyes.flare(out.layer.pen(), body);
            return out.put(feet_key + over);
        }
        const act = act_of(motion, ticks) orelse return;
        const stage: WingStage = .of(player, body, if (motion == .abyss) spring(ticks) else 0);
        const pose = pose_of(act) orelse return;
        const charge = charge_of(player, shadow, act);
        const view = stage.place.view;
        const back = out.pen_of(stage);
        const x = stage.cx;
        const ground = stage.place.ground;

        if (out.game.player.gain >= 2 and act == .before and player.niche.held_ticks == 0) {
            const eaten = drain_share(player, out.game.vitals.mana);
            art_form_vampire_shadow.hungry_pool(back, x, ground, eaten * 14, out.t);
        }
        const swept: ?usize = switch (act) {
            .before => null,
            .after => |ticks_after| vampire_ink.since(ticks_after / tick_frames, 1),
        };
        art_form_vampire_shadow.clouds(back, view, x, ground, charge.clouds, swept, out.t);
        if (act == .before and charge.share < 1 and ticks >= tick_frames) {
            const to = if (motion == .wings) stage.hand else stage.place.shoulder;
            art_form_vampire_shadow.heavy_charge(back, x, ground, to, out.t, charge.share);
        }
        const before = wings.before_him(view, pose);
        if (view == .side) wings.draw(back, stage.place, pose, out.t, .far);
        if (!before) out.near(stage, pose);
        out.put(feet_key - over);

        if (motion == .abyss) {
            // sprung off the ground: his body drawn with the wings round it
            const up = spring(ticks);
            if (up > 0) stamp(out.layer.pen(), out.game, body, -up, std.math.inf(f64));
        }
        if (before) out.near(stage, pose);
        eyes.flare(out.layer.pen(), body);
        if (charge.stage_age) |age| {
            art_form_vampire_shadow.full_ring(back, stage.place.shoulder, age);
        }
        switch (act) {
            .before => {},
            .after => |ticks_after| {
                const now = ticks_after / tick_frames;
                if (now == 1 or now == 2) out.halves(stage, now, pose);
            },
        }
        out.put(feet_key + over);
    }

    // the near wing, or both seen from the front and behind
    fn near(out: Out, stage: WingStage, pose: wings.Pose) void {
        const pen = out.pen_of(stage);
        wings.draw(pen, stage.place, pose, out.t, .near);
        if (stage.place.view == .side) return;
        wings.draw(mirrored(pen, stage.cx), stage.place, pose, out.t, .near);
    }

    fn halves(out: Out, stage: WingStage, now: usize, pose: wings.Pose) void {
        const pen = out.pen_of(stage);
        const was = wings.striking(now - 1).stroke;
        wings.smear(pen, stage.place, was, pose.stroke);
        if (stage.place.view != .side) {
            wings.smear(mirrored(pen, stage.cx), stage.place, was, pose.stroke);
        }
    }

    fn pen_of(out: Out, stage: WingStage) Layer.Pen {
        var pen = out.layer.pen();
        pen.mirror = stage.mirror;
        return pen;
    }

    // ---- the crescent

    fn crescent(out: Out, thrown: *const Shadow.Crescent) void {
        if (!thrown.live) return;
        const flat = Flat.of(thrown.dir, thrown.feet);
        const stage = Shadow.stages[thrown.stage];
        const age = Shadow.flown(out.now, thrown);
        const place: wings.Place = .{
            .view = view_of(thrown.dir),
            .shoulder = .{ flat.x, flat.ground - shoulder_up },
            .ground = flat.ground,
        };
        wings.crescent(out.pen_flat(flat), place, .{
            .age = age,
            .size = stage.size,
            .ends = thrown.ends,
            .shards = stage.shards,
        }, out.t);
        // it sorts by the ground its front is over
        const front = wings.crescent_front(age) + wings.crescent_r * stage.size;
        const ground = Shadow.on_way(thrown.dir, thrown.feet, @floatCast(front))[1];
        out.put(ground + front_over);
    }

    fn pen_flat(out: Out, flat: Flat) Layer.Pen {
        var pen = out.layer.pen();
        pen.mirror = flat.mirror;
        return pen;
    }

    // ---- the blows on the mobs

    fn marks(out: Out, shadow: *const Shadow) void {
        for (shadow.marks, 0..) |mark, k| {
            if (!mark.live) continue;
            const age = (out.now -% mark.tick) / tick_frames;
            if (age >= Shadow.mark_ticks / tick_frames) continue;
            const pen = out.layer.pen();
            const blood = out.layer.bleeding(mark.bleeds);
            const x: f64 = mark.x;
            const ground: f64 = mark.ground;
            const side: f64 = if (mark.from_left) 1 else -1;
            switch (mark.kind) {
                .chew => if (age < 3) vampire_ink.hit(pen, x, ground - 3, age, false),
                .jaw => {
                    if (age < 10) spray_off(blood, x, ground - 6, ground, age, 17, 6, -1.57, 1.6);
                    vampire_ink.hit(pen, x - 2 * side, ground - 6, age, true);
                },
                .cut => {
                    const way: f64 = if (mark.from_left) -1.4 else -std.math.pi + 1.4;
                    spray_off(blood, x, ground - 9, ground, age, 23 + k, 7, way, 1.7);
                    art_form_vampire_shadow.ink_burst(pen, x, ground - 8, age, k + 13);
                    vampire_ink.hit(pen, x - 2 * side, ground - 10, age, true);
                },
                .slap => {
                    const way = -1.6 + side * 0.4;
                    spray_off(blood, x, ground - 10, ground, age, 41 + k, 10, way, 2.2);
                    vampire_ink.hit(pen, x, ground - 10, age, true);
                },
            }
            // what falls by his shadow is burst by it
            if (mark.felled) {
                art_form_vampire_shadow.ink_burst(pen, x - 5, ground - 6, age, k + 51);
                art_form_vampire_shadow.ink_burst(pen, x + 5, ground - 12, age, k + 71);
                spray_off(blood, x, ground - 8, ground, age, 61 + k, 12, -1.57, 2.4);
            }
            out.put(ground + front_over);
        }
    }

    // ---- the abyss

    fn dived(out: Out, cast: *const Shadow.Abyss, body: layout.Sprite) void {
        if (!cast.live) return;
        const ticks = out.now -% cast.tick;
        const age = ticks / tick_frames;
        const flat = Flat.of(cast.dir, cast.feet);
        const view = view_of(cast.dir);
        const pen = out.pen_flat(flat);
        const holes = Shadow.holes(cast.leap);
        const under = flat.ahead(view, holes[0]);
        const burst = flat.ahead(view, holes[1]);
        const spot = flat.ahead(view, cast.leap);
        const radius: f64 = 24;

        // the ground: the pool he sprang off closing, the splash area, the hole he comes out of
        const close = 14 * (1 - std.math.clamp(float(ticks -| at.dive) / 16, 0, 1));
        art_form_vampire_shadow.hungry_pool(pen, flat.x, flat.ground, close, out.t);
        if (close >= 1) out.put(flat.ground - 6);
        if (ticks >= at.burst and ticks < at.clap) {
            const grow = @min(1, float(ticks - at.burst) / (at.land - at.burst));
            const rx = radius * grow;
            art_form_vampire_shadow.oval(pen, spot[0], spot[1] + 1, rx, rx * 0.22, .ink, 0.5);
            out.put(spot[1] - 8);
        }
        if (vampire_ink.since(ticks, at.land)) |torn| {
            const heals = std.math.clamp(float(torn -| hole_stays) / hole_heals, 0, 1);
            abyss.hole(pen, spot[0], spot[1], torn / tick_frames, heals, out.t);
            const spread = 8 + (radius - 8) * std.math.clamp(float(torn) / 6, 0, 1);
            const back = @min(1, float(ticks -| at.rise) / (at.stood - at.rise + 4));
            const rx = spread * (1 - vampire_ink.ease_in_out(back));
            art_form_vampire_shadow.hungry_pool(pen, spot[0], spot[1], rx, out.t);
            out.put(spot[1] - 9);
        }
        if (ticks < at.dive) return;

        if (ticks < at.under + tick_frames) out.dart(cast, flat, view, holes[0], ticks);
        if (vampire_ink.since(age, at.under / tick_frames)) |a| {
            art_form_vampire_shadow.splash(pen, under[0], under[1], a, 7, 0.8);
            if (a <= 16) out.put(under[1] + front_over);
        }
        if (ticks > at.under and ticks < at.burst) {
            const u = vampire_ink.ease_in(float(ticks - at.under) / (at.burst - at.under));
            const ahead = vampire_ink.lerp(holes[0] + 4, holes[1], u);
            const fin = flat.ahead(view, ahead);
            abyss.fin(pen, view, fin, out.t);
            out.put(fin[1] + front_over);
        }
        if (ticks >= at.burst) out.beast(pen, view, burst, spot, ticks);
        if (vampire_ink.since(age, at.burst / tick_frames)) |a| {
            art_form_vampire_shadow.splash(pen, burst[0], burst[1], a, 11, 1.1);
            if (a <= 16) out.put(burst[1] + front_over);
        }
        if (vampire_ink.since(age, at.land / tick_frames)) |a| if (a < 4) {
            art_form_vampire_shadow.ink_burst(pen, spot[0], spot[1] - 1, a, 19);
        };
        if (vampire_ink.since(age, at.clap / tick_frames)) |a| if (a < 20) {
            abyss.clap(pen, spot[0], spot[1], radius, a);
        };
        out.put(spot[1] + front_over);
        const own = out.game.player.niche.gone;
        if (ticks >= at.rise and own) out.rising(pen, spot, body, ticks);
    }

    fn dart(
        out: Out,
        cast: *const Shadow.Abyss,
        flat: Flat,
        view: art_form_vampire_shadow.View,
        entry: f64,
        ticks: u32,
    ) void {
        const pen = out.pen_flat(flat);
        const feet = [2]f64{ flat.x, flat.ground };
        const mouth = flat.ahead(view, entry)[1];
        for (1..4) |k| {
            const was = dive_share(ticks -| @as(u32, @intCast(k * tick_frames)));
            const back = abyss.dive(view, feet, entry, was);
            if (back.at[1] >= mouth) continue;
            const off = art_form_vampire_shadow.turned(view, -4, 0);
            swarm.puff(pen, back.at[0] + off[0], back.at[1] + off[1], k - 1);
        }
        const now = abyss.dive(view, feet, entry, dive_share(ticks));
        if (ticks < at.dive + 4) {
            const shade = flat.ahead(view, vampire_ink.lerp(6, entry, dive_share(ticks)));
            art_form_vampire_shadow.shade(pen, shade[0], shade[1], 3);
        }
        now.draw(pen, mouth);
        _ = cast;
        out.put(@max(flat.ground, mouth) + over);
    }

    fn beast(
        out: Out,
        pen: Layer.Pen,
        view: art_form_vampire_shadow.View,
        burst: [2]f64,
        spot: [2]f64,
        ticks: u32,
    ) void {
        const leap: abyss.Leap = .{ .view = view, .burst = burst, .land = spot };
        const beast_now: abyss.Beast = .on(leap, leap.head(air_share(ticks)));
        const cut = if (view == .side) spot[1] + 1 else std.math.inf(f64);
        const gone = if (view == .side)
            beast_now.spine[0][1] > spot[1] + 8
        else
            beast_now.out[0] >= beast_now.out[1];
        if (ticks > at.land and gone) return;
        const flying = @min(1, air_share(ticks));
        const shadow_at = between(burst, spot, flying);
        if (view != .side) art_form_vampire_shadow.shade(pen, shadow_at[0], shadow_at[1], 6);
        beast_now.draw(pen, cut, out.t);
        if (ticks < at.land) for (0..3) |k| {
            const back: abyss.Beast =
                .on(leap, leap.head(air_share(ticks -| @as(u32, @intCast((k + 1) * tick_frames)))));
            if (back.out[0] > 0) continue;
            const tail = back.spine[0];
            const off = art_form_vampire_shadow.turned(view, -float(k) * 2, 0);
            const low = if (view == .side) spot[1] - 2 else std.math.inf(f64);
            if (tail[1] < low) swarm.puff(pen, tail[0] + off[0], tail[1] + off[1], k / 2 + 1);
        };
        // over everything it flies past
        out.put(@max(shadow_at[1], burst[1]) + front_over);
    }

    // he rises out of the hole in his coat, cut at the ground, night running off him
    fn rising(out: Out, pen: Layer.Pen, spot: [2]f64, body: layout.Sprite, ticks: u32) void {
        const age = (ticks - at.rise) / tick_frames;
        const u = vampire_ink.ease_out(float(ticks - at.rise + 2) / (at.stood - at.rise));
        const depth = @round(30 * (1 - u));
        art_form_vampire_shadow.shade(pen, spot[0], spot[1], 3 + 3 * u);
        stamp(out.layer.pen(), out.game, body, depth, spot[1] + 2);
        abyss.runs_off(pen, spot[0], spot[1], depth, age);
        if (age < 2) art_form_vampire_shadow.ink_burst(pen, spot[0], spot[1] - 6, age, 33);
        out.put(spot[1] + over);
    }
};

// ticks the hole he rose out of stays open, then closes over
const hole_stays = 76;
const hole_heals = 34;
// what flies or splashes is drawn over the bodies on its ground
const front_over: f64 = 2;
// px over the ground the crescent flies, his shoulder in the stroke
const shoulder_up = 12;

fn spray_off(
    pen: Layer.Pen,
    x: f64,
    y: f64,
    ground: f64,
    age: usize,
    seed: usize,
    count: usize,
    dir: f64,
    speed: f64,
) void {
    vampire_ink.spray(pen, x, y, ground, age, seed, count, dir, speed);
}

fn between(from: [2]f64, to: [2]f64, u: f64) [2]f64 {
    return .{ vampire_ink.lerp(from[0], to[0], u), vampire_ink.lerp(from[1], to[1], u) };
}

fn dive_share(ticks: u32) f64 {
    return @min(1, float(ticks -| at.dive) / (at.under - at.dive));
}

fn air_share(ticks: u32) f64 {
    return float(ticks -| at.burst) / (at.land - at.burst);
}

// px the stroke springs him up before the dive (the mockup's 3, then 7)
fn spring(ticks: u32) f64 {
    return switch (ticks / tick_frames) {
        0 => 0,
        1 => 3,
        else => 7,
    };
}

fn motion_of(player: *const Player) ?combat.Motion {
    if (player.mode != .attack or player.fighter() != .shadow or player.niche.gone) return null;
    return player.spec().motion;
}

fn view_of(dir: SheetStrip.Dir) art_form_vampire_shadow.View {
    return switch (dir) {
        .left, .right => .side,
        .down => .front,
        .up => .back,
    };
}

fn facing_of(dir: SheetStrip.Dir) usize {
    return switch (dir) {
        .down => 0,
        .up => 1,
        .left, .right => 2,
    };
}

fn mirrored(pen: Layer.Pen, about: f64) Layer.Pen {
    var out = pen;
    out.mirror = about;
    return out;
}

/// a spot his feet were at, drawn as facing right and turned over facing left
const Flat = struct {
    x: f64,
    ground: f64,
    mirror: ?f64,

    fn of(dir: SheetStrip.Dir, feet: [2]f32) Flat {
        const x: f64 = feet[0];
        // a cell's 24th px, turned over, is its 23rd
        return .{ .x = x, .ground = feet[1], .mirror = if (dir == .left) x - 0.5 else null };
    }

    fn ahead(flat: Flat, view: art_form_vampire_shadow.View, far: f64) [2]f64 {
        const off = art_form_vampire_shadow.turned(view, far, 0);
        return .{ flat.x + off[0], flat.ground + off[1] };
    }
};

// a body level's coat makes wings this much wider
const wider_a_level = 0.12;

/// where the wings hang on the drawn body this frame, as facing right
const WingStage = struct {
    place: wings.Place,
    cx: f64,
    hand: [2]f64,
    mirror: ?f64,

    fn of(player: *const Player, body: layout.Sprite, up: f64) WingStage {
        const marks = player_look.marks(player);
        const neck = marks.neck;
        const hand = marks.hand;
        const size: layout.Size = @bitCast(body.size);
        const half = float(size.w) * layout.tile_px / 2;
        const left = @floor(@as(f64, body.x)) + half - cell_px / 2;
        const top = @floor(@as(f64, cull.bottom(body))) - cell_px - up;
        const cx = left + cell_px / 2;
        const side = player.dir == .left or player.dir == .right;
        // from the front and behind a wing hangs off each shoulder
        const in: f64 = if (side) 1 else 2;
        return .{
            .place = .{
                .view = view_of(player.dir),
                .shoulder = .{ left + float(neck[0]) - in, top + float(neck[1]) + 3 },
                .ground = top + up + cell_px - sole,
                .wide = 1 + wider_a_level * float(player.coat_index()),
            },
            .cx = cx,
            .hand = .{ left + float(hand[0]), top + float(hand[1]) },
            .mirror = if (player.dir == .left) cx - 0.5 else null,
        };
    }
};

// the palm on the ground (as drawn, turned over facing left)
fn hand_of(player: *const Player, body: layout.Sprite) [2]f64 {
    const palm = player_look.marked(player, body, player_look.marks(player).hand);
    return .{ @floor(palm[0]), @floor(palm[1]) };
}

// ticks since the press while the wings are out, or since they were let go
const Act = union(enum) { before: u32, after: u32 };

fn act_of(motion: combat.Motion, ticks: u32) ?Act {
    const unfurled = fight_form_vampire_shadow.unfurled;
    if (motion == .wings) return .{ .before = ticks };
    if (motion == .abyss) return if (ticks < at.dive) .{ .after = ticks } else null;
    if (motion != .stroke) return null;
    return if (ticks < unfurled) .{ .before = ticks } else .{ .after = ticks - unfurled };
}

// his eyes lit while his shadow runs and bites
fn sending(ticks: u32) bool {
    return ticks >= fight_form_vampire_shadow.moves.light1.windup and ticks <= 28;
}

const wings_from = 4;

fn pose_of(act: Act) ?wings.Pose {
    switch (act) {
        .before => |ticks| {
            if (ticks < wings_from) return null;
            return wings.unfurling(float((ticks - wings_from) / tick_frames));
        },
        .after => |ticks| {
            const pose = wings.striking(ticks / tick_frames);
            return if (pose.back >= 1) null else pose;
        },
    }
}

const Charge = struct {
    // of the last stage (the motes drawn in), of the clouds in the air
    share: f64,
    clouds: f64,
    // frames since the last stage came
    stage_age: ?usize = null,
};

const cloud_ticks = 28;

fn charge_of(player: *const Player, _: *const Shadow, act: Act) Charge {
    const held = switch (act) {
        .before => |ticks| ticks,
        .after => player.niche.held_ticks,
    };
    const first, const second = fight_form_vampire_shadow.stages;
    const last: u32 = if (player.gain > 0) second else first;
    const gathered = std.math.clamp(float(held -| wings_from) / cloud_ticks, 0, 1);
    const deeper = std.math.clamp(float(held -| first) / cloud_ticks, 0, 0.4);
    var out: Charge = .{
        .share = std.math.clamp(float(held) / float(last), 0, 1),
        .clouds = @max(0.3, gathered + if (player.gain > 0) deeper else 0),
    };
    if (act == .after) return out;
    const steps = [_]u32{ first, second, fight_form_vampire_shadow.full };
    for (steps[0 .. @as(usize, player.gain) + 1]) |step| {
        if (vampire_ink.since(held, step)) |age| out.stage_age = age / tick_frames;
    }
    return out;
}

// how far the pool under him has eaten its grass on the way to the abyss
fn drain_share(player: *const Player, mana: u32) f64 {
    if (!Shadow.may_dive(player, mana)) return 0;
    const from = fight_form_vampire_shadow.stages[0];
    const span = float(fight_form_vampire_shadow.full - from);
    return std.math.clamp(float(player.mode_ticks -| from) / span, 0, 1);
}

/// the drawn body `down` px lower, cut at `cut` (the ground): its px through the pen, his night
/// coat dithered in as view/player.zig mixes it
fn stamp(pen: Layer.Pen, game: *const Game, body: layout.Sprite, down: f64, cut: f64) void {
    const night: f64 = lighting.night_share(game.hour());
    const cell: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    const w = @as(usize, size.w) * layout.tile_px;
    const h = @as(usize, size.h) * layout.tile_px;
    const left = @as(usize, cell.tx) * layout.tile_px;
    const top = @as(usize, cell.ty) * layout.tile_px;
    for (0..h) |row| {
        const y = @floor(@as(f64, body.y)) + float(row) + down;
        if (y >= cut) return;
        for (0..w) |column| {
            const index = base_sheet.pixel(left + column, top + row);
            if (index == 0) continue;
            const shown = if (cell.flip) w - 1 - column else column;
            const x = @floor(@as(f64, body.x)) + float(shown);
            const by_night = pen.kept(x, y, night);
            const color: u4 = if (by_night) @intCast(index) else base_sheet.day_coat[index];
            pen.put(x, y, @fromBackingInt(color));
        }
    }
}

test "shadow: every move draws its frames within the most, on every facing, and leaves nothing" {
    const input_control = @import("../../../input/control.zig");
    const test_util = @import("../../../system/test_util.zig");
    const fixed = @import("engine:fixed.zig");
    const Walk = struct {
        // a move at a level facing one way with mobs round him, every frame drawn: the most
        // sprites one took
        fn walked(
            dir: SheetStrip.Dir,
            level: u2,
            action: input_control.Action,
            held: usize,
        ) !usize {
            var game = Game.init_plain();
            // the widest coat
            game.skilltree.owned.insert(.coat_2);
            game.skilltree.owned.insert(.coat_3);
            game.player.form = .vampire;
            game.skilltree.set_blade_level(.shadow, level);
            game.player.sets = .{ .set = .shadow, .levels = game.skilltree.vampire_sets() };
            _ = test_util.mob_target(&game, 60);
            @memset(&game.solid, false);
            game.player.dir = dir;
            game.mobs.n = 4;
            const feet = game.player.feet_middle();
            const ats = [_][2]i32{ .{ 60, 0 }, .{ 74, 8 }, .{ 84, -8 }, .{ 96, 0 } };
            for (ats, 0..) |off, i| {
                game.mobs.kind[i] = game.mobs.kind[0];
                game.mobs.hp[i] = 1000;
                test_util.still(&game, i);
                const way = dir.way();
                const to = feet + fixed.from_px(.{
                    way[0] * off[0] + way[1] * off[1], way[1] * off[0] + way[0] * off[1],
                });
                game.mobs.pos[i] += to - game.mobs.feet(i);
            }
            var buffers: Sorted.Buffers(4 * max_sprites, 0) = .{};
            var layer: Layer = .{};
            var most: usize = 0;
            for (0..held + 200) |tick| {
                game.step(if (tick < held) test_util.press(action) else .empty);
                var sorted = buffers.sorted();
                const body = player_look.drawn(&game.player, player_look.sprite(&game.player));
                layer.begin(.{ body.x - 180, body.y - 90 });
                add(&sorted, &layer, &game, body, cull.bottom(body));
                most = @max(most, sorted.n);
            }
            var sorted = buffers.sorted();
            const body = player_look.drawn(&game.player, player_look.sprite(&game.player));
            layer.begin(.{ body.x - 180, body.y - 90 });
            add(&sorted, &layer, &game, body, cull.bottom(body));
            try std.testing.expectEqual(@as(usize, 0), sorted.n);
            return most;
        }
    };
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for ([_]u2{ 1, 2, 3 }) |level| {
        most = @max(most, try Walk.walked(dir, level, .attack, 1));
        most = @max(most, try Walk.walked(dir, level, .attack, 120));
        most = @max(most, try Walk.walked(dir, level, .heavy, 1));
        most = @max(most, try Walk.walked(dir, level, .heavy, fight_form_vampire_shadow.full + 2));
    };
    try std.testing.expect(most > max_sprites / 2);
    try std.testing.expect(most <= max_sprites);
}
