//! the wrist saw: the hand spins, the blade is a round saw he leans into the crab

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const wind = 1;
const grind_beats = grinding(9);
const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_saw", .frame = 0, .hold = 8, .lean = -5, .go = -3 },
    .{ .move = "hv_saw", .frame = 1, .hold = 14, .lean = 2 },
    .{ .move = "hv_saw", .frame = 2, .hold = 5, .go = 20, .lean = 8, .out = .quart },
} ++ grind_beats ++ [_]hew.Beat{
    .{ .move = "hv_saw", .frame = 5, .hold = 8, .go = -15, .lift = 9, .lean = -7, .out = .cubic },
    .{ .move = "hv_saw", .frame = 5, .hold = 5, .go = -7, .lean = -4 },
    .{ .move = "hv_saw", .frame = 6, .hold = 11, .go = -7, .lean = 5, .out = .cubic },
} ++ hew.rest(3);

fn grinding(comptime count: usize) [count]hew.Beat {
    var out: [count]hew.Beat = undefined;
    for (&out, 0..) |*beat, i| beat.* = .{
        .move = "hv_saw",
        .frame = if (i % 2 == 0) 3 else 4,
        .hold = 4,
        .go = 1.3,
        .lean = 8 + float(i) * 0.5,
    };
    return out;
}

const spin_from = hew.start_of(&beats, 2);
const bite = hew.start_of(&beats, 4) - 2;
const kick = hew.start_of(&beats, 4 + grind_beats.len);
const landed = hew.start_of(&beats, 6 + grind_beats.len);
const stopped = landed + 14;
const stand_x = 102.0;
const full = 13.0;
const rod = 9.0;

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(44, &beats);
    const bitten = hew.hand(cast, poses[bite + 6], "hand");
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const at = hew.hand(cast, pose, "hand");
        const spinning = t >= spin_from and t < stopped;
        const out_far = rod * hew.part(t, spin_from + 4, 6) * (1 - hew.part(t, landed + 4, 6));
        const hub = [2]f64{ @round(at[0] + out_far), @round(at[1] - out_far * 0.25) };
        const grown = hew.eased(.cubic, t, spin_from + 2, 12);
        const slowed = hew.part(t, kick + 6, stopped - kick - 6);
        const grinds = t >= bite and t < kick;
        if (t >= bite and t < kick + 10) {
            const hot = if (grinds) 0.75 + 0.25 * hew.noise(t / 2, 4) else 1 - hew.part(
                t,
                kick,
                10,
            );
            hew.glow(c, hub[0] + 6, 34, hot);
        }
        furrow(c, t, bitten[0] + rod);
        crab(c, cast, t, hub);
        if (spinning) {
            const top = try hew.sheet(cast, c);
            wheel(top, hub, full * grown, t, slowed);
            hew.lay(c, top, if (grown > 0.5) .wine else null);
        }
        hew.body(c, cast, pose, null);
        if (out_far > 1) {
            c.line(at[0], at[1], hub[0], hub[1], &.{ .ink, .sky, .blue, .ink });
            c.disc(hub[0], hub[1], 1.9, .ink, 1);
            c.disc(hub[0], hub[1], 1, .snow, 1);
        }
        if (!spinning) try hew.blade(c, cast, at, hew.over_shoulder, 14);
        for (0..18) |k| if (since(t, bite + k * 2)) |age| {
            if (bite + k * 2 >= kick) break;
            const wound = [2]f64{ bitten[0] + rod + 10, bitten[1] - 3 + float(k % 3) };
            hew.spray(c, .{
                .x = wound[0],
                .y = wound[1],
                .age = age,
                .count = 15,
                .ramp = &.{ .snow, .sand, .sand, .orange, .red, .wine },
                .deg = -126,
                .fan = 17,
                .speed = 6.2,
                .fall = 0.24,
                .life = 15,
                .seed = k,
            });
            if (k % 2 == 0) hew.spray(c, .{
                .x = bitten[0] + rod - 2,
                .y = ground,
                .age = age,
                .count = 3,
                .deg = -150,
                .fan = 22,
                .speed = 2.6,
                .life = 18,
                .bit = .clod,
                .seed = k + 50,
            });
        };
        if (since(t, kick)) |age| {
            hew.splinters(c, .{ stand_x - 6, bitten[1] - 4 }, age, -30, 17, 3);
            hew.spray(c, .{
                .x = stand_x - 6,
                .y = bitten[1] - 4,
                .age = age,
                .count = 16,
                .deg = -80,
                .fan = 90,
                .speed = 4.6,
                .life = 22,
                .seed = 90,
            });
        }
        if (since(t, landed)) |age| hew.dust(c, pose.x + 4, age, 1, 3, 8);
        if (since(t, bite + 1)) |age| hew.dust(c, bitten[0] - 2, age, -1, 3, 5);
        if (since(t, fell)) |age| hew.dust(c, stand_x + 46, age, 0, 3.4, 2);
    }
}

const fell = kick + 17;

// held on the teeth it shakes and glows along the cut, then the saw throws it, end over end
fn crab(c: Canvas, cast: hew.Cast, t: usize, hub: [2]f64) void {
    if (since(t, kick)) |age| {
        const u = hew.part(t, kick, 17);
        const again = hew.part(t, fell, 9);
        hew.crab(c, cast, t, .{
            .x = stand_x + 6 + 36 * u + 8 * again,
            .lift = 31 * 4 * u * (1 - u) + 5 * 4 * again * (1 - again),
            .turn = u * hew.tau * 1.5 + again * std.math.pi,
            .hurt = 1,
            .solid = if (age < 2) .snow else null,
        });
        return;
    }
    const deep = hew.part(t, bite, kick - bite);
    const held = t >= bite;
    const shake: f64 = if (held and t % 2 == 0) 1 else 0;
    const x = stand_x + deep * 6 + shake;
    hew.crab(c, cast, t, .{
        .x = x,
        .hurt = if (held) (t / 3) % 3 else null,
        .turn = -deep * 0.32,
        .lift = deep * 3,
        .solid = if (held and t < bite + 2) .snow else null,
    });
    if (!held) return;
    const long = 4 + deep * 9;
    c.line(hub[0] + 9, hub[1] - 2, hub[0] + 9 + long, hub[1] - 4 - deep * 3, &.{
        .orange,
        .sand,
        .orange,
    });
    c.line(hub[0] + 9, hub[1] - 2, hub[0] + 7 + long * 0.8, hub[1] - 4 - deep * 3, &.{.snow});
}

fn furrow(c: Canvas, t: usize, x: f64) void {
    const age = since(t, bite) orelse return;
    const long = 5 + 9 * hew.part(t, bite, kick - bite);
    const gone = hew.part(t, 118, 13);
    var d: f64 = -long;
    while (d < 6) : (d += 1) {
        if (!Canvas.keep_at(x + d, ground, 1.05 - gone)) continue;
        c.put(x + d, ground + 1, .ink);
        c.put(x + d, ground + 2, if (age < 40 and d > -3) .rust else .wine);
        if (@mod(d, 3) == 0) c.put(x + d, ground, .wine);
    }
}

const teeth = 7;

fn wheel(c: Canvas, at: [2]f64, r: f64, t: usize, slowed: f64) void {
    const ran = float(t - spin_from);
    // it winds up over the first frames and runs down after the kick
    const quick = 0.045 * @min(ran, 12) * @min(ran, 12) + 1.13 * @max(0, ran - 12);
    const spin = quick * (1 - slowed * 0.25);
    const arc = hew.tau * @min(1, 0.12 + ran / 13) * (1 - slowed * 0.86);
    var dy = @floor(-r - 4);
    while (dy <= r + 4) : (dy += 1) {
        if (at[1] + dy > ground + 1) break;
        var dx = @floor(-r - 4);
        while (dx <= r + 4) : (dx += 1) {
            const far = std.math.hypot(dx, dy);
            if (far < 2.5) continue;
            // it turns against the clock: up at the crab
            const a = @mod(std.math.atan2(dy, dx) + spin, hew.tau);
            if (a > arc) continue;
            const pitch = @mod(a * teeth / hew.tau, 1);
            const hook = (1 - pitch) * (1 - pitch) * 4 * @min(1, r / full);
            const rim = r - 1.5 + hook;
            if (far > rim) continue;
            const depth = rim - far;
            const x = at[0] + dx;
            const y = at[1] + dy;
            if (depth < 2.2 + hook * 0.5) {
                c.put(x, y, .snow);
            } else if (depth < 3.6 + hook * 0.6) {
                c.put(x, y, .pink);
            } else if (depth < 5.4 + hook * 0.4) {
                c.put(x, y, .red);
            } else {
                const vane = @mod((a + far * 0.16) * 3 / hew.tau, 1);
                if (vane < 0.45) {
                    c.put(x, y, if (vane < 0.2) .pink else .red);
                } else if (Canvas.keep_at(x, y, 0.5)) c.put(x, y, .wine);
            }
        }
    }
}
