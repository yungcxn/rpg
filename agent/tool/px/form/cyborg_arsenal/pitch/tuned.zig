//! the light: every blow a wave more, whoever it hits; at three the next one takes apart

const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const pitch_brass = @import("brass.zig");
const parted = @import("cyborg_drawn").parted;
const drawn_fork = @import("cyborg_drawn").fork_brass;
const overtone = @import("cyborg_drawn").overtone;
const shaken = @import("shaken.zig");
const sand_figure = @import("cyborg_drawn").sand_figure;

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const beat = pitch_brass.beat;
const hop = drawn_fork.hop;
const part = overtone.part;

const start = 40;
const chain = [_]Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = "fk_cut", .frame = 0, .hold = 7, .go = 8 },
    .{ .move = "fk_cut", .frame = 1, .hold = 4, .go = 14, .out = .cubic },
    .{ .move = "fk_cut", .frame = 2, .hold = 9, .go = -13, .out = .cubic },
    .{ .move = "fk_back", .frame = 0, .hold = 5, .go = 7 },
    .{ .move = "fk_back", .frame = 1, .hold = 4, .go = 11, .out = .cubic },
    .{ .move = "fk_back", .frame = 2, .hold = 8, .go = -21, .out = .cubic },
    .{ .move = "fk_stab", .frame = 0, .hold = 6, .go = 2 },
    .{ .move = "fk_stab", .frame = 1, .hold = 4, .go = 17, .out = .cubic },
    .{ .move = "fk_stab", .frame = 2, .hold = 12, .go = -20, .out = .cubic },
    .{ .move = "fk_break", .frame = 0, .hold = 9, .go = 10 },
    .{ .move = "fk_break", .frame = 1, .hold = 5, .go = 17, .out = .cubic },
};
const blows = [_]usize{
    beat(&chain, "fk_cut", 1, 0) + 1,
    beat(&chain, "fk_back", 1, 0) + 1,
    beat(&chain, "fk_stab", 1, 0) + 1,
    beat(&chain, "fk_break", 1, 0) + 1,
};
const aims = [_]f64{ 30, -50, 0, 60 };
const first = [_]shaken.Hit{
    .{ .at = blows[0], .push = 3 },
    .{ .at = blows[1], .push = 3 },
    .{ .at = blows[2], .push = 4 },
};
const mob = 100;
const fallen = mob + 10;
// he lifts the fork and listens: it falls silent wave by wave
const silent = [_]Key{
    .{ .move = "fk_listen", .frame = 0, .hold = 6 },
    .{ .move = "fk_listen", .frame = 1, .hold = 6 },
    .{ .move = "fk_listen", .frame = 2, .hold = 5 },
    .{ .move = "idle", .hold = 12 },
};

// the first crab under the three blows; where it is now
fn tuned(c: Canvas, cast: Cast, t: usize) !f64 {
    const now = shaken.moved(t, mob, &first);
    if (t >= blows[3]) return now.x;
    const own = part(t, blows[2] + 2, blows[2] + 8);
    var shiver: f64 = own;
    for (blows[0..2]) |at| if (since(t, at)) |age| if (age < 12) {
        shiver = @max(shiver, 0.65 * (1 - float(age) / 12));
    };
    try shaken.foe(c, cast, t, now.x, .{
        .ringing = shiver,
        .flash = now.flash,
        .hurt = now.hurt,
    });
    return now.x;
}

// after a blow the string stays between him and the foe for a moment, then he takes it back
const stays = [_]usize{ 11, 11, 16 };

fn strung(c: Canvas, from: [2]f64, x: f64, t: usize) void {
    for (blows[0..3], stays, 1..) |at, stay, bellies| if (since(t, at + 2)) |age| {
        if (age >= stay) continue;
        overtone.wave(c, from, .{ x - 8, ground - 9 }, t, .{
            .level = 1,
            .bellies = float(bellies),
            .tall = 5.5 + float(bellies),
            .grown = part(age, 0, 3),
            .gone = part(age, stay - 4, stay),
        });
    };
}

fn between_blows(t: usize) bool {
    for (blows[0..3], stays) |at, stay| if (t > at and t < at + stay) return false;
    return true;
}

fn clangs(c: Canvas, t: usize) void {
    for (blows, aims, 0..) |at, aim, k| if (since(t, at)) |age| {
        const x = mob - 12 + float(k) * 3;
        const size: f64 = if (k == 3) 17 else 9 + float(k);
        overtone.clang(c, .{ x, ground - 10 }, age, k * 5 + 2, .{
            .level = 1,
            .size = size,
            .aim = aim,
        });
        if (k == 3) kit.clods(c, .{ x + 4, ground }, age, 3, .{ .n = 7, .grass = true });
    };
}

const one = chain ++ [_]Key{
    .{ .move = "fk_break", .frame = 2, .hold = 9, .go = -19, .out = .cubic },
    .{ .move = "fk_hold", .frame = 0, .hold = 5, .go = 2 },
    .{ .move = "fk_hold", .frame = 1, .hold = 5, .go = 3 },
    .{ .move = "fk_hold", .frame = 2, .hold = 5, .go = 3 },
    .{ .move = "fk_hold", .frame = 3, .hold = 5, .go = 3 },
} ++ silent;

pub fn light_1(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &one);
    const holds = beat(&one, "fk_hold", 0, 0) + 1;
    const third = holds + 9;
    const lets = holds + 15;
    const pitch = [_]overtone.Step{
        .{ .at = blows[0], .waves = 1 },
        .{ .at = blows[1], .waves = 2 },
        .{ .at = blows[2], .waves = 3 },
        .{ .at = blows[3] + 6, .waves = 2 },
        .{ .at = third, .waves = 3 },
        .{ .at = lets + 3, .waves = 2 },
        .{ .at = lets + 8, .waves = 1 },
        .{ .at = lets + 13, .waves = 0 },
    };
    for (out, 0..) |c, t| {
        const now = overtone.pitch(&pitch, t);
        if (since(t, blows[3])) |age| try shaken.apart(c, cast, fallen, age, .{
            .level = 1,
            .hang = 3,
        });
        const x = try tuned(c, cast, t);
        const stopped = @max(142, 176 + 10 - 44 * part(t, holds - 32, holds));
        // it rears for its blow; the third wave holds the claw where it is
        const rearing = t >= holds + 4 and t < lets + 12;
        const rears: ?usize = if (rearing) @min(1, (t - holds - 4) / 4) else null;
        const caught = part(t, holds + 3, holds + 8) * float(now.waves) / 3;
        if (t > holds - 34) try shaken.foe(c, cast, t, @round(stopped), .{
            .walks = t < holds + 4,
            .jab = rears,
            .ringing = caught * (1 - part(t, lets, lets + 8)),
        });
        const holding = t >= holds and t < lets + 4;
        const hero = pitch_brass.hero(c, cast, &poses, t, .{
            .level = 1,
            .grown = drawn_fork.opened(t, 6, lets + 14),
            .lift = hop(t, blows[3] - 9, blows[3], 7),
            .rung = &(blows ++ [_]usize{ holds, third }),
            .pitch = now,
            .given = holding or !between_blows(t),
        });
        strung(c, hero.tip, x, t);
        if (holding) overtone.wave(c, hero.tip, .{ stopped - 8, ground - 9 }, t, .{
            .level = 1,
            .bellies = float(now.waves),
            .tall = 4.5 + float(now.waves),
            .grown = ease.out(.cubic, part(t, holds, holds + 6)),
            .gone = part(t, lets - 2, lets + 4),
            .lit = now.rose and now.age < 2,
        });
        clangs(c, t);
    }
}

// one blow, the held tone does the other two, then the leap: the parts are the next blow's shot
const two = [_]Key{
    .{ .move = "idle", .hold = 4 },
    .{ .move = "fk_cut", .frame = 0, .hold = 6, .go = 9 },
    .{ .move = "fk_cut", .frame = 1, .hold = 4, .go = 14, .out = .cubic },
    .{ .move = "fk_cut", .frame = 2, .hold = 5, .go = -10, .out = .cubic },
    .{ .move = "fk_hold", .frame = 0, .hold = 5, .go = -2 },
    .{ .move = "fk_hold", .frame = 1, .hold = 5, .go = -2 },
    .{ .move = "fk_hold", .frame = 2, .hold = 5, .go = -2 },
    .{ .move = "fk_break", .frame = 0, .hold = 8, .go = 10 },
    .{ .move = "fk_break", .frame = 1, .hold = 5, .go = 15, .out = .cubic },
    .{ .move = "fk_break", .frame = 2, .hold = 6, .go = -20, .out = .cubic },
    .{ .move = "fk_hold", .frame = 3, .hold = 5, .go = -3 },
    .{ .move = "fk_back", .frame = 0, .hold = 7, .go = 8 },
    .{ .move = "fk_back", .frame = 1, .hold = 5, .go = 14, .out = .cubic },
    .{ .move = "fk_back", .frame = 2, .hold = 9, .go = -2, .out = .cubic },
    .{ .move = "fk_stab", .frame = 0, .hold = 11, .go = 20, .out = .cubic },
    .{ .move = "fk_stab", .frame = 1, .hold = 5, .go = 21, .out = .cubic },
    .{ .move = "fk_stab", .frame = 2, .hold = 9, .go = -12, .out = .cubic },
} ++ silent;

pub fn light_2(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &two);
    const struck = beat(&two, "fk_cut", 1, 0) + 1;
    const splits = beat(&two, "fk_break", 1, 0) + 1;
    const bat = beat(&two, "fk_back", 1, 0) + 1;
    const lands = bat + 5;
    const ends = beat(&two, "fk_stab", 1, 0) + 1;
    const next = 146;
    const thrown = next + 5;
    const pitch = [_]overtone.Step{
        .{ .at = struck, .waves = 1 },
        .{ .at = struck + 10, .waves = 2 },
        .{ .at = struck + 20, .waves = 3 },
        .{ .at = splits, .waves = 2 },
        .{ .at = lands, .waves = 3 },
        .{ .at = ends, .waves = 2 },
        .{ .at = ends + 16, .waves = 1 },
        .{ .at = ends + 24, .waves = 0 },
    };
    for (out, 0..) |c, t| {
        const tone = overtone.pitch(&pitch, t);
        const waves = float(tone.waves);
        const off = part(t, lands, lands + 16);
        const steps = @max(0, 1 - part(t, splits - 12, splits + 12));
        if (since(t, ends)) |age| {
            try shaken.apart(c, cast, thrown, age, .{ .level = 2, .hang = 14 });
        } else try shaken.foe(c, cast, t, @round(next + 14 * steps + (thrown - next) * off), .{
            .level = 2,
            .flash = t == lands,
            .hurt = t >= lands,
            .walks = steps > 0 and t > splits - 12,
            .lift = hop(t, lands, lands + 16, 15),
            .turn = if (off > 0 and off < 1) 360 * off else 0,
            .ringing = part(t, lands + 16, lands + 20),
        });
        if (since(t, splits)) |age| try shaken.apart(c, cast, fallen, age, .{
            .level = 2,
            .hang = bat - splits,
            .at = .{ next - 6, ground - 10 },
        });
        const x = shaken.moved(t, mob, &.{.{ .at = struck, .push = fallen - mob }});
        if (t < splits) try shaken.foe(c, cast, t, x.x, .{
            .level = 2,
            .ringing = if (t > struck) waves / 3 else 0,
            .flash = x.flash,
            .hurt = x.hurt,
        });
        const tuning = t >= struck + 2 and t < splits - 5;
        const holding = t >= splits + 5 and t < bat;
        const hero = pitch_brass.hero(c, cast, &poses, t, .{
            .level = 2,
            .grown = drawn_fork.opened(t, 4, ends + 25),
            .lift = hop(t, splits - 8, splits, 7),
            .rung = &.{ struck, struck + 10, struck + 20, splits, bat, ends },
            .pitch = tone,
            .given = tuning or holding,
        });
        // it snaps as he winds up: the foe goes on ringing alone
        if (tuning) overtone.wave(c, hero.tip, .{ x.x - 8, ground - 9 }, t, .{
            .level = 2,
            .bellies = waves,
            .tall = 4.5 + waves,
            .grown = part(t, struck + 2, struck + 5),
            .gone = part(t, splits - 10, splits - 5),
            .lit = tone.rose and tone.age < 2,
        });
        if (holding) overtone.wave(c, hero.tip, .{ fallen, ground - 11 }, t, .{
            .level = 2,
            .bellies = waves,
            .tall = 6,
            .grown = ease.out(.cubic, part(t, splits + 5, splits + 9)),
            .gone = part(t, bat - 4, bat),
        });
        const blow = [_]struct { at: usize, x: f64, y: f64, size: f64, aim: f64 }{
            .{ .at = struck, .x = mob - 12, .y = 10, .size = 9, .aim = 30 },
            .{ .at = splits, .x = fallen - 5, .y = 10, .size = 16, .aim = 60 },
            .{ .at = bat, .x = fallen - 8, .y = 12, .size = 11, .aim = -10 },
            .{ .at = lands, .x = next - 8, .y = 10, .size = 15, .aim = -20 },
            .{ .at = ends, .x = thrown - 9, .y = 9, .size = 17, .aim = 0 },
        };
        for (blow, 0..) |hit, k| if (since(t, hit.at)) |age| {
            overtone.clang(c, .{ hit.x, ground - hit.y }, age, k * 5 + 2, .{
                .level = 2,
                .size = hit.size,
                .aim = hit.aim,
            });
            const own: kit.Clods = .{ .n = 5, .grass = true };
            if (hit.size > 15) kit.clods(c, .{ hit.x + 5, ground }, age, k + 3, own);
        };
    }
}

const three = [_]Key{
    .{ .move = "idle", .hold = 6, .go = -2 },
    .{ .move = "fk_cut", .frame = 0, .hold = 7, .go = 8 },
    .{ .move = "fk_cut", .frame = 1, .hold = 4, .go = 12, .out = .cubic },
    .{ .move = "fk_cut", .frame = 2, .hold = 6, .go = -8 },
    .{ .move = "fk_hold", .frame = 0, .hold = 6, .go = -4 },
    .{ .move = "fk_hold", .frame = 1, .hold = 6, .go = -4 },
    .{ .move = "fk_hold", .frame = 2, .hold = 6, .go = -4 },
    .{ .move = "fk_hold", .frame = 3, .hold = 6, .go = -4 },
    .{ .move = "fk_hold", .frame = 0, .hold = 6, .go = -2 },
    .{ .move = "fk_reach", .frame = 0, .hold = 2, .go = 1 },
    .{ .move = "fk_reach", .frame = 1, .hold = 2, .go = 1 },
    .{ .move = "fk_reach", .frame = 2, .hold = 3, .go = 1 },
    .{ .move = "fk_reach", .frame = 3, .hold = 2, .go = -1 },
    .{ .move = "fk_pluck", .frame = 0, .hold = 2, .go = -1 },
    .{ .move = "fk_pluck", .frame = 1, .hold = 9, .go = -4, .out = .cubic },
    .{ .move = "fk_pluck", .frame = 2, .hold = 7, .go = 1 },
    .{ .move = "fk_pluck", .frame = 3, .hold = 8, .go = 1 },
    .{ .move = "fk_pluck", .frame = 4, .hold = 5 },
    .{ .move = "fk_pluck", .frame = 5, .hold = 6 },
    .{ .move = "fk_pluck", .frame = 3, .hold = 8 },
    .{ .move = "idle", .hold = 25 },
};

// his flesh arm from the shoulder, seen from where he stands on the ground
const Arm = struct { shoulder: [2]f64, elbow: [2]f64, hand: [2]f64 };
const reaching: Arm = .{ .shoulder = .{ 4, -11 }, .elbow = .{ 9, -6 }, .hand = .{ 5, -7 } };
const drawn: Arm = .{ .shoulder = .{ -1, -11 }, .elbow = .{ -11, -8 }, .hand = .{ 1, -9 } };
const let_go: Arm = .{ .shoulder = .{ -2, -11 }, .elbow = .{ -8, -9 }, .hand = .{ -11, -4 } };
const on_string = 4;
const drawing = 7;
const off_string = 11;

fn between(a: Arm, b: Arm, u: f64) Arm {
    return .{
        .shoulder = kit.mix(a.shoulder, b.shoulder, u),
        .elbow = kit.mix(a.elbow, b.elbow, u),
        .hand = kit.mix(a.hand, b.hand, u),
    };
}

// low to the string, back with it to his chest like an archer, down behind his hip
fn plucking(pose: cyborg_ideas.Pose, ends: [2]f64, age: usize) Arm {
    var hooked = reaching;
    hooked.hand = .{ ends[0] - pose.x + 1, @max(ends[1] - ground, -9) };
    if (age < drawing) return between(reaching, hooked, part(age + 1, 0, on_string));
    if (age < off_string) {
        hooked.hand = .{ 17, -8 };
        return between(hooked, drawn, part(age + 1, drawing, off_string));
    }
    return between(drawn, let_go, ease.out(.cubic, part(age + 1, off_string, off_string + 4)));
}

fn flesh_arm(c: Canvas, x: f64, arm: Arm, open: bool) void {
    var joints = [_][2]f64{ arm.shoulder, arm.elbow, arm.hand };
    for (&joints) |*joint| joint.* = .{ @round(x + joint[0]), @round(ground + joint[1]) };
    const hand = joints[2];
    for (joints[0..2], joints[1..]) |a, b| kit.bar(c, a, b, 4, 4, &.{.ink});
    c.disc(joints[1][0], joints[1][1], 2.4, .ink, 1);
    c.disc(hand[0], hand[1], if (open) 3 else 2.4, .ink, 1);
    c.disc(joints[1][0], joints[1][1], 1.2, .rust, 1);
    for (joints[0..2], joints[1..]) |a, b| kit.bar(c, a, b, 2, 2, &.{ .rust, .wine });
    c.disc(hand[0], hand[1], 1.4, .orange, 1);
    c.put(hand[0], hand[1] - 1, .sand);
    if (open) for ([_][2]f64{ .{ -2, 0 }, .{ -1, 2 }, .{ 1, 2 } }) |finger| {
        c.put(hand[0] + finger[0], hand[1] + finger[1], .orange);
    };
}

// the grass under the sounding string
fn shine(c: Canvas, from: f64, to: f64, t: usize) void {
    var x = @round(from);
    while (x < to) : (x += 1) for (0..3) |row| {
        if (@mod(x + float(row) * 2 + float(t / 3 % 2), 4) >= 2) continue;
        sand_figure.turf(c, x + float(row), ground + 1 + float(row), .lime);
    };
}

pub fn light_3(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start - 14, &three);
    const struck = beat(&three, "fk_cut", 1, 0) + 1;
    const holds = beat(&three, "fk_hold", 0, 0);
    const torn = beat(&three, "fk_pluck", 1, 0);
    const mobs = [_]f64{ 84, 114, 146 };
    const counted = 13;
    const reaches = torn - off_string;
    const passes = [_]usize{ torn + 6, torn + 9, torn + 13 };
    const pitch = [_]overtone.Step{
        .{ .at = struck, .waves = 1 },
        .{ .at = holds + counted, .waves = 2 },
        .{ .at = holds + 2 * counted, .waves = 3 },
        .{ .at = torn, .waves = 0 },
    };
    for (out, 0..) |c, t| {
        var tone = overtone.pitch(&pitch, t);
        // they are spent on the row, none falls
        tone.fell = 0;
        const fork = pitch_brass.carried(cast, &poses, t, .{ .level = 3, .pitch = tone });
        const arm = plucking(poses[t], fork.tip, t -| reaches);
        const draws = t >= reaches + drawing and t < torn;
        const pull: f64 = if (draws) part(t + 1, reaches + drawing, torn - 1) else 0;
        const knot = kit.polar(fork.tip, fork.degrees, 7 * pull);
        if (t >= holds and t < torn + 9) {
            const waves = float(tone.waves);
            var from = knot;
            for (mobs, 0..) |x, k| {
                const to = [2]f64{ x - 9, ground - 9 };
                const own = k * 5;
                if (t < torn) shine(c, from[0], to[0], t);
                overtone.wave(c, from, to, t, .{
                    .level = 3,
                    .bellies = if (t < torn) waves else 1,
                    .tall = if (t >= torn) 1.5 else (4.5 + waves * 0.6) * @as(f64, if (draws)
                        0.5
                    else
                        1),
                    .grown = ease.out(.cubic, part(t - holds, own, own + 6)),
                    .gone = part(t, torn, torn + 6 + k),
                    .lit = tone.rose and tone.age < 2,
                });
                from = to;
            }
        }
        for (mobs, passes, 0..) |x, pass, k| {
            if (k < 2 and t >= pass) {
                try shaken.apart(c, cast, x, t - pass, .{ .level = 3, .hang = 14 });
                continue;
            }
            const rings = holds + 2 + k * 8;
            const hits = [_]shaken.Hit{.{ .at = pass, .push = 9 }};
            const now = shaken.moved(t, x, &hits);
            const flash = now.flash or (k == 0 and t == struck);
            const shakes = part(t, rings, rings + 6) * float(tone.waves) / 3;
            try shaken.foe(c, cast, t, now.x, .{
                .level = 3,
                .heavy = k == 2,
                .flash = flash,
                .hurt = now.hurt or (k == 2 and t >= pass and t < pass + 22),
                .ringing = if (t < pass) shakes else 0,
                .walks = k == 2 and t >= pass + 22,
            });
        }
        // the three waves let go of the fork, one behind the other, each runs to its own foe
        for (mobs, passes, 0..) |x, pass, k| if (t >= torn and t < pass) {
            const ahead = [2]f64{ fork.tip[0] + 4 + 13 * float(k), ground - 11 };
            const u = float(t - torn) / float(pass - torn);
            const at = kit.mix(ahead, .{ x - 6, ground - 11 }, u);
            overtone.runner(c, at, t);
        };
        // on its way out of sight his body hides it
        if (t >= torn + 3 and t < torn + 5) flesh_arm(c, poses[t].x, arm, true);
        _ = pitch_brass.hero(c, cast, &poses, t, .{
            .level = 3,
            .grown = drawn_fork.opened(t, 6, passes[2] + 4),
            .pitch = tone,
            .given = t >= holds,
            .rung = &.{ struck, holds + counted, holds + 2 * counted, torn },
            .bent = 1.9 * pull,
        });
        if (draws) for ([_]f64{ -1, 1 }) |side| {
            const end = kit.polar(fork.tip, fork.degrees + 90, side * (4.5 + 4 * pull));
            const hand = [2]f64{ poses[t].x + arm.hand[0], ground + arm.hand[1] };
            for ([_][2]f64{ hand, knot }) |to| {
                c.line(end[0], end[1] + 1, to[0], to[1] + 1, &.{.rust});
                c.line(end[0], end[1], to[0], to[1], &.{.snow});
            }
        };
        if (t >= reaches and t < torn + 3) flesh_arm(c, poses[t].x, arm, t > torn);
        if (since(t, struck)) |age| overtone.clang(c, .{ mobs[0] - 9, ground - 10 }, age, 4, .{
            .level = 3,
            .size = 10,
            .aim = 30,
        });
        for (mobs, passes, 0..) |x, pass, k| if (since(t, pass)) |age| {
            overtone.clang(c, .{ x - 4, ground - 10 }, age, k * 3 + 1, .{
                .level = 3,
                .size = 13 + float(k) * 3,
                .aim = 0,
                .spikes = k == 2,
            });
            if (k == 2) parted.plate(c, .{ x - 2, ground - 14 }, age, 21, ground);
        };
    }
}
