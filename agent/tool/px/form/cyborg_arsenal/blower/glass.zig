//! the glass pipe's matter: the pipe, molten threads, coats, bubbles, splinters, the poured sheet

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const gilding = @import("gilding.zig");

const Color = kit.Color;
const float = kit.float;
const since = kit.since;
const ground = kit.ground;

pub const melt = [_]Color{ .snow, .sand, .orange, .red };
pub const warm = [_]Color{ .snow, .peach, .pink, .purple };
pub const cool = [_]Color{ .snow, .sky, .blue, .navy };

/// 1 runs, 0 is hard
pub fn ramp_of(heat: f64) []const Color {
    if (heat > 0.55) return &melt;
    return if (heat > 0.15) &warm else &cool;
}

pub fn cooling(t: usize, from: usize, over: f64) f64 {
    return @max(0, 1 - float(t -| from) / over);
}

const Aims = struct { move: []const u8, degrees: []const f64 };
const aims = [_]Aims{
    .{ .move = "gl_lash", .degrees = &.{
        10, 160, -4, -120, -50, -150, 0, -84, -24, -104, -40, -8, 28, -12,
    } },
    .{ .move = "gl_blow", .degrees = &.{ -38, 5, 5, -48, 4, -24, 0, 130, -2 } },
    .{ .move = "gl_bat", .degrees = &.{
        -50, 6, 190, 0, -40, 130, -62, -150, 14, 150, -108,
    } },
    .{ .move = "gl_far", .degrees = &.{ 2, 2, 2, 2, 20, 150 } },
    .{ .move = shouldered, .degrees = &.{ -156, -160, -156, -160, -148, -158, -70 } },
};

const pipe_long = 12;
const shouldered = "gl_easy";
/// of its frames the last one: the pipe on its way up to the shoulder or down from it
pub const lifts = 6;

fn over_shoulder(pose: kit.Pose) bool {
    return cyborg_ideas.is(pose.move, shouldered) and pose.frame != lifts;
}

/// one frame of a scene: he, his pipe, and what is drawn on
pub const Scene = struct {
    cast: kit.Cast,
    c: Canvas,
    layer: Canvas,
    t: usize,
    pose: kit.Pose,
    how: kit.Stand = .{},
    level: usize = 1,
    hand: [2]f64,
    aim: f64,
    tip: [2]f64,
    // shorter when it points at us or away
    long: f64 = pipe_long,

    pub fn at(cast: kit.Cast, c: Canvas, layer: Canvas, t: usize, pose: kit.Pose) Scene {
        return lifted(cast, c, layer, t, pose, .{});
    }

    pub fn lifted(
        cast: kit.Cast,
        c: Canvas,
        layer: Canvas,
        t: usize,
        pose: kit.Pose,
        how: kit.Stand,
    ) Scene {
        var hand = kit.hand_of(cast, pose, how);
        // it lies over the shoulder, his hand on its near end
        if (over_shoulder(pose)) hand[0] -= 6;
        var aim: f64 = 20;
        for (aims) |known| if (cyborg_ideas.is(pose.move, known.move)) {
            aim = known.degrees[pose.frame];
        };
        if (how.flip) aim = 180 - aim;
        const tip = kit.polar(hand, aim, pipe_long);
        return .{
            .cast = cast,
            .c = c,
            .layer = layer,
            .t = t,
            .pose = pose,
            .how = how,
            .hand = hand,
            .aim = aim,
            .tip = tip,
        };
    }

    /// the wrist turned: the pipe at another angle than the pose's
    pub fn point(s: *Scene, aim: f64) void {
        s.aim = aim;
        s.tip = kit.polar(s.hand, aim, s.long);
    }

    pub fn idles(s: Scene) bool {
        return cyborg_ideas.is(s.pose.move, "idle");
    }

    pub fn him(s: Scene, gob: f64, heat: f64) void {
        // it goes behind his head
        const back = cyborg_ideas.is(s.pose.move, shouldered);
        if (back) s.pipe(gob, heat);
        kit.figure(s.c, s.cast, s.pose, s.how);
        if (!back and !s.idles()) s.pipe(gob, heat);
    }

    /// his body is drawn there
    pub fn covers(s: Scene, x: usize, y: usize) bool {
        const rig = s.cast.rig(s.pose.move);
        const across = float(x) - @round(s.pose.x - rig.spec.center);
        const down = float(y) - @round(ground - s.how.lift - rig.spec.ground);
        const rows = rig.frames[s.pose.frame];
        if (down < 0 or across < 0 or down >= float(rows.len)) return false;
        const row = rows[@intFromFloat(down)];
        if (across >= float(row.len)) return false;
        const index = row[@intFromFloat(across)];
        return index != 0 and index != art.Grid.hole;
    }

    /// steel in three lengths, a brass ring at each, the melt at its mouth
    fn pipe(s: Scene, gob: f64, heat: f64) void {
        for (0..3) |k| {
            const from = kit.polar(s.hand, s.aim, s.long / 3 * float(k) - 2);
            const to = kit.polar(s.hand, s.aim, s.long / 3 * float(k + 1));
            const wide = 3 - 0.6 * float(k);
            kit.bar(s.layer, from, to, wide, wide - 0.4, &.{ .sky, .purple });
            s.layer.put(from[0], from[1], .sand);
        }
        if (gob > 0) {
            const ramp = ramp_of(heat);
            const sag = 1 + @sin(float(s.t) * 0.4) * 0.6;
            const at_mouth = kit.polar(s.hand, s.aim, s.long + gob * 0.5);
            s.layer.disc(at_mouth[0], at_mouth[1] + sag, gob, ramp[3], 1);
            s.layer.disc(at_mouth[0], at_mouth[1] + sag * 0.6, gob * 0.8, ramp[2], 1);
            s.layer.disc(at_mouth[0] - 0.4, at_mouth[1], gob * 0.55, ramp[1], 1);
            s.layer.put(at_mouth[0] - 1, at_mouth[1] - 1, .snow);
        }
        kit.lay(s.c, s.layer, .ink, 63);
    }

    /// the breath drawn in past the pipe
    pub fn breath(s: Scene) void {
        for (0..6) |k| {
            const run = float((s.t + k * 3) % 9);
            const steep = 2 - float(k);
            const y = s.tip[1] - 12 + float(k) * 4 + run * steep * 0.5;
            const x = s.tip[0] + 32 - run * 3.4;
            const tone: Color = if (k % 2 == 0) .snow else .sand;
            s.c.line(x, y, x + 5, y - steep * 0.8, &.{tone});
        }
    }

    /// drops of melt fall off the mouth and hiss out
    pub fn drip(s: Scene, from: usize, to: usize) void {
        for (0..16) |back| {
            const born = s.t -| back;
            if (born <= from or born >= to or born % 5 != 0) continue;
            const y = s.tip[1] + 3 + 0.35 * float(back * back);
            if (y < ground) {
                s.c.put(s.tip[0], y, .sand);
                s.c.put(s.tip[0], y - 1, .orange);
            } else {
                const tone: Color = if (back < 13) .orange else .rust;
                form_fx.oval(s.c, s.tip[0], ground + 1, 2, 1, tone, 1);
            }
        }
    }
};

pub const Run = struct {
    a: [2]f64,
    via: [2]f64,
    b: [2]f64,
    // the beads' travel
    t: f64,
    fat: f64 = 1,
    heat: f64,
    // frames since it began to break, link by link from the pipe's end on
    broken: f64 = 0,
    level: usize = 1,
};

const links = 9;

/// a run of glass: thick at its far end, beads travelling down it; set, it breaks into links
pub fn strand(layer: Canvas, run: Run) void {
    const ramp = ramp_of(run.heat);
    const veins = gilding.threads(run.level, run.heat);
    // the threads last, or the next bit of glass covers them
    for ([2]bool{ false, true }) |threaded_now| {
        if (threaded_now and veins.len == 0) break;
        var u: f64 = 0;
        while (u <= 1) : (u += 0.004) {
            var p = kit.bend(run.a, run.via, run.b, u);
            const link = @floor(u * links);
            const loose = @max(0, run.broken - link * 0.8);
            if (loose > 0) {
                const along = u * links - link;
                if (along < 0.16 + loose * 0.05) continue;
                const tilt: f64 = if (@mod(link, 2) < 1) 1 else -1;
                p[1] += 0.3 * loose * loose + tilt * (along - 0.5) * loose;
                if (p[1] > ground + 1) {
                    if (loose > 7) continue;
                    p[1] = ground + 1;
                }
            }
            if (p[1] > ground + 1) continue;
            const swollen = @max(0, @sin(u * 26 - run.t)) * 1.4;
            const wide = 1.4 + (3.6 * u * u + swollen) * run.fat;
            if (threaded_now) {
                for (veins, 0..) |tone, k| {
                    const turn = u * 38 - run.t * 0.7 + float(k) * std.math.pi;
                    if (@cos(turn) > -0.4) layer.put(p[0], p[1] + @sin(turn) * wide * 0.32, tone);
                }
                continue;
            }
            layer.disc(p[0], p[1], wide / 2, ramp[if (u < 0.5) 2 else 1], 1);
            layer.put(p[0], p[1] - wide / 4, ramp[0]);
        }
    }
}

/// broken lines out of the struck spot, `run` 0 to 1 of their length
pub fn cracks(c: Canvas, from: [2]f64, run: f64, long: f64, n: usize) void {
    for (0..n) |k| {
        const aim = (float(k) - float(n - 1) / 2) * 32;
        const turn: f64 = if (k % 2 == 0) 26 else -24;
        var knee = kit.polar(from, aim, long * 0.45 * run);
        var end = kit.polar(knee, aim + turn, long * 0.55 * run);
        var twig = kit.polar(knee, aim - turn * 1.8, long * 0.3 * run);
        for ([_]*[2]f64{ &knee, &end, &twig }) |p| p[1] = @min(p[1], ground);
        c.line(from[0], from[1], knee[0], knee[1], &.{.snow});
        c.line(knee[0], knee[1], end[0], end[1], &.{.snow});
        if (run > 0.6) c.line(knee[0], knee[1], twig[0], twig[1], &.{.sky});
    }
}

/// one crack out of the touched spot: it runs on in bends and forks once
pub fn forked(c: Canvas, from: [2]f64, run: f64, long: f64) void {
    var p = from;
    var gone: f64 = 0;
    for ([_][2]f64{ .{ -60, 0.34 }, .{ -8, 0.2 }, .{ 34, 0.24 }, .{ -24, 0.22 } }, 0..) |leg, k| {
        const part = std.math.clamp((run - gone) / leg[1], 0, 1);
        if (part <= 0) break;
        const next = kit.polar(p, leg[0], long * leg[1] * part);
        c.line(p[0], p[1] + 1, next[0], next[1] + 1, &.{.navy});
        c.line(p[0], p[1], next[0], next[1], &.{.snow});
        if (k == 1 and run > gone) {
            const twig = kit.polar(p, 46, long * 0.38 * @min(1, (run - gone) / 0.4));
            c.line(p[0] - 1, p[1] + 1, twig[0] - 1, twig[1] + 1, &.{.navy});
            c.line(p[0], p[1], twig[0], twig[1], &.{.snow});
        }
        p = next;
        gone += leg[1];
    }
}

pub const Lobe = struct {
    at: [2]f64,
    rx: f64,
    ry: f64,
    // how far it has rolled: the threads in its wall turn with it
    roll: f64 = 0,
};

// the threads run round the ball in a slanted band, seen on its near side
fn threaded(tones: []const Color, at: [2]f64, d: f64, roll: f64) ?Color {
    if (d > 0.9) return null;
    const x = at[0] * @cos(roll) + at[1] * @sin(roll);
    const y = at[1] * @cos(roll) - at[0] * @sin(roll);
    for (tones, 0..) |tone, k| {
        const side: f64 = if (k == 0) 1 else -1;
        const band = side * (0.2 + 0.36 * @sqrt(@max(0, 1 - x * x))) + 0.16 * x;
        if (@abs(y - band) < 0.052) return tone;
    }
    return null;
}

fn depth(lobe: Lobe, x: f64, y: f64) f64 {
    return std.math.hypot((x - lobe.at[0]) / lobe.rx, (y - lobe.at[1]) / lobe.ry);
}

/// blown glass: one ball or several grown together, with a wall where two meet
pub fn ball(s: Scene, lobes: []const Lobe, heat: f64, neck: ?[2]f64) void {
    const ramp = ramp_of(heat);
    const set = heat <= 0.15;
    for (0..s.c.h) |y| for (0..s.c.w) |x| {
        const at = [2]f64{ float(x), float(y) };
        if (at[1] > ground + 1) continue;
        var best = lobes[0];
        var d: f64 = 99;
        var next: f64 = 99;
        for (lobes) |lobe| {
            const far = depth(lobe, at[0], at[1]);
            if (far < d) {
                next = d;
                d = far;
                best = lobe;
            } else next = @min(next, far);
        }
        if (d > 1) continue;
        const dx = (at[0] - best.at[0]) / best.rx;
        const dy = (at[1] - best.at[1]) / best.ry;
        const under = s.c.px[y * s.c.w + x];
        const grass = under == @backingInt(Color.green) or under == @backingInt(Color.lime);
        if (set and !grass) s.c.set(x, y, palette.cold[under]);
        // thick below where the glass runs together, a bright rim, light caught inside
        const low = dy > 0.55 and d > 0.72;
        const gilt = threaded(gilding.threads(s.level, heat), .{ dx, dy }, d, best.roll);
        if (next < 1 and next - d < 0.1) {
            s.layer.set(x, y, if (dy < 0) ramp[0] else ramp[1]);
        } else if (d > 0.9) {
            s.layer.set(x, y, if (dx + dy < -0.5) ramp[0] else ramp[1]);
        } else if (gilt) |tone| {
            s.layer.set(x, y, tone);
        } else if (low or d > 0.8 and dx > 0) {
            s.layer.set(x, y, ramp[2]);
        } else if (grass and Canvas.keep_at(at[0], at[1], if (set) 0.4 else 0.55)) {
            s.layer.set(x, y, ramp[if (dy < 0) 1 else 2]);
        }
    };
    for (lobes) |lobe| window(s.layer, lobe, ramp);
    if (neck) |mouth| {
        const first = lobes[0];
        const root = [2]f64{ first.at[0] - first.rx * 0.93, first.at[1] - first.ry * 0.1 };
        kit.bar(s.layer, mouth, root, 3, @min(6, first.rx), &.{ ramp[0], ramp[1], ramp[2] });
    }
    kit.lay(s.c, s.layer, ramp[3], ground + 2);
}

// the window mirrored in it, bent along the wall, and its small twin across
fn window(layer: Canvas, lobe: Lobe, ramp: []const Color) void {
    if (lobe.rx < 6) {
        layer.put(lobe.at[0] - lobe.rx * 0.4, lobe.at[1] - lobe.ry * 0.4, .snow);
        return;
    }
    for (0..10) |k| {
        if (k == 6) continue;
        const a = std.math.degreesToRadians(196 + 7.5 * float(k));
        for ([3]f64{ 0.62, 0.7, 0.77 }) |far| layer.put(
            lobe.at[0] + @cos(a) * lobe.rx * far,
            lobe.at[1] + @sin(a) * lobe.ry * far,
            .snow,
        );
        const b = std.math.degreesToRadians(30 + 4 * float(k));
        const twin = [2]f64{ @cos(b) * lobe.rx * 0.7, @sin(b) * lobe.ry * 0.7 };
        layer.put(lobe.at[0] + twin[0], lobe.at[1] + twin[1], ramp[0]);
    }
}

/// the frames of the break: a white torn disc, the cracks dark in it; then its rim, the foe in it
pub fn flash(s: Scene, at: [2]f64, size: f64, age: usize) void {
    if (age > 1) return;
    form_fx.ragged(s.layer, at[0], at[1], size, size * 0.16, .sky, 5, 1);
    form_fx.ragged(s.layer, at[0], at[1], size * 0.84, size * 0.2, .snow, 8, 1);
    const spot = [2]f64{ at[0] - size, at[1] + size * 0.25 };
    for ([_][3]f64{
        .{ -52, 0.8, -20 }, .{ -20, 1.25, 14 }, .{ 12, 1, -26 }, .{ 44, 0.5, 20 },
    }) |crack| {
        const knee = kit.polar(spot, crack[0], crack[1] * size);
        const end = kit.polar(knee, crack[0] + crack[2], size * 0.8);
        kit.bar(s.layer, spot, knee, 1.6, 1, &.{.blue});
        kit.bar(s.layer, knee, end, 1, 1, &.{.blue});
    }
    if (age == 1) for (0..s.layer.h) |y| for (0..s.layer.w) |x| {
        const far = std.math.hypot(float(x) - at[0], float(y) - at[1]) / size;
        const torn = 0.2 * form_fx.noise(x / 3, y / 3);
        if (far < 0.62 + torn) s.layer.px[y * s.layer.w + x] = 0;
    };
    kit.lay(s.c, s.layer, .navy, ground + 2);
}

pub const Shatter = struct {
    at: [2]f64,
    wall: f64 = 14,
    n: usize = 20,
    aim: f64 = 0,
    fan: f64 = 180,
    force: f64 = 1,
    seed: usize = 0,
    // the wall keeps its shape in pieces this long
    hang: usize = 0,
    // the hanging pieces go white and thick for two frames as they are thrown
    flares: bool = false,
    // drawn back to this point, melting, from the frame `turn` on
    home: ?[2]f64 = null,
    turn: usize = 14,
    // still hot when it bursts, set after so many frames in the air
    hot: f64 = 0,
    // one skin's own colours
    tones: ?[2]Color = null,
    // all as long and as fast, points outward, no weight: a ring that opens
    ring: bool = false,
};

const ring_lasts = 12;

/// splinters of the wall: long triangles that turn, catch the light, lie a while and go
pub fn shards(s: Scene, age: usize, how: Shatter) void {
    const live = float(age -| how.hang);
    for (0..how.n) |k| {
        const roll = k + how.seed * 31;
        const part = (float(k) + 0.5) / float(how.n) * 2 - 1;
        const uneven = 14 * kit.noise(roll, 2);
        const aim = how.aim + part * how.fan + if (how.ring) 0 else uneven;
        const own_speed = if (how.ring) 2.7 else 1.3 + 2.4 * kit.noise(roll, 6);
        const speed = own_speed * how.force;
        const start = kit.polar(how.at, aim, how.wall);
        const out = kit.polar(.{ 0, 0 }, aim, speed);
        const shiver: f64 = if (age < how.hang and (age + k) % 3 == 0) 1 else 0;
        var x = start[0] + out[0] * 7 * (1 - std.math.pow(f64, 0.87, live)) + shiver;
        const slowed = start[1] + out[1] * 7 * (1 - std.math.pow(f64, 0.87, live));
        const falls = start[1] + out[1] * live - (1.1 * live - 0.17 * live * live);
        const drop = if (how.ring) slowed else falls;
        const floor = ground + 1 + 2 * kit.noise(roll, 8);
        const lies = drop >= floor;
        var y = @min(drop, floor);
        var heat = if (how.hot > 0) @max(0, 1 - live / how.hot) else 0;
        var spin = aim + 90 + (if (lies) 0 else live * 26 * (kit.noise(roll, 4) - 0.3));
        var flat = lies;
        if (how.ring) spin = aim;
        if (how.home) |home| if (since(age, how.turn + k % 5)) |way| {
            const u = float(way) / 8;
            if (u >= 1) continue;
            // one stream: all of them over the same spot, then down into the mouth
            const over = [2]f64{ home[0] + 30, home[1] - 22 };
            const p = kit.bend(.{ x, y }, over, home, u * (0.4 + 0.6 * u));
            x = p[0];
            y = p[1];
            heat = u;
            spin = std.math.radiansToDegrees(std.math.atan2(home[1] - y, home[0] - x));
            flat = false;
        };
        if (lies and how.home == null and live - 10 > 10 + 8 * kit.noise(roll, 1)) continue;
        const thins = how.ring and how.home == null;
        const left = if (thins) 1 - live / ring_lasts else 1;
        if (left <= 0.15) continue;
        const ray: f64 = if (k % 2 == 0) 14 else 9;
        const own_long = if (how.ring) ray * @max(0.5, left) else 3 + 6 * kit.noise(roll, 5);
        const long = own_long * @as(f64, if (flat) 0.6 else 1);
        const a = kit.polar(.{ x, y }, if (flat) 4 else spin, long / 2);
        const b = kit.polar(.{ x, y }, if (flat) 184 else spin + 180, long / 2);
        const ramp = ramp_of(heat);
        const flare = how.flares and age >= how.hang and age < how.hang + 2;
        const opens = how.ring and age < 2;
        const glint = flare or opens or !how.ring and (age + k * 3) % 7 < 2;
        const thick: f64 = if (flare) 5.5 else 3.4 * left;
        const wide = if (flat) 1 else thick;
        if (how.tones) |own| {
            const middle = kit.mix(a, b, 0.4);
            const both: []const Color = if (glint) &.{.snow} else &own;
            kit.bar(s.layer, middle, a, wide + 0.6, 0.8, both);
            kit.bar(s.layer, middle, b, wide + 0.6, 0.8, both);
            continue;
        }
        if (s.level == 3 and k % 3 == 1) {
            // ruby: pointed at both ends
            const ruby: []const Color = if (glint) &.{.snow} else &.{ .pink, .red };
            const middle = kit.mix(a, b, 0.4);
            kit.bar(s.layer, middle, a, wide + 0.8, 0.8, ruby);
            kit.bar(s.layer, middle, b, wide + 0.8, 0.8, ruby);
            continue;
        }
        const gilt = s.level > 1 and k % 3 != 1;
        const edged = [3]Color{ ramp[1], ramp[2], if (heat > 0.55) .rust else .sand };
        const matte: []const Color = if (gilt) &edged else ramp[1..3];
        const tones = if (glint) ramp[0..1] else matte;
        kit.bar(s.layer, a, b, if (gilt and !flat) wide + 0.8 else wide, 0.8, tones);
    }
    // level 3 throws the most: none of it over his face
    if (s.level == 3) return gilding.lay_behind(s, .navy, .him);
    kit.lay(s.c, s.layer, .navy, 62);
}
