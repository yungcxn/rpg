//! what the saber's heavies share: his beats, the crescent, the bites, the foe that takes them

const std = @import("std");
const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const art = @import("art");
const form_fx = @import("../../fx.zig");
const form_saber = @import("../../saber.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const wall_foe = @import("wall_foe.zig");

pub const Color = kit.Color;
pub const Cast = kit.Cast;
pub const float = kit.float;
pub const noise = kit.noise;
pub const ground = kit.ground;
pub const since = kit.since;
pub const frames = cyborg_ideas.frames;

pub const Look = struct { ramp: [3]Color, edge: Color, mark: Color };
pub const looks = [3]Look{
    .{ .ramp = .{ .snow, .sky, .blue }, .edge = .navy, .mark = .sky },
    .{ .ramp = .{ .snow, .pink, .red }, .edge = .wine, .mark = .pink },
    .{ .ramp = .{ .snow, .lime, .lime }, .edge = .navy, .mark = .snow },
};
pub const shell = [_]Color{ .orange, .navy, .rust };

/// a pose held for `hold` frames: he travels `go`, the blade turns to `deg`
pub const Beat = struct {
    move: []const u8,
    frame: u8 = 0,
    hold: u8,
    go: f64 = 0,
    out: ?ease.Curve = null,
    deg: f64 = -146,
    grown: f64 = 1,
    // a bite: the blade is there at once
    snap: bool = false,
};

pub const Act = struct {
    pose: kit.Pose,
    deg: f64,
    grown: f64,

    pub fn x(act: Act) f64 {
        return act.pose.x;
    }
};

pub fn plan(start: f64, beats: []const Beat) [frames]Act {
    var out: [frames]Act = undefined;
    var x = start;
    var deg = beats[0].deg;
    var grown = beats[0].grown;
    var t: usize = 0;
    for (beats, 0..) |beat, index| {
        for (0..beat.hold) |age| {
            if (t >= frames) return out;
            const part = float(age + 1) / float(beat.hold);
            const eased = if (beat.out) |curve| ease.out(curve, part) else part;
            const settle = if (beat.snap) 1 else @min(1, float(age + 1) / 3);
            out[t] = .{
                .pose = .{
                    .move = beat.move,
                    .frame = beat.frame,
                    .x = @round(x + beat.go * eased),
                    .key = index,
                    .age = age,
                },
                .deg = deg + (beat.deg - deg) * settle,
                .grown = grown + (beat.grown - grown) * settle,
            };
            t += 1;
        }
        x += beat.go;
        deg = beat.deg;
        grown = beat.grown;
    }
    while (t < frames) : (t += 1) {
        out[t] = out[t - 1];
        out[t].pose.frame = @intCast((t / 12) % 2);
        out[t].pose.move = "idle";
        out[t].deg = -146;
        out[t].grown = 1;
    }
    return out;
}

pub fn drop(cast: Cast, move: []const u8, frame: usize) f64 {
    if (std.mem.find(u8, move, "sh_") == null) return 0;
    const low = struct {
        fn row(rows: []const []const u8) f64 {
            var j = rows.len;
            while (j > 0) {
                j -= 1;
                for (rows[j]) |index| if (index != 0 and index != art.Grid.hole) return float(j);
            }
            return 0;
        }
    }.row;
    return low(cast.rig("idle").frames[0]) - low(cast.rig(move).frames[frame]);
}

pub const Hold = struct { lift: f64 = 0, flip: bool = false };

pub fn him(c: Canvas, cast: Cast, pose: kit.Pose, how: Hold) void {
    kit.figure(c, cast, pose, .{
        .lift = how.lift - drop(cast, pose.move, pose.frame),
        .flip = how.flip,
    });
}

pub fn hand(cast: Cast, pose: kit.Pose, how: Hold) [2]f64 {
    const m = cast.mark("hand", pose);
    const x = if (how.flip) 2 * pose.x - m[0] else m[0];
    return .{ x, m[1] - how.lift + drop(cast, pose.move, pose.frame) };
}

pub fn beam(c: Canvas, cast: Cast, level: usize, at: [2]f64, deg: f64, grown: f64) !void {
    const kind = form_saber.levels[level];
    const len: usize = @intFromFloat(@round(@max(2, float(kind.len) * grown)));
    if (len <= longest) return form_saber.beam(cast.env, c, kind, at, deg, len);
    // the game's blade holds 128 px at most: the charged one goes on past it in the same tones
    const end = form_saber.tip_of(at, deg, form_saber.reach(kind, len));
    const look = looks[level];
    const root = kit.polar(at, deg, 3);
    const neck = kit.mix(at, end, 0.82);
    const layer = try kit.fresh(cast);
    kit.bar(layer, root, neck, 3, 4, &.{ look.ramp[1], look.ramp[0], look.ramp[1] });
    kit.bar(layer, neck, end, 4, 1, &.{ look.ramp[1], look.ramp[0], look.ramp[1] });
    kit.bar(layer, root, neck, 2, 2, &.{ look.ramp[0], look.ramp[0] });
    kit.lay(c, layer, look.edge, ground);
}

const longest = 24;

pub fn reach(level: usize) f64 {
    const kind = form_saber.levels[level];
    return form_saber.reach(kind, kind.len);
}

pub fn point(level: usize, at: [2]f64, deg: f64, grown: f64) [2]f64 {
    const kind = form_saber.levels[level];
    const len: usize = @intFromFloat(@round(float(kind.len) * grown));
    return form_saber.tip_of(at, deg, form_saber.reach(kind, len));
}

/// which of three tones: the first below `one`, the second below `two`
pub fn band(deep: f64, one: f64, two: f64) usize {
    return @as(usize, @intFromBool(deep >= one)) + @intFromBool(deep >= two);
}

pub const Arc = struct {
    at: [2]f64,
    rx: f64,
    ry: f64,
    from: f64,
    to: f64,
    thick: f64,
    // 0 the white frame, then a step darker each
    age: usize = 0,
    eat: f64 = 0,
    torn: f64 = 0,
    seed: usize = 1,
    side: enum { all, front, back } = .all,
    // a level sweep lies on the grass and may come nearer than his feet
    floor: f64 = ground,
};

/// a crescent: a thin start, fat before its head, the blade's hard point at the end
pub fn crescent(layer: Canvas, look: Look, arc: Arc) void {
    const span = arc.to - arc.from;
    const steps: usize = @intFromFloat(@abs(span) / 180 * std.math.pi * @max(arc.rx, arc.ry) * 3);
    for (0..steps + 1) |i| {
        const t = float(i) / float(@max(1, steps));
        if (t < arc.eat) continue;
        const u = (t - arc.eat) / @max(0.01, 1 - arc.eat);
        const a = std.math.degreesToRadians(arc.from + span * t);
        const sin = @sin(a);
        if (arc.side == .front and sin < 0) continue;
        if (arc.side == .back and sin >= 0) continue;
        const body = std.math.pow(f64, @min(1, u / 0.8), 1.2);
        const head = if (u > 0.86) 1 - (u - 0.86) / 0.14 * 0.75 else 1;
        const wide = @max(0.8, arc.thick * body * head);
        var d: f64 = 0;
        while (d < wide) : (d += 0.4) {
            const in = 1 - d / arc.rx;
            const x = arc.at[0] + @cos(a) * arc.rx * in;
            const y = arc.at[1] + sin * arc.ry * in;
            if (y > arc.floor) continue;
            if (arc.torn > 0) {
                const run: usize = @intFromFloat(t * float(steps) / 11);
                const lane: usize = @intFromFloat(d / 2);
                if (noise(run * 7 + arc.seed, lane * 5 + arc.seed) < arc.torn * (1.3 - u)) continue;
            }
            const deep = d / wide;
            const white = ([4]f64{ 0.72, 0.4, 0.18, 0 })[@min(3, arc.age)];
            const strand = arc.age > 0 and wide > 5 and @mod(d + t * 3, 4) < 0.8 and deep > 0.3;
            const tone = if (strand) 0 else band(deep, white, white + 0.4);
            layer.put(x, y, look.ramp[tone]);
        }
    }
}

/// a splinter of light: a leaf with a white spine, its point at `far` along `deg`
pub fn splinter(layer: Canvas, look: Look, tail: [2]f64, deg: f64, long: f64, wide: f64) void {
    var d: f64 = 0;
    while (d <= long) : (d += 0.4) {
        const u = d / long;
        const half = wide / 2 * (if (u < 0.35) u / 0.35 else (1 - u) / 0.65);
        const mid = kit.polar(tail, deg, d);
        var e = -half;
        while (e <= half) : (e += 0.4) {
            const p = kit.polar(mid, deg + 90, e);
            if (p[1] > ground) continue;
            const tone = band(e, half * 0.2, half * 0.75);
            layer.put(p[0], p[1], look.ramp[tone]);
        }
        if (mid[1] <= ground) layer.put(mid[0], mid[1], look.ramp[0]);
    }
}

pub const Bite = struct { at: usize, deg: f64, last: bool = false };

pub const Foe = struct {
    bites: []const Bite,
    lift: f64 = 0,
    heavy: bool = false,
    sink: f64 = 0,
    flip: bool = true,
    walk: ?usize = null,
    // where its lines cross, over its feet
    core: f64 = 8,
    // clockwise, drawn in steps of 15
    turn: f64 = 0,
    // the last bite's great star behind it: how far it reaches, where it points
    peak: f64 = 0,
    aim: f64 = 0,
    // and how far before its middle it stands
    near: f64 = 0,
    // a heavy one drawn in parts, its feet on the ground
    stance: ?wall_foe.Stance = null,
};

pub const Struck = struct { age: usize, index: usize, last: bool, until: usize };

pub fn struck(t: usize, bites: []const Bite) ?Struck {
    var out: ?Struck = null;
    for (bites, 0..) |bite, index| if (since(t, bite.at)) |age| {
        out = .{ .age = age, .index = index, .last = bite.last, .until = bites.len };
    };
    return out;
}

/// white for one frame a bite, then its colours and shivers; the last: white, black, colours
pub fn foe(c: Canvas, cast: Cast, look: Look, t: usize, at_x: f64, how: Foe) !void {
    const now = struck(t, how.bites);
    var x = at_x;
    var solid: ?Color = null;
    var hurt: ?usize = null;
    if (now) |s| {
        const stay: usize = if (s.last) 14 else 5;
        if (s.age < stay) hurt = @min(2, s.age / 2);
        if (s.last and s.age < 6) hurt = 1;
        // a row of bites would strobe: white only on the first and the last, black before the star
        if (s.age == 0 and (s.index == 0 or s.last)) solid = .snow;
        if (s.last and s.age == @intFromBool(how.peak == 0)) solid = .ink;
        const shiver: f64 = if (s.last) 2 else 1;
        if (s.age > 0 and s.age < 4) x += if (s.age % 2 == 0) shiver else -shiver;
    }
    const y = ground + how.sink - how.lift;
    if (now) |s| if (s.last and how.peak > 0) {
        try star(c, cast, look, .{ x + how.near, y - how.core }, s.age, how);
    };
    if (how.stance) |stance| {
        try wall_foe.draw(c, cast, x, stance, solid);
    } else if (how.heavy) {
        const name = if (hurt != null) "banger_hurt" else "banger_walk";
        const rig = try cast.env.rig(name, .{
            .frame_w = 64,
            .center = 32,
            .ground = 30,
            .mark_dx = 0,
            .mark_dy = 0,
        });
        form_fx.shade(c, x, ground + 1, 9);
        const frame = hurt orelse if (how.walk) |w| w / 6 else 0;
        try rig.put(cast.env.arena, c, frame % rig.frames.len, x, y, .{
            .flip = how.flip,
            .recolor = solid,
        });
    } else {
        form_fx.shade(c, x, ground + 1 + how.sink, @max(3, 7 - how.lift * 0.12));
        const calm = if (how.walk != null) cast.crab_walk else cast.crab_idle;
        const rig = if (hurt != null) cast.crab_hurt else calm;
        const frame = hurt orelse if (how.walk) |w| w / 3 % rig.frames.len else (t / 6) % 2;
        const turn = @mod(@round(how.turn / 15), 24) * 15;
        if (turn == 0) {
            try rig.put(cast.env.arena, c, frame, x, y, .{ .flip = how.flip, .recolor = solid });
        } else {
            const upright = try kit.fresh(cast);
            const middle = [2]f64{ 88, ground - 7 };
            try rig.put(cast.env.arena, upright, frame, middle[0], ground, .{
                .flip = how.flip,
                .recolor = solid,
            });
            turned(c, upright, middle, .{ @round(x), @round(y - 7) }, turn);
        }
    }
    if (now) |s| lines(c, look, .{ x, y - how.core }, s, how.bites);
}

fn turned(c: Canvas, upright: Canvas, middle: [2]f64, at: [2]f64, deg: f64) void {
    const far = 17;
    const cos = @cos(std.math.degreesToRadians(deg));
    const sin = @sin(std.math.degreesToRadians(deg));
    var dy: f64 = -far;
    while (dy <= far) : (dy += 1) {
        var dx: f64 = -far;
        while (dx <= far) : (dx += 1) {
            const x = @round(middle[0] + dx * cos + dy * sin);
            const y = @round(middle[1] - dx * sin + dy * cos);
            if (y < 0 or y >= float(upright.h) or at[1] + dy > ground + 2) continue;
            const row: usize = @intFromFloat(y);
            const v = upright.px[row * upright.w + @as(usize, @intFromFloat(x))];
            if (v != 0) c.put_raw(at[0] + dx, at[1] + dy, v);
        }
    }
}

const points = 12;

/// the last bite: a white star, one frame later hollow, then its long points fly on and thin out
pub fn star(c: Canvas, cast: Cast, look: Look, at: [2]f64, age: usize, how: Foe) !void {
    if (age > 6) return;
    const layer = try kit.fresh(cast);
    const now = float(age);
    const seed: usize = @intFromFloat(@abs(at[0]));
    var long: [points]f64 = undefined;
    var aims: [points]f64 = undefined;
    for (&long, &aims, 0..) |*far, *deg, k| {
        deg.* = how.aim + (float(k) + 0.5 * noise(k + seed, 4)) * 360 / points;
        const ahead = @cos(std.math.degreesToRadians(deg.* - how.aim));
        const odd: f64 = if (k % 2 == 0) 1 else 0.68;
        far.* = how.peak * odd * (0.78 + 0.3 * ahead + 0.16 * noise(k * 3 + seed, 7));
    }
    if (age > 1) {
        for (long, aims, 0..) |far, deg, k| {
            if (k % 2 == 1 and age > 3) continue;
            const tail = kit.polar(at, deg, far * (0.42 + 0.17 * now));
            splinter(layer, look, tail, deg, far * (0.78 - 0.1 * now), 6 - 0.8 * now);
        }
        return kit.lay(c, layer, look.edge, ground);
    }
    const core = how.peak * 0.44;
    for (long, aims) |far, deg| {
        const tip = kit.polar(at, deg, far * (1 + 0.1 * now));
        kit.bar(layer, at, tip, core * 0.95, 1, &.{if (age == 0) .snow else look.ramp[1]});
    }
    if (age == 1) for (long, aims) |far, deg| {
        const root = kit.polar(at, deg, core * 0.3);
        kit.bar(layer, root, kit.polar(at, deg, far), core * 0.45, 1, &.{look.ramp[0]});
    };
    kit.lay(c, layer, look.edge, ground);
}

fn lines(c: Canvas, look: Look, core: [2]f64, now: Struck, bites: []const Bite) void {
    if (now.last and now.age > 3) return;
    if (now.age > 4 or now.age == 0) return;
    for (bites[0 .. now.index + 1], 0..) |bite, k| {
        // only the newest seam, or the shell is all paint; the last bite lights them all
        if (!now.last and k != now.index) continue;
        const own = bite.last;
        const long: f64 = if (own) 17 else 4.5 + float(k) * 1.2;
        const mid: [2]f64 = .{
            core[0] + (if (own) 0 else float(k % 3) * 2 - 2),
            core[1] + (if (own) 0 else float(k % 2) * 3 - 1),
        };
        const fresh = k == now.index and now.age < 2;
        const tone = if (fresh or now.last) look.ramp[0] else look.mark;
        kit.bar(
            c,
            kit.polar(mid, bite.deg, -long),
            kit.polar(mid, bite.deg, long),
            if (own) 2 else 1,
            1,
            &.{tone},
        );
    }
}

/// hard rays round an empty middle, thrown out of the far side; `n` 7 is the last bite
pub fn rays(c: Canvas, look: Look, at: [2]f64, aim: f64, age: usize, n: usize, seed: usize) void {
    const life: usize = if (n > 6) 5 else 3;
    if (age >= life) return;
    const now = float(age);
    for (0..n) |k| {
        const spread = float(k) / float(@max(1, n - 1)) * 2 - 1;
        const wide: f64 = if (n > 6) 75 else 48;
        const deg = aim + spread * wide + (noise(k + seed, 3) - 0.5) * 22;
        const twice = n > 6 and k % 4 == 1;
        const long = (if (twice) @as(f64, 13) else 5 + 3 * noise(k * 3 + seed, 8)) *
            (1 - now / float(life + 1));
        const from = 4 + now * 3.4 + 2 * noise(k + seed, 5);
        const a = kit.polar(at, deg, from);
        const b = kit.polar(at, deg, from + long);
        const tone = look.ramp[@min(2, age / 2 + @as(usize, if (k % 2 == 0) 0 else 1))];
        kit.bar(c, a, .{ b[0], @min(b[1], ground) }, if (twice and age < 2) 2 else 1, 1, &.{tone});
    }
}

/// every bite's rays and chips; the last one's wide fan and earth
pub fn impacts(
    c: Canvas,
    look: Look,
    t: usize,
    at: [2]f64,
    aim: f64,
    list: []const Bite,
) void {
    for (list, 0..) |bite, k| if (since(t, bite.at)) |age| {
        const seed = k * 13 + bite.at;
        if (!bite.last) {
            rays(c, look, at, aim, age, if (k > 1) 5 else 3 + k, seed);
            kit.clods(c, at, age, seed, .{
                .n = 2,
                .up = 2.4,
                .out = 0.8,
                .lean = 1.6 * @cos(std.math.degreesToRadians(aim)),
                .colors = &shell,
                .rest = 5,
            });
            continue;
        }
        rays(c, look, at, aim, age, 7, seed);
        kit.clods(c, at, age, seed, .{
            .n = 6,
            .up = 4,
            .out = 1.5,
            .lean = 1.4 * @cos(std.math.degreesToRadians(aim)),
            .colors = &shell,
            .rest = 9,
        });
    };
}

/// the picture jumps away along the last blow and swings back
pub fn shake(c: Canvas, age: usize, far: i64) void {
    const swing = [_]i64{ 3, -2, 2, -1, 1 };
    if (age >= swing.len) return;
    const move = @divTrunc(swing[age] * far, 3);
    if (move == 0) return;
    for (0..c.h) |y| {
        const row = c.px[y * c.w ..][0..c.w];
        const n: usize = @intCast(@abs(move));
        if (move > 0) {
            std.mem.copyBackwards(@TypeOf(row[0]), row[n..], row[0 .. c.w - n]);
        } else std.mem.copyForwards(@TypeOf(row[0]), row[0 .. c.w - n], row[n..]);
    }
}

/// a foe that ends: its shell flies apart, a ball of dust stays behind
pub fn wreck(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    if (age < 2) kit.burst(c, .{ at[0], at[1] - 7 }, age, seed, 9, &.{ .snow, .sand, .orange });
    dust(c, at[0], age, seed, 1, true);
    kit.clods(c, .{ at[0], at[1] - 7 }, age, seed, .{
        .n = 7,
        .up = 4.2,
        .out = 2.2,
        .colors = &shell,
        .rest = 14,
    });
}

/// light drawn in along the blade while he charges; a white knot runs out at each notch
pub fn charge(c: Canvas, look: Look, a: [2]f64, b: [2]f64, t: usize, notch: ?usize) void {
    for (0..5) |k| {
        const age = (t + k * 5) % 9;
        const way = noise(k + t / 9 * 3, 4);
        const goal = kit.mix(a, b, 0.25 + 0.7 * way);
        const deg = -170 + 160 * noise(k * 5 + t / 9, 7);
        const far = 15 * (1 - float(age) / 9);
        if (far < 3) continue;
        const p = kit.polar(goal, deg, far);
        const q = kit.polar(goal, deg, far + 2 + far * 0.2);
        c.line(p[0], p[1], q[0], q[1], &.{look.ramp[if (age > 4) 0 else 1]});
    }
    const age = notch orelse return;
    if (age > 4) return;
    const p = kit.mix(a, b, float(age) / 4);
    const r = 4 - float(age) * 0.5;
    form_fx.star(c, p[0], p[1], r + 1, r, &.{ .snow, look.ramp[1] });
}

/// low dust that runs out along the ground both ways and tears
pub fn dust(c: Canvas, x: f64, age: usize, seed: usize, size: f64, both: bool) void {
    const life = 15;
    if (age >= life) return;
    const u = float(age) / life;
    const run = ease.out(.cubic, u);
    for (0..6) |k| {
        const way: f64 = if (both and k % 2 == 1) -1 else 1;
        const far = (4 + float(k / 2) * 5 + 3 * noise(k, seed)) * size * run;
        const r = size * (3.4 - float(k / 2) * 0.7) * (0.75 + 0.5 * u);
        const cx = x + way * far;
        const cy = ground - r * 0.4 - u * 3 * noise(k + seed, 6);
        var dy = -r;
        while (dy <= r * 0.6) : (dy += 1) {
            var dx = -r * 1.5;
            while (dx <= r * 1.5) : (dx += 1) {
                if (std.math.hypot(dx / 1.5, dy) > r or cy + dy > ground + 1) continue;
                const cell_x: usize = @intFromFloat((dx + 40) / 2);
                const cell_y: usize = @intFromFloat((dy + 40) / 2);
                const hole = noise(cell_x * 5 + seed + k, cell_y * 3 + seed);
                if (hole < (u - 0.12) * 1.7) continue;
                c.put(cx + dx, cy + dy, kit.dust[band(dy, -r * 0.35, r * 0.2)]);
            }
        }
    }
}

/// the grass laid flat or burnt along a cut: a dark seam with a lit edge that cools
pub fn furrow(c: Canvas, look: Look, x0: f64, x1: f64, age: usize, life: usize) void {
    if (age >= life) return;
    const u = float(age) / float(life);
    var x = x0;
    while (x <= x1) : (x += 1) {
        const cell: usize = @intFromFloat(@max(0, x));
        if (noise(cell / 3, 21) < (u - 0.35) * 1.6) continue;
        const wave: f64 = if (noise(cell / 4, 5) > 0.5) 1 else 0;
        c.put(x, ground + 1 + wave, if (u < 0.25) look.ramp[1] else .rust);
        c.put(x, ground + 2 + wave, .wine);
        if (cell % 5 == 0) c.put(x, ground + wave, .lime);
    }
}
