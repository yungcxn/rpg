//! Shepherd's Reach drawn: the light of its blows, the flock that comes through

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Cutout = @import("../../art/weapon/Cutout.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const reach_beats = @import("../../art/weapon/reach/beats.zig");
const herdpole = @import("../../art/weapon/reach/herdpole.zig");
const reach_streak = @import("../../art/weapon/reach/streak.zig");
const herd = @import("../../art/weapon/reach/herd.zig");
const fight_weapon_reach = @import("../../fight/weapon/reach.zig");
const Reach = @import("../../system/weapon/Reach.zig");
const Flock = @import("../../system/weapon/Reach/Flock.zig");
const Color = @import("palette").Color;
const fixed = @import("engine:fixed.zig");
const quick = @import("engine:quick.zig");
const layout = @import("engine:shader/layout.zig");
const Layer = @import("Layer.zig");
const FightSeen = @import("Seen.zig");

pub const max_sprites = 6000;

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    const reach = &seen.runs.reach;
    if (reach.streak.live()) flash(sorted, seen, &reach.streak);
    const player = seen.player;
    const rounds = player.mode == .attack and player.move == .charged and
        player.fighter() == .reach;
    if (rounds) round(sorted, seen);
    for (&reach.flock.heaps) |*heap| if (heap.ticks > 0) mound(sorted, seen, heap);
    if (reach.streak.live() and reach.called) torn(sorted, seen, &reach.streak);
    if (reach.flock.waiting.ticks > 0) waiting(sorted, seen, &reach.flock.waiting);
    if (reach.flock.runs()) flock(sorted, seen, &reach.flock);
}

/// his hand holds the pole by rule (in_hand.zig)
pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}

const long = [3][3]f64{ .{ 26, 36, 46 }, .{ 28, 40, 52 }, .{ 38, 52, 70 } };
const wide = [3][3]f64{ .{ 1.8, 2.6, 3.4 }, .{ 1.8, 2.8, 3.8 }, .{ 2.4, 3.6, 4.8 } };
// px from the fist the needle starts at: on the shaft
const needle_from = 6;

noinline fn flash(sorted: *Sorted, seen: FightSeen, one: *const Reach.Streak) void {
    const view: reach_beats.View = .of(one.dir);
    const move = reach_beats.of(one.id, view);
    const now = move.at(move.strikes().from);
    const fist = now.hand(one.dir, .{ 0, 0 });
    const frame = one.ticks / BladeBeat.film_ticks;
    const turn: Cutout.Turn = .of(now.degrees);
    const upright = view != .side;
    const share: f64 = if (upright) herdpole.upright_share else 1;
    var cutout: Cutout = undefined;
    cutout.begin();
    var ahead: f64 = 0;
    switch (one.id) {
        .low, .rising, .long, .run_out => |id| {
            const kind: usize = switch (id) {
                .low => 0,
                .rising => 1,
                .long, .run_out, .heavy, .spring => 2,
            };
            ahead = needle_from;
            const length = long[kind][one.level];
            const belly = wide[kind][one.level];
            reach_streak.needle(&cutout, one.level, now.degrees, length, belly, share, frame);
        },
        .heavy, .spring => {
            const far = herdpole.front[one.level] + 5;
            const narrow: f64 = if (upright) 0.5 else 1;
            const from: f64 = switch (view) {
                .side => -152,
                .down => -100,
                .up => 95,
            };
            const size = if (upright) far * 0.92 else far;
            reach_streak.arc(&cutout, one.level, from, now.degrees, size, narrow, frame);
        },
    }
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    var pen = layer.lit_pen();
    const foot = [2]f64{ @round(one.at[0]), @round(one.at[1]) };
    if (one.dir == .left) pen.mirror = @floatCast(foot[0] - 0.5);
    cutout.stamp(pen, .{
        foot[0] + @round(fist[0] + turn.cos * ahead), foot[1] + @round(fist[1] + turn.sin * ahead),
    });
    const key: f32 = if (view == .up) -2 else 1;
    layer.put(sorted, one.at[1] + key);
}

noinline fn round(sorted: *Sorted, seen: FightSeen) void {
    const player = seen.player;
    const ticks = player.mode_ticks -% reach_beats.Rounds.windup;
    if (ticks >= reach_beats.Rounds.active) return;
    const level = player.gain;
    const far: f64 = @floatFromInt(fight_weapon_reach.round_reach[level]);
    const feet = fixed.px_float(player.feet_middle());
    for ([_]bool{ false, true }) |before| {
        var cutout: Cutout = undefined;
        cutout.begin();
        reach_streak.round(&cutout, level, .of(player.dir), far, ticks, before);
        var layer: Layer = undefined;
        layer.begin(seen.cam);
        var pen = layer.lit_pen();
        const foot = [2]f64{ @round(feet[0]), @round(feet[1]) };
        if (player.dir == .left) pen.mirror = @floatCast(foot[0] - 0.5);
        cutout.stamp(pen, .{ foot[0], foot[1] - 8 });
        layer.put(sorted, feet[1] + @as(f32, if (before) 9 else -9));
    }
}

const frame_ticks = 3;
// px a row of rams is deep: they share a layer
const deep = 8;

// turned up earth: pale on top, its own dark under it, it sinks from its edges
noinline fn mound(sorted: *Sorted, seen: FightSeen, heap: *const Flock.Heap) void {
    const sinking = 30;
    const left = @min(1, @as(f64, @floatFromInt(heap.ticks)) / sinking);
    const size = @trunc(6 * left);
    const at = [2]f64{ @round(heap.at[0]), @round(heap.at[1]) };
    // no two alike: where it lies leans it
    const lean = @trunc((at[0] - 3 * @trunc(at[0] / 3)) - 1);
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    const pen = layer.lit_pen();
    for (0..13) |i| {
        const x = @as(f64, @floatFromInt(i)) - 6;
        if (@abs(x) > size) continue;
        pen.put(at[0] + x, at[1], if (i % 4 == 0) .wine else .rust);
        const side: Color = if (x > lean + 1) .rust else .sand;
        if (@abs(x - lean) < size - 1) pen.put(at[0] + x, at[1] - 1, side);
        if (@abs(x - lean) < size - 4) pen.put(at[0] + x, at[1] - 2, .sand);
    }
    layer.put(sorted, heap.at[1] - lies_under);
}

// a heap lies under every foot that stands beside it
const lies_under = 12;
const ring_frames = 5;

// the bell's tone where it struck: a ring seen on edge round the point, it tears as it widens
noinline fn torn(sorted: *Sorted, seen: FightSeen, one: *const Reach.Streak) void {
    const frame = one.ticks / BladeBeat.film_ticks;
    const falls = switch (one.id) {
        .low, .rising => return,
        .long, .run_out => false,
        .heavy, .spring => true,
    };
    if (frame >= ring_frames) return;
    const grown = @as(f64, @floatFromInt(frame)) * 3.5 + @as(f64, @floatFromInt(one.level)) * 3;
    const thin = 6 + grown * 0.45;
    const tall = 9 + grown;
    // it stands across a thrust, lies on the ground under a fall
    const lies = falls or one.dir == .up or one.dir == .down;
    const size: [2]f64 = if (lies) .{ tall * 1.3, thin } else .{ thin, tall };
    const far: f64 = @floatFromInt(fight_weapon_reach.round_reach[one.level] - 4);
    const way = one.dir.way();
    const middle = [2]f64{
        @round(one.at[0] + @as(f64, @floatFromInt(way[0])) * far),
        @round(one.at[1] + @as(f64, @floatFromInt(way[1])) * far - @as(f64, if (falls) 1 else 8)),
    };
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    const pen = layer.lit_pen();
    const steps = 112;
    for (0..steps) |i| {
        // five tears, wider each frame
        if (i * 5 % steps < frame * 22) continue;
        const turn = @as(f32, @floatFromInt(i)) * (std.math.tau / @as(f32, steps));
        const out = [2]f64{ quick.cos(turn), quick.sin(turn) };
        pen.put(@round(middle[0] + out[0] * size[0]), @round(middle[1] + out[1] * size[1]), .blue);
        if (frame > 2) continue;
        pen.put(
            @round(middle[0] + out[0] * (size[0] - 1)),
            @round(middle[1] + out[1] * (size[1] - 1)),
            if (out[1] < 0.3) .snow else .sky,
        );
    }
    // over whom it rang on, a fall's lies under him
    layer.put(sorted, one.at[1] + @as(f32, if (falls) -2 else 16));
}

// they stand still in the dust, only the faces of them
noinline fn waiting(sorted: *Sorted, seen: FightSeen, of: *const Flock.Waiting) void {
    const view = view_of(of.way, false);
    for (0..of.count) |i| {
        const spot = of.spot(@intCast(i));
        var layer: Layer = undefined;
        layer.begin(seen.cam);
        const at = [2]f64{ @round(spot[0]), @round(spot[1]) };
        const phase = i * 5 % herd.frames;
        const left = of.way == .left;
        herd.draw(layer.lit_pen(), eyes_of(&layer), at, view, phase, left, of.there(), 0);
        layer.put(sorted, spot[1]);
    }
}

fn eyes_of(layer: *Layer) Layer.Pen {
    return layer.pen().in_light(&.{ .sand, .orange });
}

fn view_of(way: SheetStrip.Dir, ewe: bool) herd.View {
    return switch (way) {
        .right, .left => if (ewe) .ewe else .ram,
        .up => .going,
        .down => .coming,
    };
}

// rams whose feet stand in one row of the land are painted in one layer, the nearer over
noinline fn flock(sorted: *Sorted, seen: FightSeen, of: *const Flock) void {
    var order: [Flock.most]u8 = undefined;
    var count: usize = 0;
    for (&of.rams, 0..) |*ram, i| if (ram.state == .runs or ram.state == .breaks) {
        const off = [2]f32{ ram.at[0] - seen.cam[0], ram.at[1] - seen.cam[1] };
        if (off[0] < -20 or off[0] > 340 or off[1] < -4 or off[1] > 210) continue;
        order[count] = @intCast(i);
        count += 1;
    };
    std.sort.insertion(u8, order[0..count], of, nearer);
    var layer: Layer = undefined;
    var from: usize = 0;
    while (from < count) {
        layer.begin(seen.cam);
        const top = of.rams[order[from]].at[1];
        var to = from;
        while (to < count and of.rams[order[to]].at[1] < top + deep) : (to += 1) {
            paint(&layer, &of.rams[order[to]]);
        }
        layer.put(sorted, of.rams[order[to - 1]].at[1]);
        from = to;
    }
}

fn nearer(of: *const Flock, a: u8, b: u8) bool {
    return of.rams[a].at[1] < of.rams[b].at[1];
}

fn paint(layer: *Layer, ram: *const Flock.Ram) void {
    const pen = layer.lit_pen();
    const view = view_of(ram.way, ram.ewe);
    const there = @as(f64, @floatFromInt(ram.age)) / Flock.born;
    const gone = @as(f64, @floatFromInt(ram.gone)) / Flock.breaks;
    const at = [2]f64{ @round(ram.at[0]), @round(ram.at[1]) };
    for (0..19) |i| {
        const x = @as(f64, @floatFromInt(i)) - 9;
        if (there >= 1 and gone <= 0) pen.shade(at[0] + x, at[1] + 1);
    }
    // stretched out as long as it is in the air
    const frame = if (ram.air > 0) stretched else (ram.age / frame_ticks + ram.phase) % herd.frames;
    const risen = [2]f64{ at[0], at[1] - @round(height(ram.air)) };
    herd.draw(pen, eyes_of(layer), risen, view, frame, ram.way == .left, there, gone);
}

const stretched = 0;
// px a leap carries it up
const leap_high = 11;

fn height(air: u8) f64 {
    const share = @as(f64, @floatFromInt(air)) / Flock.leap;
    return leap_high * 4 * share * (1 - share);
}

test "reach: the widest flock in the view fits its sprites" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const fight = @import("../fight.zig");
    var game = Game.init_plain();
    game.player.weapon = .reach;
    game.skilltree.set_blade_level(.reach, 3);
    const flock_now = &game.runs.reach.flock;
    for (0..3) |_| flock_now.call(game.make_scene(), .held, 2, 1);
    for (0..44) |_| game.step(.empty);
    var running: usize = 0;
    for (&flock_now.rams) |*ram| running += @intFromBool(ram.state == .runs);
    try t.expect(running > 20);
    const feet = fixed.px_float(game.player.feet_middle());
    const seen = fight.seen(&game, .{ feet[0] - 160, feet[1] - 90 }, .{ 320, 180 });
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var sorted = buffers.sorted();
    add(&sorted, seen);
    try t.expect(sorted.n > 500 and sorted.n < max_sprites * 3 / 4);
}
