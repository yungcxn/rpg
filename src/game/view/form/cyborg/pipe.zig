//! the cyborg's pipe as drawn on the world: the page's own glass, on the ground its foes stand on

const std = @import("std");
const palette = @import("palette");
const base_sheet = @import("../../../art/base/sheet.zig");
const mob_pack = @import("../../../art/mob/pack.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const layout = @import("engine:shader/layout.zig");
const Player = @import("../../../Player.zig");
const Pipe = @import("../../../system/weapon/Pipe.zig");
const Bubble = @import("../../../system/weapon/Pipe/Bubble.zig");
const Ball = @import("../../../system/weapon/Pipe/Ball.zig");
const fight_form_cyborg_pipe = @import("../../../fight/form/cyborg/pipe.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const art_form_cyborg_pipe = @import("../../../art/form/cyborg/pipe.zig");
const coat = @import("../../../art/form/cyborg/pipe/coat.zig");
const pipe_glass = @import("../../../art/form/cyborg/pipe/glass.zig");
const pipe_gilding = @import("../../../art/form/cyborg/pipe/gilding.zig");
const whip = @import("../../../art/form/cyborg/pipe/whip.zig");
const bat = @import("../../../art/form/cyborg/pipe/bat.zig");
const hands_pipe = @import("../../../art/form/cyborg/hands/pipe.zig");
const view_mob = @import("../../mob.zig");
const key_bias = @import("../../key_bias.zig");
const blink = @import("../../blink.zig");
const hand_grip = @import("hand_grip.zig");
const thin = @import("thin.zig");

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 800;
// three bubbles grown together: the glass keeps its rims, its haze thins (max_sprites)
const hazes = [_]f64{ 0.7, 0.35, 0.1 };
// what all coats may cost of it, the rest is what flies and what he holds
const room_of = [_]usize{ 330, 330, 165, 110, 82, 66, 55, 47, 41 };

const pipe_long = 12;
const window = [2]usize{ 320, 168 };
const over = 0.02;
const float = cyborg_ink.float;

/// what the page's drawing asks of the game: `behind` is a layer of its own, sorted under him
const Pane = struct {
    c: Layer.Pen,
    back: Layer.Pen,
    layer: *Scratch,
    t: usize,
    level: usize,
    hand: [2]f64,
    aim: f64,
    tip: [2]f64,
    long: f64 = pipe_long,
    x: f64,
    ground: f64,
    // the share of the dither kept: many balls, less haze
    haze: f64 = 1,
    // the way he faces: left is drawn as right, both pens turned over about his middle
    ahead: [2]f64 = .{ 1, 0 },
    // the lowest ground drawn on: a foe standing there is behind the glass
    low: *f64,
    // who is seen through the glass
    foes: []const Foe = &.{},

    pub fn grass(pane: Pane, x: f64, y: f64) bool {
        for (pane.foes) |*foe| if (foe.at(x, y) != 0) return false;
        return true;
    }

    // a foe in cold glass is its own cell in the cold tint, one sprite (cooled)
    pub fn chill(_: Pane, _: f64, _: f64) void {}

    pub fn behind(pane: Pane, _: pipe_gilding.Behind) Layer.Pen {
        return pane.back;
    }

    fn on(pane: Pane, ground: f64) Pane {
        var out = pane;
        out.ground = ground;
        pane.low.* = @max(pane.low.*, ground);
        return out;
    }

    fn facing(pane: Pane, dir: SheetStrip.Dir) Pane {
        var out = pane;
        const ahead = dir.ahead();
        out.ahead = .{ @abs(ahead[0]), ahead[1] };
        const middle: ?f64 = if (dir == .left) pane.x else null;
        out.c.mirror = middle;
        out.back.mirror = middle;
        return out;
    }

    // a point of the world as this pane's pens take it
    fn own(pane: Pane, p: [2]f64) [2]f64 {
        return if (pane.c.mirror) |middle| .{ 2 * middle - p[0], p[1] } else p;
    }

    // so far ahead of `p`, on the ground
    fn ahead_of(pane: Pane, p: [2]f64, far: f64) [2]f64 {
        return .{ p[0] + pane.ahead[0] * far, p[1] + pane.ahead[1] * far };
    }
};

const foe_px: usize = @max(64, mob_pack.widest * layout.tile_px);
/// a foe's own px as its sprite shows them now, turned over with the pane that draws it
const Foe = struct {
    px: [foe_px * foe_px]u8,
    w: usize,
    h: usize,
    corner: [2]f64,

    // in place: a value of it is KBs to copy
    fn read(out: *Foe, sprite: layout.Sprite, mirror: ?f64) void {
        const size: layout.Size = @bitCast(sprite.size);
        const shown: layout.Cell = @bitCast(sprite.cell);
        out.w = @as(usize, size.w) * layout.tile_px;
        out.h = @as(usize, size.h) * layout.tile_px;
        const left: f64 = @round(sprite.x);
        const across = float(out.w);
        const from = if (mirror) |middle| 2 * middle - left - across + 1 else left;
        out.corner = .{ @max(0, from), @max(0, @round(sprite.y)) };
        const flip = shown.flip != (mirror != null);
        for (0..out.h) |y| for (0..out.w) |x| {
            const column = if (flip) out.w - 1 - x else x;
            out.px[y * out.w + x] = base_sheet.pixel(
                @as(usize, shown.tx) * layout.tile_px + column,
                @as(usize, shown.ty) * layout.tile_px + y,
            );
        };
    }

    fn at(foe: *const Foe, x: f64, y: f64) u8 {
        const column = @round(x) - foe.corner[0];
        const row = @round(y) - foe.corner[1];
        if (column < 0 or row < 0) return 0;
        if (column >= float(foe.w) or row >= float(foe.h)) return 0;
        return foe.px[@as(usize, @intFromFloat(row)) * foe.w + @as(usize, @intFromFloat(column))];
    }

    fn shell(foe: *const Foe) coat.Shell {
        return .{
            .px = foe.px[0 .. foe.w * foe.h],
            .w = foe.w,
            .h = foe.h,
            .corner = .{ @intFromFloat(foe.corner[0]), @intFromFloat(foe.corner[1]) },
        };
    }

    // its middle over its lowest drawn row
    fn stand(foe: *const Foe) coat.Stand {
        var row = foe.h;
        while (row > 1) : (row -= 1) {
            if (std.mem.findNone(u8, foe.px[(row - 1) * foe.w ..][0..foe.w], &.{0}) != null) break;
        }
        return .{
            .x = foe.corner[0] + float(foe.w / 2),
            .ground = foe.corner[1] + float(row - 1),
        };
    }
};

// leaves out what the foe's own sprite shows already
const CoatPen = struct {
    pen: Layer.Pen,
    foe: *const Foe,
    cold: bool,
    share: f64,

    pub fn put(out: CoatPen, x: f64, y: f64, color: palette.Color) void {
        const under = out.foe.at(x, y);
        const shown = if (out.cold) palette.cold[under] else @as(palette.Color, @fromBackingInt(
            @as(u4, @intCast(under)),
        ));
        if (under == 0 or shown != color) out.pen.put(x, y, color);
    }

    pub fn kept(out: CoatPen, x: f64, y: f64, share: f64) bool {
        return out.pen.kept(x, y, share * out.share);
    }
};

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const pipe = &game.runs.pipe;
    if (!pipe.awake) return;
    const from = sorted.n;
    draw(sorted, layer, game, body, feet_key);
    sorted.n = @min(sorted.n, from + max_sprites);
}

fn draw(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const pipe = &game.runs.pipe;
    const player = &game.player;
    const from = sorted.n;
    const cam = [2]f32{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) };
    var back: Layer = undefined;
    var scratch: Scratch = undefined;
    const feet = hand_grip.feet_of(body);
    scratch.begin(.{ feet[0] - window[0] / 2, feet[1] - window[1] / 2 - 10 }, window);
    const nowhere = feet[1] - 1000;
    var low = nowhere;
    var pane: Pane = .{
        .c = back.pen(),
        .back = back.pen(),
        .layer = &scratch,
        .t = game.tick / Pipe.tick_frames,
        .level = @min(player.gain + 1, 3),
        .hand = feet,
        .aim = 0,
        .tip = feet,
        .x = feet[0],
        .ground = feet[1],
        .low = &low,
    };
    // each coat on its foe's own depth, one after the other through the back layer
    var worn: u8 = 0;
    for (&pipe.coats) |*own| worn += @intFromBool(own.live);
    for (&pipe.coats) |*own| if (own.live) {
        back.begin(cam);
        coated(sorted, &back, pane, game, own, worn);
    };
    back.begin(cam);
    pane.c = layer.pen();
    low = nowhere;
    const holds = player.in_hand() == .pipe and !blink.off(game);
    const grips = holds and player.mode == .attack;
    var mine = pane.facing(player.dir);
    const shown = grips and gripped(&mine, body, player);
    const held_at = mine.own(mine.hand);
    for (&pipe.bursts) |*burst| if (burst.live) thrown(pane, game, burst, mine);
    if (pipe.ball.state != .none) flown(sorted, pane, game, &pipe.ball);
    if (shown) held(sorted, mine, game, body);
    if (pipe.whip.live) lashed(pane.facing(pipe.whip.dir), pipe, game.tick);
    // the splinters of level 3 fly behind him: they share with what is before him
    const left = max_sprites -| (sorted.n - from);
    thin.to(&back, @max(left / 2, left -| thin.runs(layer)), .{});
    back.put(sorted, feet_key - over);
    // over the foes on the lowest ground it drew on
    const deep: f32 = @floatCast(low - feet[1] + foe_deep);
    const hand: thin.Kept = if (shown) .{ .x = held_at[0], .y = held_at[1], .near = 15 } else .{};
    thin.to(layer, max_sprites -| (sorted.n - from), hand);
    layer.put(sorted, feet_key + if (player.dir == .up) -over else @max(over, deep));
}

// how far a foe's sprite reaches under the ground it stands on
const foe_deep = 9;

/// a foe in the ball or the bubble floats in its middle
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const pipe = &game.runs.pipe;
    if (!pipe.awake) return;
    const bubble = &pipe.bubble;
    if (bubble.live and bubble.near) for (bubble.foes[0..bubble.count], 0..) |held_mob, k| {
        if (held_mob != @as(u8, @intCast(i))) continue;
        const up = @min(5, float32(game.tick -| bubble.births[k]) / 6);
        sprite.* = cell.off_ground(sprite.*, up);
    };
    for (pipe.ball.taken, 0..) |held_mob, k| if (held_mob) |mob| {
        if (mob != i or pipe.ball.state == .none) continue;
        sprite.* = cell.off_ground(sprite.*, pipe.ball.seat(k)[1]);
    };
}

fn float32(v: anytype) f32 {
    return @floatFromInt(v);
}

// his fist and the way the pipe points in the cell shown; false: another body
fn gripped(pane: *Pane, body: layout.Sprite, player: *const Player) bool {
    const hands = &hands_pipe.hands;
    const at = hand_grip.at(.pipe, hands, .fist, body, player.dir) orelse return false;
    const fist = pane.own(at);
    const shown: layout.Cell = @bitCast(body.cell);
    const spot = arm_band.bands.get(.pipe).spot_at(shown.tx, shown.ty) orelse return false;
    var aim = art_form_cyborg_pipe.angle_at(spot % 32);
    if (player.move == fight_form_cyborg_pipe.whirls) {
        const turn = float(player.mode_ticks) / 28 * std.math.tau;
        aim = whip.whirl_aim(turn);
    }
    pane.hand = fist;
    pane.aim = hand_grip.turned(if (player.dir == .left) .right else player.dir, aim);
    pane.long = if (player.dir == .right or player.dir == .left) pipe_long else pipe_long - 2;
    pane.tip = cyborg_ink.polar(fist, pane.aim, pane.long);
    return true;
}

const melting = 1.0;

// what is on the pipe: the gob, the breath, the ribbon, the bubble that swells
fn held(sorted: *Sorted, pane: Pane, game: *const Game, body: layout.Sprite) void {
    const player = &game.player;
    const now = player.mode_ticks;
    const age = now / Pipe.tick_frames;
    var gob: f64 = 0;
    var breathes = false;
    const move = player.move;
    const bats = move == fight_form_cyborg_pipe.bats;
    if (move == .light1) {
        gob = if (now < 10) 2.7 else 0;
    } else if (move == .light2) {
        gob = if (now < 10) 2 else 0;
    } else if (move == .light3) {
        if (now >= 20 and now < 38) whip.spike(pane, (now - 20) / 2);
    } else if (move == fight_form_cyborg_pipe.throws) {
        gob = if (now < 10) 1.5 else 0;
    } else if (move == fight_form_cyborg_pipe.whirls) {
        gob = 1.5;
    } else if (move == fight_form_cyborg_pipe.puffs) {
        breathes = now < 14;
    } else if (bats or move == fight_form_cyborg_pipe.bats_small) {
        const row = [3]u32{ 16, 52, 86 };
        const once = [1]u32{if (bats) 26 else 22};
        const strikes: []const u32 = if (bats and pane.level == 3) &row else &once;
        for (strikes, 0..) |at, k| if (now >= at and now < at + 8) {
            bat.swing(pane, (now - at) / 2, ([3]bat.Way{ .flat, .rise, .chop })[k]);
        };
    }
    if (breathes) {
        gob = 2.7 + 0.17 * float(age);
        pipe_glass.breath(pane);
    }
    // the bubble goes over the pipe's end, its neck on the mouth
    pipe_glass.pipe(pane, gob, melting);
    var hands = pane.c;
    hands.mirror = null;
    if (player.dir != .up) hand_grip.close(hands, player, body, pane.own(pane.hand));
    const hangs = pane.on(pane.ground + @max(0, pane.ahead[1]) * 34);
    if (player.move == fight_form_cyborg_pipe.whirls) whip.ribbon(hangs, .{
        .age = age,
        .phase = float(now) / 28 * std.math.tau,
        .alone = pane.level == 1,
    });
    blown(sorted, pane, game);
}

fn blown(sorted: *Sorted, on_him: Pane, game: *const Game) void {
    const player = &game.player;
    const tick = game.tick;
    const now = player.mode_ticks;
    const bubble = &game.runs.pipe.bubble;
    const way = on_him.ahead;
    // facing down it stands lower on the screen than he does
    const pane = on_him.on(on_him.ground + @max(0, way[1]) * (Bubble.mouth_px + 10));
    if (player.move == fight_form_cyborg_pipe.puffs and now >= 14 and now < 24) {
        const r = 3 + 1.5 * float((now - 14) / 2);
        return bat.ball(pane, .{ .at = pane.ahead_of(pane.tip, r + 2), .r = r }, 1, pane.tip);
    }
    if (player.move == fight_form_cyborg_pipe.bats_small and now < 22) {
        const r = @min(6, 2 + 4 * ease.out(.cubic, @min(1, float(now) / 12)));
        const at = if (now < 12) pane.ahead_of(pane.tip, r) else before(pane, on_him.ground);
        return bat.ball(pane, .{ .at = at, .r = r }, 1, if (now < 12) pane.tip else null);
    }
    if (!bubble.live) return;
    if (bubble.near) return lobes(sorted, pane, game);
    const last = player.move == fight_form_cyborg_pipe.bats;
    const heat = if (bubble.freed) |freed| pipe_glass.cooling(tick / 2, freed / 2, 12) else 1;
    const goal: f64 = ([3]f64{ 12, 13, 9 })[bubble.level - 1];
    if (bubble.level == 3) {
        // each hangs higher than the last, the first struck is down before him
        const strikes = [_]u32{ 16, 52 };
        var struck: usize = 0;
        for (strikes) |at| struck += @intFromBool(last and now >= at);
        for (struck..bubble.count) |k| {
            const born = k * Bubble.blown_ticks;
            const age = float((tick -| bubble.born) -| born);
            const r = 2 + (goal - 2) * ease.out(.cubic, @min(1, age / 12));
            const down = before(pane, on_him.ground);
            const high = 16 * float(k - struck);
            // facing down or up they hang beside each other, never over him
            const aside = if (way[0] == 0) high * 1.1 else -way[0] * high * 0.25;
            const up = if (way[0] == 0) 0 else high;
            const tip = pane.tip;
            const ahead_px = (tip[0] - pane.x) * way[0] + (tip[1] - on_him.ground) * way[1];
            const blows = bubble.freed == null and age < 12 and (ahead_px > 10 or way[0] == 0) and
                k == 0;
            const own = if (blows)
                pane.ahead_of(tip, r)
            else
                [2]f64{ down[0] + aside, down[1] - up + trig.sin(age * 0.15) };
            const neck: ?[2]f64 = if (blows) tip else null;
            bat.ball(pane, .{ .at = own, .r = r }, if (blows) 1 else heat, neck);
        }
        return;
    }
    const age = float(tick -| bubble.born) / 2;
    if (!last) {
        const grown = 2 + (goal - 2) * ease.out(.cubic, @min(1, age / 20));
        const r = @min(goal, grown + 0.7 * trig.sin(age * 0.8));
        return bat.ball(pane, .{ .at = pane.ahead_of(pane.tip, r), .r = r }, 1, pane.tip);
    }
    const wobble = 1 + 0.1 * trig.cos(float(now) * 0.45) * @max(0, 1 - float(now) / 18);
    bat.ball(pane, .{ .at = before(pane, on_him.ground), .r = goal, .flat = wobble }, heat, null);
}

// where a bubble waits to be struck
fn before(pane: Pane, ground: f64) [2]f64 {
    const at = pane.ahead_of(.{ pane.x, ground }, Bubble.mouth_px + 10);
    return .{ at[0], at[1] - Ball.flies_high };
}

// a foe held in glass, seen through it: cold, it is its own cell in the cold tint
fn within(
    sorted: *Sorted,
    pane: Pane,
    game: *const Game,
    i: usize,
    cold: bool,
    out: *Foe,
) bool {
    if (i >= game.mobs.n or !game.mobs.alive(i)) return false;
    var sprite = view_mob.sprite(game, i);
    lift(game, i, &sprite);
    if (cold) cooled(sorted, sprite);
    out.read(sprite, pane.c.mirror);
    return true;
}

fn cooled(sorted: *Sorted, sprite: layout.Sprite) void {
    var shown = sprite;
    var tint: layout.Cell = @bitCast(shown.cell);
    tint.tint = @backingInt(palette.Tint.cold);
    shown.cell = @bitCast(tint);
    sorted.add_keyed(shown, cull.bottom(sprite) + key_bias.lit);
}

fn lobes(sorted: *Sorted, pane: Pane, game: *const Game) void {
    const bubble = &game.runs.pipe.bubble;
    const tick = game.tick;
    var out: [3]pipe_glass.Lobe = undefined;
    if (bubble.count == 0) return;
    const after = if (bubble.freed) |freed| float(tick -| freed) / 2 else 0;
    const first = float(tick -| bubble.births[0]) / 2;
    const heat = if (bubble.freed == null) @max(0.6, 1 - first / 90) else @max(0, 0.6 - after / 12);
    var floor: f64 = -std.math.inf(f64);
    for (out[0..bubble.count], 0..) |*lobe, k| {
        const age = float(tick -| bubble.births[k]) / 2;
        const u = 0.12 + 0.88 * ease.out(.cubic, @min(1, age / 12));
        const wob = trig.sin(float(tick) * 0.35 + float(k) * 2) * 1.3 * @max(0, 1 - after / 6);
        const size = ([3][2]f64{ .{ 19, 16 }, .{ 18, 20 }, .{ 17, 16 } })[k];
        const rx = size[0] * u + wob;
        const ry = size[1] * u - wob;
        const spot = pane.own(px64(bubble.spots[k]));
        const goal = [2]f64{ spot[0], spot[1] + 1 - ry };
        const root = if (k == 0) pane.tip else out[k - 1].at;
        lobe.* = .{ .at = cyborg_ink.mix(root, goal, @min(1, age / 9)), .rx = rx, .ry = ry };
        floor = @max(floor, bubble.spots[k][1]);
    }
    var own = pane.on(floor);
    own.haze = hazes[bubble.count - 1];
    var seen: [3]Foe = undefined;
    var n: usize = 0;
    for (bubble.foes[0..bubble.count]) |held_mob| if (held_mob) |i| {
        n += @intFromBool(within(sorted, own, game, i, heat <= 0.15, &seen[n]));
    };
    own.foes = seen[0..n];
    const flat = pane.ground - floor < 4 and pane.ground - floor > -4;
    pipe_glass.ball(own, out[0..bubble.count], heat, if (after < 2 and flat) pane.tip else null);
    if (bubble.freed) |freed| if (cyborg_ink.since(tick, freed + Bubble.touch_tick)) |run| {
        const spot = [2]f64{ out[0].at[0] - out[0].rx * 0.93, floor - 9 };
        pipe_glass.forked(pane.c, spot, @min(1, float(run + 2) / 12), out[0].rx * 1.7);
    };
}

fn flown(sorted: *Sorted, plain: Pane, game: *const Game, ball: *const Ball) void {
    const tick = game.tick;
    const pane = plain.facing(ball.dir);
    var own = pane.on(ball.at[1]);
    own.level = ball.level;
    const way = pane.ahead;
    const ground = pane.own(px64(ball.at));
    const start = pane.own(px64(ball.from));
    const heat = if (ball.small) 1 else pipe_glass.cooling(tick / 2, (ball.struck -| 26) / 2, 12);
    const r: f64 = ball.r;
    if (ball.state == .flies) {
        const at = [2]f64{ ground[0], ground[1] - Ball.flies_high };
        const gone = @abs(ground[0] - start[0]) + @abs(ground[1] - start[1]);
        bat.wake(own, at, r, gone, heat);
        const flat: f64 = if (way[0] == 0) 0.95 else 1.05;
        return bat.ball(own, .{ .at = at, .r = r, .flat = flat, .roll = gone / 40 }, heat, null);
    }
    const at = [2]f64{ ground[0], ground[1] + 1 - r };
    const gone = (ground[0] - start[0]) * way[0] + (ground[1] - start[1]) * way[1];
    var seen: [3]Foe = undefined;
    var n: usize = 0;
    const cold = ball.count < 2;
    for (ball.taken) |held_mob| if (held_mob) |i| {
        n += @intFromBool(within(sorted, own, game, i, cold, &seen[n]));
    };
    own.foes = seen[0..n];
    if (ball.count > 1) own.level = 1;
    bat.ball(own, .{ .at = at, .r = r, .roll = gone / 13 }, 0, null);
    // the skin it grew last: gold, then ruby
    if (ball.count > 1) for ([2]f64{ 0, 1 }) |in| {
        const gold = ball.count == 2;
        const outer: palette.Color = if (gold) .orange else .red;
        const inner: palette.Color = if (gold) .sand else .pink;
        cyborg_ink.ring(own.c, at[0], at[1], r - in, if (in == 0) outer else inner, 1);
    };
    if (ball.next) |sent| {
        const u = float(tick - sent) / Ball.joins_ticks;
        const sent_from = [2]f64{ start[0], start[1] - Ball.flies_high };
        const joins = cyborg_ink.mix(sent_from, at, u * 0.7);
        bat.ball(own, .{ .at = joins, .r = 9, .flat = 1.1 }, 0, null);
    }
}

// the lash runs out hot, sets blue in the air, breaks link by link
fn lashed(pane: Pane, pipe: *const Pipe, tick: u32) void {
    const lash = &pipe.whip;
    const age = (tick -| lash.tick) / Pipe.tick_frames;
    const long = lash.move == fight_form_cyborg_pipe.throws;
    if (age >= @as(usize, if (long) 24 else 17)) return;
    const way = pane.ahead;
    const flat = way[1] == 0;
    const feet = pane.own(px64(lash.from));
    // the pipe's mouth in the frame he throws: what sets in the air stays there as he draws back
    const spot: usize = if (lash.move == .light2) 4 else 2;
    const drawn: SheetStrip.Dir = if (flat) .right else lash.dir;
    const fist = hands_pipe.hands.at(.fist, drawn, spot);
    const aim = hand_grip.turned(drawn, art_form_cyborg_pipe.angle_at(spot));
    const near = cyborg_ink.polar(.{ 0, 0 }, aim, if (flat) pipe_long else pipe_long - 2);
    const from = [2]f64{ feet[0] + fist[0] + near[0], feet[1] + fist[1] + near[1] };
    const frames: f64 = if (long) 5 else 4;
    const reach = ease.out(.quart, @min(1, float(age + 1) / frames));
    const goal = [2]f64{ feet[0] + way[0] * lash.far, feet[1] + way[1] * lash.far - 12 };
    const end = cyborg_ink.mix(from, goal, reach);
    var own = pane.on(@max(feet[1], goal[1] + 12));
    own.level = lash.level;
    const heat = if (long) @max(0, 1 - float(age) * 0.075) else whip.lash_heat(age);
    if (long and lash.level > 1) return whip.coil(own, from, end, .{
        .age = age,
        .heat = heat,
        .gone = if (age > 16) float(age - 16) / 7 else 0,
        .lift = 0,
        .thrown = .{ .from = .{ from, from, end }, .part = @min(1, 0.4 + 0.35 * float(age)) },
    });
    // it bows up as he throws it, facing down and up it also bows aside
    const first = lash.move == .light1;
    const falls = float(@min(age, 7));
    const first_rise = if (age < 3) 56 else 34 - 7 * float(@min(age, 7) -| 3);
    const short_rise = 28 - 46 * @max(0, 1 - float(age) / 4) - 2 * falls;
    const next_rise = if (long) 24 - 3 * falls else short_rise;
    const rise: f64 = if (first) first_rise else next_rise;
    const sideways: f64 = if (first) 26 else -26;
    const middle = cyborg_ink.mix(from, end, if (lash.move == .light1) 0.3 else 0.6);
    const aside: f64 = if (flat) 0 else sideways;
    const still = float(@min(age, 7));
    pipe_glass.strand(own, .{
        .a = from,
        .via = .{ middle[0] + aside, middle[1] - rise * @as(f64, if (flat) 1 else 0.4) },
        .b = end,
        .t = still,
        .heat = heat,
        .broken = float(age -| @as(usize, if (long) 14 else 8)),
        .level = lash.level,
    });
    own.layer.lay(own.c, pipe_glass.ramp_of(heat)[3], own.ground + 1);
}

fn thrown(plain: Pane, game: *const Game, burst: *const Pipe.Burst, mine: Pane) void {
    const age = (game.tick -| burst.tick) / Pipe.tick_frames;
    if (age * 2 >= Pipe.burst_ticks) return;
    const pane = plain.facing(burst.dir);
    var own = pane.on(burst.at[1]);
    own.level = burst.level;
    const ground = pane.own(px64(burst.at));
    const at = [2]f64{ ground[0], ground[1] - burst.high };
    // into the pipe, wherever he holds it now
    const tip = pane.own(mine.own(mine.tip));
    const home: ?[2]f64 = if (burst.level == 3) tip else null;
    const seed: usize = burst.seed;
    switch (burst.kind) {
        .splash => whip.landed(own, .{ at[0] - 3, at[1] }, age + 2, seed),
        .coat => {
            if (burst.mob) |i| if (i < game.mobs.n and game.mobs.alive(i) and
                age < coat.husk_frames)
            {
                var foe: Foe = undefined;
                foe.read(view_mob.sprite(game, i), own.c.mirror);
                coat.husk(own.layer, own.c, foe.shell(), foe.stand(), own.level, .{
                    .layers = float(burst.layers),
                    .age = age,
                });
            };
            whip.struck_open(own, at, age, seed);
            const alone = burst.level == 1;
            const turned = if (burst.dir == .left) .right else burst.dir;
            const ahead: f64 = hand_grip.turned(turned, -8);
            pipe_glass.shards(own, age, .{
                .at = at,
                .wall = if (alone) 5 else 11,
                .n = ([3]usize{ 14, 11, 5 })[burst.level - 1],
                .aim = if (alone) ahead else -60,
                .fan = if (alone) 34 else 130,
                .force = if (alone) 2.6 else 1,
                .seed = seed,
                .home = home,
                .turn = 9,
            });
        },
        .ball => {
            pipe_glass.flash(own, at, burst.size + 1, age);
            whip.struck_open(own, at, age, seed + 6);
            const n = ([3]usize{ 24, 18, 12 })[burst.level - 1];
            const wall = burst.size + 1;
            pipe_glass.shards(own, age, .{
                .at = at,
                .wall = wall,
                .n = n,
                .force = 1.1,
                .seed = seed,
            });
        },
        .hot => {
            whip.hot_burst(own, at, age, seed + 3, burst.size);
        },
        .skin => pipe_glass.shards(own, age, .{
            .at = at,
            .wall = burst.size,
            .n = 9 + 2 * seed,
            .seed = 12 + seed,
            .tones = ([3][2]@TypeOf(pipe_glass.melt[0]){
                .{ .sky, .blue }, .{ .sand, .orange }, .{ .pink, .red },
            })[seed],
            .home = if (seed == 0) tip else null,
            .turn = 8,
            .ring = true,
        }),
        .touch => bat.touch(own, at, age, 0),
        .clink => if (age < 4) {
            cyborg_ink.burst(own.layer, at, age, seed, 9, &pipe_glass.cool);
            own.layer.lay(own.c, .navy, own.ground + 1);
        },
    }
}

// glass on a foe as the page draws it; a big one never whole: a plate on the side it was hit from
fn coated(
    sorted: *Sorted,
    layer: *Layer,
    plain: Pane,
    game: *const Game,
    own: *const Pipe.Coat,
    worn: u8,
) void {
    const i = own.mob;
    if (i >= game.mobs.n or !game.mobs.alive(i)) return;
    const pane = plain.facing(own.dir);
    const sprite = view_mob.sprite(game, i);
    var foe: Foe = undefined;
    foe.read(sprite, pane.c.mirror);
    const stand = foe.stand();
    const heat = pipe_glass.cooling(game.tick / Pipe.tick_frames, own.laid / Pipe.tick_frames, 15);
    const how: coat.Glaze = .{ .layers = float(own.layers), .heat = heat };
    const level: usize = @max(1, @min(3, game.player.gain + 1));
    const key = cull.bottom(sprite) + 2 * key_bias.lit;
    const room = room_of[@min(worn, room_of.len - 1)];
    if (game.mobs.row(i).heft == .big and pane.ahead[1] == 0) {
        var front: coat.Front = @splat(null);
        for (&front, 0..) |*edge, row| {
            const y = stand.ground - coat.plate_top + float(row);
            edge.* = for (0..foe.w) |x| {
                if (foe.at(foe.corner[0] + float(x), y) != 0) break foe.corner[0] + float(x);
            } else null;
        }
        coat.slab(pane.layer, pane.c, front, stand.ground, level, how);
        thin.to(layer, room, .{});
        return layer.put(sorted, key);
    }
    const cold = heat <= 0.15;
    if (cold) cooled(sorted, sprite);
    const pen: CoatPen = .{ .pen = pane.c, .foe = &foe, .cold = cold, .share = 1 / float(worn) };
    coat.coated(pen, foe.shell(), stand, level, how);
    thin.to(layer, room - 1, .{});
    layer.put(sorted, key);
}

fn px64(p: [2]f32) [2]f64 {
    return .{ p[0], p[1] };
}

test "pipe: every move, facing and level, five foes in the glass, within its sprites" {
    const t = std.testing;
    const fixed = @import("engine:fixed.zig");
    const test_util = @import("../../../system/test_util.zig");
    const fight_form_cyborg = @import("../../../fight/form/cyborg.zig");
    const Play = struct { heavy: bool, held: usize, every: usize, foe_from: i32 };
    const plays = [_]Play{
        .{ .heavy = false, .held = 1, .every = 28, .foe_from = 40 },
        .{ .heavy = false, .held = 60, .every = 90, .foe_from = 40 },
        .{ .heavy = true, .held = 1, .every = 50, .foe_from = 40 },
        .{ .heavy = true, .held = 80, .every = 130, .foe_from = 40 },
        .{ .heavy = true, .held = 80, .every = 200, .foe_from = 100 },
    };
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: usize = 0;
    const dirs = std.enums.values(SheetStrip.Dir);
    for (plays) |play| for (dirs) |dir| for ([2]u2{ 1, 3 }) |level| {
        var game: Game = Game.init();
        _ = test_util.mob_target(&game, 40);
        const feet = game.mobs.feet(0);
        const ahead = dir.ahead();
        const way = fixed.from_px(.{ @intFromFloat(ahead[0]), @intFromFloat(ahead[1]) });
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.pipe, level);
        game.player.form = .cyborg;
        game.player.arms.held = .pipe;
        game.player.dir = dir;
        test_util.feet_at(&game, feet - way * @as(@Vector(2, i32), @splat(play.foe_from)));
        game.mobs.n = 5;
        for (1..5) |i| {
            game.mobs.kind[i] = game.mobs.kind[0];
            const far: @Vector(2, i32) = @splat(@intCast(i * 24));
            game.mobs.pos[i] = game.mobs.pos[0] + way * far;
        }
        var worst: usize = 0;
        for (0..260) |tick| {
            for (0..5) |i| {
                test_util.still(&game, i);
                game.mobs.hp[i] = 10_000;
            }
            const key = test_util.press(if (play.heavy) .heavy else .attack);
            game.step(if (tick % play.every < play.held) key else .empty);
            if (tick % 2 == 0) continue;
            const player = &game.player;
            const px = fixed.to_float(player.feet_middle());
            var body = cell.sprite(px[0] - 24, px[1] - 46, 0, arm_band.cell, arm_band.cell);
            if (fight_form_cyborg.shown(.pipe, player.move, player.gain)) |shown| {
                const beats = shown.body.beats;
                const frame = beats[SheetStrip.beat_at(beats, player.mode_ticks)].frame;
                const strip = shown.body.strips.get(dir);
                body.cell = cell.at(strip.tx + frame * arm_band.cell, strip.ty);
            }
            var sorted = buffers.sorted();
            layer.begin(.{ px[0] - 160, px[1] - 90 });
            draw(&sorted, &layer, &game, body, 0);
            worst = @max(worst, sorted.n);
        }
        most = @max(most, worst);
    };
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
}
