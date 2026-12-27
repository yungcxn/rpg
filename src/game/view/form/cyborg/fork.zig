//! the cyborg's fork as drawn on the world: fork and pitch, string, pattern, foes taken apart

const std = @import("std");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Fork = @import("../../../system/weapon/Fork.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const art_mob_crab = @import("../../../art/mob/crab.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const fork_brass = @import("../../../art/form/cyborg/fork/brass.zig");
const overtone = @import("../../../art/form/cyborg/fork/overtone.zig");
const parted = @import("../../../art/form/cyborg/fork/parted.zig");
const sand_figure = @import("../../../art/form/cyborg/fork/sand_figure.zig");
const hands_fork = @import("../../../art/form/cyborg/hands/fork.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_cyborg_fork = @import("../../../fight/form/cyborg/fork.zig");
const view_mob = @import("../../mob.zig");
const blink = @import("../../blink.zig");
const at_rest = @import("at_rest.zig");
const hand_grip = @import("hand_grip.zig");

/// the most sprites a frame; the pattern of three waves is the most of it
pub const max_sprites = 900;

const over_body = 0.02;
// over the foes it strikes
const over_foes = 14;
const sheet_px = layout.tile_px;

// the pattern of one, two and three waves: always finer
const modes = [_][2]f64{ .{ 1, 2 }, .{ 2, 3 }, .{ 3, 5 } };

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const fork = &game.runs.fork;
    if (!fork.awake) return;
    const from = sorted.n;
    const cam: [2]f32 = .{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) };
    const player = &game.player;
    const level: usize = @min(player.gain + 1, 3);
    if (player.in_hand() == .fork and !blink.off(game)) {
        const tip = he(layer, game, body, level);
        layer.put(sorted, if (player.dir == .up) feet_key - over_body else feet_key + over_body);
        layer.begin(cam);
        if (tip) |at| string(layer, game, at, level);
    }
    for (0..game.mobs.n) |i| if (fork.ringing(i) > 0 and game.mobs.alive(i)) {
        outline(layer, view_mob.sprite(game, i), level, game.tick);
    };
    if (fork.runners.live) run_down(layer, game, level);
    for (&fork.torn) |*torn| if (torn.live) taken_apart(layer, game, torn);
    for (&fork.marks) |*mark| if (mark.kind != .none) struck(layer, mark, game.tick);
    layer.put(sorted, feet_key + over_foes);
    // last: past the budget the pattern gives way, its rows nearest the viewer first; a row
    // burst without one loses its last rows
    layer.begin(cam);
    if (fork.pattern.state != .none) {
        ground(layer, game);
        const top = Fork.radii[fork.pattern.level - 1][1];
        layer.put(sorted, fixed.float_of(fork.pattern.at[1]) - @as(f32, @floatFromInt(top)) - 8);
    }
    sorted.n = @min(sorted.n, from + max_sprites);
}

/// a foe in parts is not drawn whole; one the tone is in shivers
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const fork = &game.runs.fork;
    if (!fork.awake) return;
    for (&fork.torn) |*torn| {
        const gone = torn.live and torn.mob == i and !game.mobs.alive(i);
        if (gone and game.tick -% torn.tick < Fork.torn_ticks) sprite.y -= off_view;
    }
    if (game.mobs.alive(i) and fork.ringing(i) > 0.5) {
        sprite.x += if (game.tick / Fork.tick_frames % 2 == 0) 1 else -1;
    }
}
const off_view = 4096;

const Hold = struct { hand: [2]f64, degrees: f64 };

// he is drawn as if he faced right, a pen turned over for left
fn he(layer: *Layer, game: *const Game, body: layout.Sprite, level: usize) ?[2]f64 {
    const player = &game.player;
    const fork = &game.runs.fork;
    const feet = hand_grip.feet_of(body);
    var pen = layer.pen();
    const left = player.dir == .left;
    const dir: SheetStrip.Dir = if (left) .right else player.dir;
    const middle = if (grip(body, dir) == null) standing(body)[0] else feet[0];
    if (left) pen.mirror = middle - 0.5;
    const now = frame_age(game.tick, fork.tone.changed);
    const pitch: overtone.Pitch = .{
        .waves = fork.tone.waves,
        .age = now,
        .fell = fork.tone.from -| fork.tone.waves,
        .rose = fork.tone.waves > fork.tone.from,
    };
    const fights = player.mode == .attack;
    if (!fights and fork.tone.waves == 0 and now > closes) return null;
    const hold = grip(body, dir) orelse stands_low(standing(body), dir);
    const spec = player.spec();
    const out = player.mode_ticks -| spec.windup;
    const strikes = fights and swings(player.move) and player.mode_ticks >= spec.windup;
    const age: usize = out / Fork.tick_frames;
    if (strikes and age < 5) {
        const first = grip(shown(body, if (out < spec.active) 1 else 2), dir) orelse hold;
        const struck_at = grip(shown(body, if (out < spec.active) 0 else 1), dir) orelse hold;
        fork_brass.smear(pen, held(first), held(struck_at), age, .{
            .level = level,
            .step = 0.012,
            .ground = if (dir == .right) feet[1] else feet[1] + 24,
        });
    }
    const silent = fork.tone.waves == 0 and !fights;
    var brass = pen;
    if (at_rest.flashes(body)) brass.remap = &at_rest.white;
    fork_brass.fork(brass, hold.hand, hold.degrees, .{
        .swing = if (strikes) fork_brass.rung(age, &.{0}) else 0,
        .grown = if (silent) 1 - overtone.part(now, 0, closes) else 1,
        .hot = strikes and age < 2,
        .floor = if (dir == .right) feet[1] + 3 else feet[1] + 24,
        .level = level,
    });
    if (fights and dir != .up) hand_grip.close(pen, player, body, hold.hand);
    const tip = fork_brass.tip(hold.hand, hold.degrees);
    const grounded = fork.pattern.state == .open;
    if (grounded) {
        const since = game.tick -% fork.pattern.began;
        const waves: f64 = @floatFromInt(fork.pattern.waves);
        const eaten = @min(waves, cyborg_ink.float(since) / Fork.sink_ticks);
        const sways = 9 * trig.cos(cyborg_ink.float(game.tick / 2 % 512) * 1.25);
        if (eaten < waves) overtone.waves(pen, .{
            .at = .{ tip[0] + 1, @min(tip[1], feet[1] + 8) },
            .degrees = -100 + sways,
            .out = 1,
        }, .{ .level = level, .n = waves, .eaten = eaten * overtone.eyed });
        return null;
    }
    if (pitch.fell > 0 and !fights) {
        overtone.fallen(pen, hold.hand, hold.degrees, level, pitch, feet[1]);
    }
    const strung = fork.line.live and fork.line.n > 0;
    if (!strung and !(strikes and age < 3)) {
        const beat = game.tick / Fork.tick_frames % 512;
        overtone.hum(pen, .{ .at = hold.hand, .degrees = hold.degrees }, beat, level, pitch);
    }
    overtone.rise(pen, tip, hold.degrees, pitch, level);
    return .{ if (left) 2 * middle - 1 - tip[0] else tip[0], tip[1] };
}
// frames the silent fork takes to fold into the arm
const closes = 6;

fn swings(move: combat.Move) bool {
    const blows = [_]combat.Move{
        .light1,
        .light2,
        .light3,
        fight_form_cyborg_fork.breaks,
        fight_form_cyborg_fork.stamps,
    };
    return std.mem.findScalar(combat.Move, &blows, move) != null;
}

fn held(hold: Hold) fork_brass.Held {
    return .{
        .hand = hold.hand,
        .degrees = hold.degrees,
        .tip = fork_brass.tip(hold.hand, hold.degrees),
    };
}

// the frame `back` cells before the one shown
fn shown(body: layout.Sprite, back: u8) layout.Sprite {
    var out = body;
    var cell: layout.Cell = @bitCast(body.cell);
    cell.tx -= back * arm_band.cell;
    out.cell = @bitCast(cell);
    return out;
}

// the group marks its "wrist" ahead of the fist: the line between is the fork's own
fn grip(body: layout.Sprite, dir: SheetStrip.Dir) ?Hold {
    const fist = hand_grip.at(.fork, &hands_fork.hands, .fist, body, dir) orelse return null;
    const wrist = hand_grip.at(.fork, &hands_fork.hands, .wrist, body, dir).?;
    const along = [2]f64{ wrist[0] - fist[0], wrist[1] - fist[1] };
    if (@abs(along[0]) + @abs(along[1]) < 2) {
        return .{ .hand = fist, .degrees = hand_grip.turned(dir, 0) };
    }
    return .{ .hand = fist, .degrees = std.math.radiansToDegrees(trig.atan2(along[1], along[0])) };
}

// his own cells are narrower than an arm's: his feet are the middle of their lower edge
fn standing(body: layout.Sprite) [2]f64 {
    const size: layout.Size = @bitCast(body.size);
    const half: f64 = @floatFromInt(@as(u32, size.w) * sheet_px / 2);
    const high: f64 = @floatFromInt(@as(u32, size.h) * sheet_px);
    return .{ @round(body.x) + half, @round(body.y) + high - 2 };
}

// between the blows he stands and walks as ever, the open fork low before him
fn stands_low(feet: [2]f64, dir: SheetStrip.Dir) Hold {
    return switch (dir) {
        .right, .left => .{ .hand = .{ feet[0] + 5, feet[1] - 9 }, .degrees = -28 },
        .down => .{ .hand = .{ feet[0] - 6, feet[1] - 8 }, .degrees = 62 },
        .up => .{ .hand = .{ feet[0] + 6, feet[1] - 10 }, .degrees = -62 },
    };
}

fn frame_age(tick: u32, since: u32) usize {
    return (tick -% since) / Fork.tick_frames;
}

fn px_of(at: @Vector(2, i32)) [2]f64 {
    return .{ @round(fixed.float_of(at[0])), @round(fixed.float_of(at[1])) };
}

fn string(layer: *Layer, game: *const Game, tip: [2]f64, level: usize) void {
    const line = &game.runs.fork.line;
    if (!line.live or line.n == 0) return;
    const age = frame_age(game.tick, line.since);
    const tone = &game.runs.fork.tone;
    var from = tip;
    for (line.foes[0..line.n], 0..) |i, k| {
        const to = px_of(game.mobs.middle(i));
        const waves: f64 = @floatFromInt(tone.waves);
        overtone.wave(layer.pen(), from, to, game.tick / Fork.tick_frames % 512, .{
            .level = level,
            .bellies = @max(1, waves),
            .tall = 4.5 + waves * 0.8,
            .grown = ease.out(.cubic, overtone.part(age, k * 4, k * 4 + 6)),
            .lit = tone.waves > tone.from and frame_age(game.tick, tone.changed) < 2,
        });
        from = to;
    }
}

// the plucked waves on their way, one behind the other, each to its own foe
fn run_down(layer: *Layer, game: *const Game, level: usize) void {
    const runners = &game.runs.fork.runners;
    const age = game.tick -% runners.began;
    const from = px_of(runners.from);
    for (runners.foes[0..runners.n], 0..) |i, k| {
        const lands = Fork.pass_at(k);
        if (age >= lands) continue;
        const to = px_of(game.mobs.middle(i));
        const u = cyborg_ink.float(age) / cyborg_ink.float(lands);
        const at = cyborg_ink.mix(from, to, u);
        overtone.wave(layer.pen(), at, to, game.tick / Fork.tick_frames % 512, .{
            .level = level,
            .bellies = 1,
            .tall = 1.5,
        });
        overtone.runner(layer.pen(), at, age / Fork.tick_frames);
    }
}

fn ground(layer: *Layer, game: *const Game) void {
    const tick = game.tick;
    const pattern = &game.runs.fork.pattern;
    const pen = layer.pen();
    const at = px_of(pattern.at);
    const last: usize = Fork.taken(pattern, tick) - 1;
    const age = frame_age(tick, pattern.began + @as(u32, @intCast(last)) * Fork.sink_ticks);
    const full = Fork.radii[pattern.level - 1];
    const top = Fork.shares[pattern.waves - 1];
    const far = Fork.shares[last] / top;
    const before = if (last > 0) Fork.shares[last - 1] / top else 0;
    const front = far * ease.out(.cubic, overtone.part(age + 1, 0, 6));
    const thrown = pattern.state == .thrown;
    const let = if (thrown) frame_age(tick, pattern.lets) else 0;
    const teeth = pattern.level == 3 and pattern.waves == Fork.waves_most;
    const stood = frame_age(tick, pattern.began);
    // the lines under who stands on it light up, the first few are enough
    var under: [6]f64 = undefined;
    var n: usize = 0;
    if (!thrown) for (0..game.mobs.n) |i| {
        const foot = [2]i32{ game.mobs.middle(i)[0], game.mobs.foot_y(i) };
        const x = @round(fixed.float_of(foot[0]));
        const off_x = @abs(x - at[0]) / @as(f64, @floatFromInt(full[0]));
        const off_y = @abs(fixed.float_of(foot[1]) - at[1]) / @as(f64, @floatFromInt(full[1]));
        if (n == under.len or !game.mobs.alive(i)) continue;
        if (off_x > 1 or off_y > 1) continue;
        under[n] = x;
        n += 1;
    };
    const how: sand_figure.Figure = .{
        .under = under[0..n],
        .level = pattern.level,
        .mode = modes[last],
        .before = if (last > 0) modes[last - 1] else null,
        .front = if (age + 1 < 6) front else 1,
        .grown = @max(before, front),
        .gone = if (thrown) overtone.part(let, 2, 14) else 0,
        .hot = thrown and let < 3,
        .rx = @as(f64, @floatFromInt(full[0])) * top,
        .ry = @as(f64, @floatFromInt(full[1])) * top,
        .dark = teeth and stood > Fork.teeth_ticks / 2 and !(thrown and let < 3),
        .raised = if (!teeth) 0 else raised(if (thrown) let else null, stood),
        .sparse = true,
    };
    sand_figure.figure(pen, at, tick / Fork.tick_frames, how);
    if (pattern.level == 2) {
        sand_figure.wall(pen, at, tick / Fork.tick_frames, how, false);
        sand_figure.wall(pen, at, tick / Fork.tick_frames, how, true);
    }
    if (how.raised > 0) sand_figure.needles(pen, at, how);
}

// px the teeth stand: low while he holds, up as he lets go
fn raised(let: ?usize, stood: usize) f64 {
    const age = let orelse {
        const from = Fork.teeth_ticks / Fork.tick_frames;
        return 7 * overtone.part(stood, from, from + 4);
    };
    return 16 * (1 - overtone.part(age, 4, 28));
}

fn struck(layer: *Layer, mark: *const Fork.Mark, tick: u32) void {
    const age = frame_age(tick, mark.tick);
    if (age * Fork.tick_frames >= Fork.mark_ticks) return;
    const pen = layer.pen();
    const at = px_of(mark.at);
    const floor = @round(fixed.float_of(mark.ground));
    if (mark.kind == .dull) return sand_figure.thud(pen, .{ at[0], floor }, age, floor);
    const up = mark.kind == .up;
    // at level 3 they grow out of a torn foe themselves
    const stones = mark.kind == .tear and mark.level == 3;
    overtone.clang(pen, if (up) .{ at[0], floor } else at, age, 2, .{
        .level = mark.level,
        .size = @floatFromInt(mark.size),
        .aim = if (up) -90 else @floatFromInt(mark.aim),
        .spikes = !up and !stones,
        .chips = !stones,
        .ground = floor,
    });
    if (mark.kind == .plate) parted.plate(pen, at, age, 21, floor);
}

// a foe's own px on the sheet, 0, 0 its middle on the ground
const Source = struct {
    cell: layout.Cell,
    w: i32,
    h: i32,
    feet: [2]i32,

    pub fn at(source: Source, x: i32, y: i32) u8 {
        const across = x + @divTrunc(source.w, 2) + source.feet[0];
        const down = y + source.h - source.feet[1];
        if (across < 0 or across >= source.w or down < 0 or down >= source.h) return 0;
        const column = if (source.cell.flip) source.w - 1 - across else across;
        return base_sheet.pixel(
            @as(usize, source.cell.tx) * sheet_px + @as(usize, @intCast(column)),
            @as(usize, source.cell.ty) * sheet_px + @as(usize, @intCast(down)),
        );
    }

    // `feet` px right of its middle and over its lower edge
    fn of(sprite: layout.Sprite, feet: [2]i32) Source {
        const size: layout.Size = @bitCast(sprite.size);
        const w: i32 = size.w;
        const h: i32 = size.h;
        return .{
            .cell = @bitCast(sprite.cell),
            .w = w * sheet_px,
            .h = h * sheet_px,
            .feet = feet,
        };
    }
};

fn taken_apart(layer: *Layer, game: *const Game, torn: *const Fork.Torn) void {
    const age = frame_age(game.tick, torn.tick);
    if (age * Fork.tick_frames >= Fork.torn_ticks) return;
    var sprite = view_mob.sprite(game, torn.mob);
    if (game.mobs.kind[torn.mob] == .crab) {
        const strip = art_mob_crab.hurt.get(.right);
        var cell: layout.Cell = @bitCast(sprite.cell);
        cell.tx = strip.tx;
        cell.ty = strip.ty;
        cell.flip = strip.flip;
        sprite.cell = @bitCast(cell);
    }
    const size: layout.Size = @bitCast(sprite.size);
    const feet = [2]i32{ size.feet_x, size.feet_up };
    parted.apart(layer.pen(), Source.of(sprite, feet), px_of(torn.foot), age, .{
        .level = torn.level,
        .hang = torn.hang,
        .at = if (torn.to) |to| px_of(to) else null,
    });
}

// the foe stands between two outlines of itself, the level's light in turn on either side
fn outline(layer: *Layer, sprite: layout.Sprite, level: usize, tick: u32) void {
    const source = Source.of(sprite, .{ 0, 0 });
    const voice = overtone.voices[level - 1];
    const pen = layer.pen();
    const way: usize = tick / Fork.tick_frames % 2;
    const half = @divTrunc(source.w, 2);
    const middle = @round(sprite.x) + @as(f32, @floatFromInt(half));
    const floor = @round(sprite.y) + @as(f32, @floatFromInt(source.h));
    var y = -source.h;
    while (y < 0) : (y += 1) {
        var first = -half;
        while (first < half and source.at(first, y) == 0) first += 1;
        if (first == half) continue;
        var last = half - 1;
        while (source.at(last, y) == 0) last -= 1;
        for ([_]i32{ first - 2, last + 1 }, 0..) |from, side| for (0..2) |k| {
            const x = middle + @as(f64, @floatFromInt(from)) + cyborg_ink.float(k);
            const row = floor + @as(f64, @floatFromInt(y));
            const light = if (side == way) voice.light else voice.rim;
            if (pen.kept(x, row, 0.6)) pen.put(x, row, light);
        };
    }
}

test "fork: light, string and heavy, every level and facing, stay within the sprites" {
    const t = std.testing;
    const player_look = @import("../../../player/look.zig");
    const test_util = @import("../../../system/test_util.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites * 3, 0) = .{};
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| for (0..3) |scene| {
        var game: Game = Game.init();
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.fork, @intCast(level));
        game.player.arms.held = .fork;
        const at = test_util.mob_target(&game, 24);
        const px = fixed.px(at) - @as(@Vector(2, i32), .{ 24, 0 });
        const way = dir.way();
        var homes: [3][2]i32 = undefined;
        for (&homes, 1..) |*home, k| {
            home.* = px + way * @as(@Vector(2, i32), @splat(@intCast(k * 22)));
        }
        test_util.arena(&game, &homes, &@as([3]@TypeOf(game.mobs.kind[0]), @splat(.crab)));
        game.player.dir = dir;
        game.step(.empty);
        game.runs.fork.awake = true;
        game.runs.fork.tone.waves = Fork.waves_most;
        for (0..130) |tick| {
            const holds = tick < ([3]usize{ 1, 60, 80 })[scene];
            const key: @import("../../../input/control.zig").Action =
                if (scene == 2) .heavy else .attack;
            game.step(if (holds) .initOne(key) else .empty);
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            add(&sorted, &layer, &game, body, cull.bottom(body));
            most = @max(most, sorted.n);
        }
    };
    // under it, not at it: nothing of him was cut
    try t.expect(most < max_sprites and most * 2 > max_sprites);
}
