//! a set played from tables: his beats with the umbrella's state, the foes' blows, the effects

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const cane = @import("cane.zig");
const claws = @import("claws.zig");
const gusts = @import("gusts.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
pub const frames = cyborg_ideas.frames;

pub const When = claws.When;
pub const Blow = claws.Blow;
pub const Foe = claws.Foe;

/// a pose held, and what the umbrella comes to in it (null: as it was)
pub const Beat = struct {
    f: u8 = 0,
    // of another strip than the set's
    move: ?[]const u8 = null,
    hold: u8,
    go: f64 = 0,
    out: ?ease.Curve = .cubic,
    tag: []const u8 = "",
    lift: ?f64 = null,
    falls: bool = false,
    aim: ?f64 = null,
    // the cane goes round in even steps all through the beat, never at once
    swings: bool = false,
    // a strike: its front of air shows the way the cane took
    snaps: bool = false,
    open: ?f64 = null,
    // turns of the cloth in a frame
    spin: ?f64 = null,
    full: ?f64 = null,
    mood: cane.Mood = .easy,
    idle: bool = false,
    // the point is in what he stands on: a shell, the earth
    sunk: bool = false,
    // he falls on a shell: the point goes no deeper than it
    shell: bool = false,
    // a claw hit him
    struck: bool = false,
    // the cane goes round behind his back
    behind: bool = false,
    // he looks back the way he came
    flip: bool = false,
    // its travel is stretched so that he stands off the foe as `onto` of a later beat says
    flex: bool = false,
    onto: ?struct { usize, f64 } = null,
};

pub fn idle(hold: u8) Beat {
    return .{ .f = 0, .hold = hold, .idle = true, .spin = 0, .open = 0, .lift = 0, .full = 0 };
}

pub const Spot = union(enum) { x: [2]f64, foe: struct { usize, f64, f64 }, tip, feet: f64 };

pub const Shape = union(enum) {
    needle: f64,
    burst: struct { f64, []const kit.Color },
    clods: kit.Clods,
    sparks: kit.Sparks,
    dust: f64,
    flower: cane.Flower,
    // a drop thrown at a foe: frames on the way, height of its arc, size
    drop: struct { usize, usize, f64, f64 },
    // a drop let fall on a foe, frames on the way
    rain: struct { usize, usize },
    shove: f64,
    gust: gusts.Gust,
    kick: usize,
};

pub const Fx = struct { at: When, on: Spot = .tip, what: Shape, behind: bool = false };

pub const Gain = struct { When, i8 };

pub const Set = struct {
    move: []const u8,
    start: f64,
    beats: []const Beat,
    foes: []const Foe,
    fx: []const Fx,
    // spent drops: every blow on the cloth adds one by itself
    drops: []const Gain = &.{},
    level: usize = 1,
    // the share of its ribs the cloth has given away
    gone: ?*const fn (Play, usize) f64 = null,
    // drawn by the set itself: behind the foes, over all
    under: ?*const fn (Play, Canvas, usize) anyerror!void = null,
    over: ?*const fn (Play, Canvas, usize) anyerror!void = null,
    foe_at: ?*const fn (Play, usize, usize) ?claws.Mob = null,
    // the cloth keeps the light of a blow
    keeps: bool = false,
};

pub const State = struct {
    pose: kit.Pose,
    lift: f64,
    look: cane.Look,
    shown: bool,
    beat: usize,
};

pub const Play = struct {
    set: Set,
    cast: kit.Cast,
    layer: Canvas,
    states: []const State,
    field: claws.Field,

    pub fn when(play: Play, at: When) usize {
        return play.field.when(at);
    }

    fn taut_at(play: Play, at: When) bool {
        return play.states[play.when(at)].look.mood == .taut;
    }

    pub fn age(play: Play, t: usize, at: When) ?usize {
        return since(t, play.when(at));
    }

    pub fn foe(play: Play, index: usize, t: usize) claws.Mob {
        const set = play.set;
        if (set.foe_at) |at| if (at(play, index, t)) |mob| return mob;
        return claws.mob(set.foes[index], play.field, t);
    }

    fn spot(play: Play, on: Spot, t: usize) [2]f64 {
        const state = play.states[@min(t, frames - 1)];
        return switch (on) {
            .x => |p| p,
            .foe => |f| at: {
                const mob = play.foe(f[0], t);
                break :at .{ mob.x + f[1], ground + mob.down - mob.lift + f[2] };
            },
            .tip => cane.tip(state.look),
            .feet => |off| .{ state.pose.x + off, ground - state.lift },
        };
    }

    fn effect(play: Play, c: Canvas, fx: Fx, t: usize) void {
        const born = play.when(fx.at);
        const now = since(t, born) orelse return;
        const layer = play.layer;
        const at = play.spot(fx.on, born);
        const seed = born * 7 + 3;
        const level = play.set.level;
        switch (fx.what) {
            .needle => |size| {
                const look = play.states[t].look;
                const end = cane.tip(look);
                const way: f64 = if (end[0] < look.at[0]) -1 else 1;
                cane.needle(c, layer, .{ look.at[0] + 3 * way, end[1] }, .{
                    .long = (end[0] - look.at[0]) * way - 3,
                    .way = way,
                    .age = now,
                    .size = size,
                    .level = level,
                });
            },
            .burst => |b| cane.pop(c, layer, at, now, seed, b[0], b[1], level),
            .clods => |how| kit.clods(c, at, now, seed, how),
            .sparks => |how| kit.sparks(c, at, now, seed, how),
            .dust => |far| for (0..4) |k| {
                const way: f64 = if (k % 2 == 0) 1 else -1;
                const slide = far * (0.4 + 0.6 * ease.out(.cubic, float(now) / 14));
                const x = at[0] + way * (slide + 4 * float(k / 2));
                kit.puff(c, x, ground - 2, 3.1, now + k, 19, k + seed);
            },
            .flower => |how| {
                var grown = how;
                grown.level = level;
                cane.flower(c, layer, at[0], now, grown);
            },
            .drop => |d| {
                if (now >= d[1]) return;
                const goal = play.foe(d[0], born + d[1]);
                const high = if (d[2] == 0) at[1] else ground + goal.down - 10 - goal.lift;
                const end = [2]f64{ goal.x - 4, high };
                const p = arc(at, end, d[2], float(now) / float(d[1]));
                const q = arc(at, end, d[2], float(now + 1) / float(d[1]));
                const aim = std.math.radiansToDegrees(std.math.atan2(q[1] - p[1], q[0] - p[0]));
                cane.bolt(c, layer, p, aim, now, d[3], level);
            },
            .rain => |r| {
                if (now >= r[1]) return;
                const goal = play.foe(r[0], born + r[1]);
                const u = float(now + 1) / float(r[1]);
                const down = ground + goal.down - 12 - at[1];
                const p = [2]f64{ at[0] + (goal.x - at[0]) * u, at[1] + down * u * u };
                cane.raindrop(c, layer, p, 2 + 5 * u, level);
            },
            .shove => |size| gusts.shove(c, layer, at, now, size),
            .gust => |how| {
                var grown = how;
                grown.level = level;
                gusts.gust(c, layer, at, now, grown);
            },
            .kick => |count| gusts.kick(c, layer, at, now, count, level),
        }
    }
};

fn arc(a: [2]f64, b: [2]f64, high: f64, u: f64) [2]f64 {
    const p = kit.mix(a, b, u);
    return .{ p[0], p[1] - high * @sin(u * std.math.pi) };
}

fn states_of(cast: kit.Cast, set: Set) ![]State {
    const out = try cast.env.arena.alloc(State, frames);
    var x = set.start;
    var was: struct { lift: f64 = 0, aim: f64 = -58, open: f64 = 0, full: f64 = 0 } = .{};
    var turn: f64 = 0;
    var spin: f64 = 0;
    var t: usize = 0;
    var shown_for: usize = 0;
    const last = set.beats.len - 1;
    for (set.beats, 0..) |beat, index| {
        const lift = beat.lift orelse was.lift;
        const aim = beat.aim orelse was.aim;
        const open = beat.open orelse was.open;
        const full = beat.full orelse was.full;
        // it grows out of his hand where he wants it
        if (index > 0 and set.beats[index - 1].idle) was.aim = aim;
        const old_spin = spin;
        spin = beat.spin orelse if (open > 0.5) 0.03 else 0;
        const hold: usize = if (index == last) frames - t else beat.hold;
        const swing = @max(1, @abs(aim - was.aim));
        const most = @max(swing / float(hold), if (beat.snaps) @as(f64, 40) else 25);
        for (0..hold) |now| {
            const part = float(now + 1) / float(hold);
            const go = beat.go * if (beat.out) |curve| ease.out(curve, part) else part;
            const quick = ease.out(.cubic, @min(1, float(now + 1) / float(@min(hold, 5))));
            const jerk = @min(1, float(now + 1) / if (beat.mood == .taut) @as(f64, 2) else 3);
            const over: f64 = if (open > was.open + 0.3 and now == 3) 0.14 else 0;
            const rise = rise: {
                if (beat.falls) break :rise part * part;
                if (lift < was.lift) break :rise @sin(part * std.math.pi / 2);
                break :rise ease.out(.cubic, part);
            };
            turn += old_spin + (spin - old_spin) * @min(1, float(now) / 6);
            const sway = if (lift > 0 and lift == was.lift) @sin(float(t) * 0.45) * 1.2 else 0;
            const swung = if (beat.swings) part else @min(quick, float(now + 1) * most / swing);
            const pose: kit.Pose = .{
                .move = if (beat.idle) "idle" else beat.move orelse set.move,
                .frame = if (beat.idle) @intCast(now / 12 % 2) else beat.f,
                .x = @round(x + go),
                .key = index,
                .age = now,
            };
            const high = @round(was.lift + (lift - was.lift) * rise + sway);
            shown_for = if (beat.idle) 0 else shown_for + 1;
            const next_idle = index < last and set.beats[index + 1].idle;
            const leaving = if (next_idle) @min(1, float(hold - now) / 5) else 1;
            out[t] = .{
                .pose = pose,
                .lift = high,
                .shown = !beat.idle,
                .beat = index,
                .look = .{
                    .at = kit.hand_of(cast, pose, .{ .lift = high, .flip = beat.flip }),
                    .aim = if (beat.falls and now > 0) aim else was.aim + (aim - was.aim) * swung,
                    .open = @max(0, was.open + (open - was.open) * jerk + over),
                    .full = was.full + (full - was.full) * part,
                    .turn = turn,
                    .mood = beat.mood,
                    .level = set.level,
                    .grown = @min(leaving, @min(1, float(shown_for) / 5)),
                    .saw = spin > 0.3 and open > 0.5,
                    .sunk = depth: {
                        if (beat.shell) break :depth ground - lift - 2;
                        break :depth if (beat.sunk) ground - high - 1 else null;
                    },
                },
            };
            t += 1;
            if (t == frames) return out;
        }
        x += beat.go;
        was = .{ .lift = lift, .aim = aim, .open = open, .full = full };
    }
    return out;
}

const jolt_for = 7;

pub fn play_set(cast: kit.Cast, out: []Canvas, set: Set) !void {
    var placed = set;
    const beats = try cast.env.arena.dupe(Beat, set.beats);
    placed.beats = beats;
    var born: usize = 0;
    for (set.beats, 0..) |beat, index| {
        defer born += beat.hold;
        const onto = beat.onto orelse continue;
        const play = try acted(cast, placed);
        const off = play.foe(onto[0], born).x + onto[1] - play.states[born - 1].pose.x;
        var first = index;
        while (first > 0 and !beats[first - 1].flex) first -= 1;
        const last = first;
        var held: f64 = 0;
        while (first > 0 and beats[first - 1].flex) : (first -= 1) {
            held += float(beats[first - 1].hold);
        }
        for (beats[first..last]) |*step| step.go += off * float(step.hold) / held;
    }
    const play = try acted(cast, placed);
    for (out, play.states, 0..) |c, state, t| {
        try frame(play, c, state, t);
    }
}

fn acted(cast: kit.Cast, set: Set) !Play {
    const arena = cast.env.arena;
    const states = try states_of(cast, set);
    const tags = try arena.alloc(claws.Tag, set.beats.len);
    var starts: usize = 0;
    for (tags, set.beats) |*tag, beat| {
        tag.* = .{ .name = if (beat.tag.len > 0) beat.tag else "-", .at = starts };
        starts += beat.hold;
    }
    const cloth = try arena.alloc(f64, frames);
    const chest = try arena.alloc(f64, frames);
    for (cloth, chest, states) |*front, *near, state| {
        front.* = kit.polar(state.look.at, state.look.aim, 13)[0];
        near.* = state.pose.x + 4;
    }
    const play: Play = .{
        .set = set,
        .cast = cast,
        .layer = try kit.fresh(cast),
        .states = states,
        .field = .{ .tags = tags, .cloth = cloth, .chest = chest },
    };
    for (states, 0..) |*state, t| {
        const taken = blows_on_cloth(play, t);
        const most = ([4]i32{ 0, 1, 3, 5 })[set.level];
        const kept = @min(taken.count, most) + sum(play, set.drops, t);
        state.look.drops = @intCast(@max(0, kept));
        if (taken.last) |now| if (now < jolt_for) {
            state.look.dent = 1 - float(now) / jolt_for;
        };
        if (set.gone) |gone| state.look.gone = gone(play, t);
    }
    return play;
}

fn sum(play: Play, gains: []const Gain, t: usize) i32 {
    var total: i32 = 0;
    for (gains) |gain| if (play.age(t, gain[0]) != null) {
        total += gain[1];
    };
    return total;
}

fn blows_on_cloth(play: Play, t: usize) struct { count: i32, last: ?usize } {
    var count: i32 = 0;
    var last: ?usize = null;
    if (play.set.keeps) for (play.set.foes) |foe| {
        for (foe.jabs) |jab| if (jab.blocked) if (play.age(t, jab.at)) |now| {
            if (play.taut_at(jab.at)) count += 1;
            last = @min(last orelse now, now);
        };
        for (foe.blasts) |at| if (play.age(t, at)) |now| {
            if (play.taut_at(at)) count += 2;
            last = @min(last orelse now, now);
        };
    };
    return .{ .count = count, .last = last };
}

// the claw rings on the cloth, the light of the blow stays there
fn caught(play: Play, c: Canvas, t: usize) void {
    for (play.set.foes) |foe| {
        for (foe.jabs) |jab| if (jab.blocked and jab.cut == null) splash(play, c, t, jab.at, 6);
        if (!foe.misses) for (foe.blasts) |at| splash(play, c, t, at, 9);
    }
}

fn splash(play: Play, c: Canvas, t: usize, at: When, size: f64) void {
    const born = play.when(at);
    const now = since(t, born) orelse return;
    const look = play.states[born].look;
    const spot = [2]f64{ kit.polar(look.at, look.aim, 16)[0], ground - 10 };
    if (look.mood != .taut) return thud(play, c, now, born, spot, size);
    if (now < 9) ring(c, play.layer, spot, now, size);
    if (now < 4) cane.pop(c, play.layer, spot, now, born, size, &cane.dew, play.set.level);
    for ([2]f64{ -100, 112 }) |aim| kit.sparks(c, spot, now, born, .{
        .n = 4,
        .aim = aim,
        .fan = 30,
        .speed = 5,
        .colors = &cane.dew,
    });
}

// caught: the blow is swallowed, a crescent of light runs out over the cloth's front
fn ring(c: Canvas, layer: Canvas, at: [2]f64, now: usize, size: f64) void {
    const u = ease.out(.cubic, float(now + 1) / 9);
    const r = size + 13 * u;
    var a: f64 = -74;
    while (a <= 74) : (a += 2) {
        const horn = 1 - @abs(a) / 76;
        const thick = 3.6 * horn * (1 - u) + 0.6;
        if (now > 4 and kit.noise(@intFromFloat(a + 80), now / 2) < float(now - 4) * 0.2) continue;
        const outer = kit.polar(.{ at[0] - 7, at[1] }, a, r);
        const inner = kit.polar(.{ at[0] - 7, at[1] }, a, r - thick);
        kit.bar(layer, inner, outer, 1, 1, &.{ .snow, .sky });
    }
    kit.lay(c, layer, .blue, 63);
}

// only stopped: no light, his heels plough and earth flies back from them
fn thud(play: Play, c: Canvas, now: usize, born: usize, spot: [2]f64, size: f64) void {
    const heel = play.states[born].pose.x - 3;
    kit.clods(c, .{ heel, ground }, now, born, .{
        .n = 6,
        .up = 2,
        .out = 1,
        .lean = -1.3,
        .grass = true,
        .rest = 8,
    });
    for (0..3) |k| {
        kit.puff(c, heel - float(k) * 4 - float(now) * 0.5, ground - 2, 3, now + k, 16, born + k);
    }
    if (now < 5) for ([_]f64{ -62, -20, 24, 60 }) |aim| {
        const a = kit.polar(spot, aim, 3 + float(now) * 2);
        const b = kit.polar(spot, aim, 3 + size * 0.5 + float(now) * 2);
        kit.bar(play.layer, a, b, 1.6, 0.6, &.{ .peach, .rust });
    };
    kit.lay(c, play.layer, .wine, 63);
    // what it costs him
    const brow = [2]f64{ play.states[born].pose.x - 6, ground - 17 };
    if (now < 12) for (0..2) |k| {
        const age = float(now);
        const x = @round(brow[0] - age * (0.7 + 0.5 * float(k)));
        const y = @round(brow[1] - (1.7 - 0.6 * float(k)) * age + 0.16 * age * age);
        c.disc(x, y, 1.6, .navy, 1);
        c.put(x, y, .snow);
        c.put(x, y + 1, .sky);
    };
}

fn frame(play: Play, c: Canvas, state: State, t: usize) !void {
    const set = play.set;
    steps(play, c, t);
    if (set.under) |under| try under(play, c, t);
    for (set.fx) |fx| if (fx.behind) play.effect(c, fx, t);
    for (set.foes, 0..) |foe, index| if (foe.down <= 0) try foe_frame(play, c, index, t);
    if (state.lift > 5 and state.look.open > 0.5) {
        gusts.updraft(c, state.pose.x, state.lift, t, set.level);
    }
    if (set.beats[state.beat].falls) {
        cane.plunge(c, play.layer, state.pose.x, state.lift, state.pose.age, set.level);
    }
    if (set.beats[state.beat].behind) umbrella(play, c, state);
    const struck = set.beats[state.beat].struck and state.pose.age < 2;
    kit.figure(c, play.cast, state.pose, .{
        .lift = state.lift,
        .flip = set.beats[state.beat].flip,
        .solid = if (struck) .snow else null,
    });
    if (!set.beats[state.beat].behind) umbrella(play, c, state);
    for (set.foes, 0..) |foe, index| if (foe.down > 0) try foe_frame(play, c, index, t);
    for (set.foes, 0..) |foe, index| for (foe.blasts) |at| {
        const lands = play.when(at);
        const now = since(t + claws.blast_way + 9, lands) orelse continue;
        const mob = play.foe(index, t);
        const front = play.field.cloth[lands] + 8;
        claws.blast(c, play.layer, .{ mob.x - 16, 33 }, .{ front, ground - 13 }, now);
    };
    caught(play, c, t);
    for (set.fx) |fx| if (!fx.behind) play.effect(c, fx, t);
    if (set.over) |over| try over(play, c, t);
}

fn umbrella(play: Play, c: Canvas, state: State) void {
    if (!state.shown) return;
    const look = state.look;
    const floor = look.sunk orelse ground + 2;
    cane.draw(play.layer, look);
    if (look.mood != .taut) return kit.lay(c, play.layer, .ink, floor);
    // taut: a rim of light round the whole cloth, a spark on the upper end of its hem
    kit.lay(c, play.layer, .snow, floor);
    const lit = 5 - @min(4, float(state.pose.age));
    const end = cane.rib_end(look, -1);
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
        var d: f64 = 0;
        while (d <= lit) : (d += 1) {
            c.put(end[0] + way[0] * d, end[1] + way[1] * d, if (d < 3) .snow else .sky);
        }
    }
}

fn foe_frame(play: Play, c: Canvas, index: usize, t: usize) !void {
    const foe = play.set.foes[index];
    const mob = play.foe(index, t);
    if (!foe.heavy) for (1..13) |back| {
        const born = std.math.sub(usize, t, back) catch break;
        const fell = play.foe(index, born);
        if (fell.lift < 1 or fell.act == .jabs or play.foe(index, born + 1).lift > 0) continue;
        for ([2]f64{ -9, 9 }) |side| {
            kit.puff(c, fell.x + side, ground + mob.down - 1, 2.6, back, 14, born + index);
        }
    };
    try claws.draw(c, play.cast, t, foe, mob);
}

// what his feet do to the ground: dust at a push off, clods at a landing
fn steps(play: Play, c: Canvas, t: usize) void {
    for (play.states[0..t], 0..) |state, born| {
        const now = t - born;
        if (state.pose.age != 0 or now > 18 or state.lift > 0) continue;
        const beat = play.set.beats[state.beat];
        if (@abs(beat.go) >= 9 and (beat.lift orelse 0) == 0) {
            const back: f64 = if (beat.go > 0) -5 else 5;
            kit.puff(c, state.pose.x + back, ground - 1, 2.6, now, 13, born);
            kit.clods(c, .{ state.pose.x + back, ground }, now, born, .{
                .n = 3,
                .up = 1.8,
                .out = 0.8,
                .lean = back * 0.2,
                .grass = true,
                .rest = 6,
            });
        }
    }
}
