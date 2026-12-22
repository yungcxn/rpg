//! the loose wheel: the flywheel on a cable, bowled, whipped over, then it drags him through them

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("kit.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;

const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 7 },
    .{ .move = "tl_wheel", .frame = 0, .hold = 15 },
    .{ .move = "tl_wheel", .frame = 1, .hold = 6, .go = -3, .out = .cubic },
    .{ .move = "tl_wheel", .frame = 2, .hold = 10, .go = 9, .out = .quart },
    .{ .move = "tl_wheel", .frame = 3, .hold = 4, .go = -1 },
    .{ .move = "tl_wheel", .frame = 4, .hold = 7, .go = -2 },
    .{ .move = "tl_wheel", .frame = 2, .hold = 8, .go = 2 },
    .{ .move = "tl_wheel", .frame = 5, .hold = 22, .go = -4, .out = .cubic },
    .{ .move = "tl_wheel", .frame = 6, .hold = 17, .go = 104, .out = .cubic },
    .{ .move = "tl_wheel", .frame = 7, .hold = 10, .go = 4, .out = .cubic },
} ++ cyborg_ideas.stand("idle", 3);

fn at_key(index: usize) usize {
    return cyborg_ideas.start_of(&keys, index);
}

const shown_at = at_key(1);
const bowl_at = at_key(3);
const yank_at = at_key(5);
const slam_at = at_key(6);
const burn_at = at_key(7);
const go_at = at_key(8);
const home_at = at_key(9);
const radius = 6;
const first = 82;
const second = 128;
const bitten = bowl_at + 4;
const slammed = slam_at + 2;

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(28, &keys);
    const layer = try kit.fresh(cast);
    const rut = poses[burn_at + 10].x + 20;
    const met = [2]usize{ passed(poses, first + 4), passed(poses, second) };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const hand = kit.hand_of(cast, pose, .{});
        const wheel = place(poses, t, hand);
        const heat = pick: {
            if (t < burn_at) break :pick 0;
            if (t < go_at) break :pick float(t - burn_at) / 8;
            break :pick @max(
                0,
                3 - float(t -| (home_at - 4)) / 3,
            );
        };
        furrow(c, rut, wheel[0], t);
        if (heat > 1 and t < home_at + 4) kit.glow(c, wheel[0], 8 + heat * 6, .sand);
        for ([2]f64{ first, second }, met, 0..) |home, hit, which| {
            var mob: kit.Mob = .{};
            var x = home;
            if (which == 0) {
                if (since(t, bitten)) |age| if (age < 10) {
                    mob = .{ .hurt = age / 3 % 2, .flash = age < 2 };
                    x += 5 * ease.out(.cubic, float(age) / 8) + float(age % 2);
                } else {
                    x += 5;
                };
                if (since(t, slammed)) |age| if (age < 9) {
                    mob = .{ .hurt = age / 3, .flash = age < 2 };
                };
            }
            if (since(t, hit)) |age| {
                const way: f64 = if (which == 0) -0.7 else 2.6;
                const up = kit.toss(float(age), 4.4, 0.42);
                mob = .{
                    .lift = up,
                    .hurt = if (up > 0) @min(1, age / 4) else null,
                    .flash = age < 2,
                    .flip = up <= 0 or age / 4 % 2 == 0,
                };
                x += way * @min(float(age), 24);
            }
            try kit.crab(c, cast, t, x, mob);
        }
        if (t >= go_at and t < home_at) wake(c, poses, t);
        plume(c, t, rut);
        const shiver: f64 = if (t > burn_at + 9 and t < go_at) float(t % 2) else 0;
        var stood = pose;
        stood.x += shiver;
        kit.figure(c, cast, stood, .{});
        const socket = [2]f64{ hand[0] + shiver, hand[1] };
        if (t >= shown_at and t < home_at + 7) {
            arm_open(layer, socket, t);
            kit.lay(c, layer, .ink, 63);
            if (t >= shown_at + 9) cable(c, socket, wheel, t);
            disc(layer, wheel, t, heat);
            kit.lay(c, layer, .ink, 63);
        }
        strikes(c, layer, wheel, t, met);
    }
}

fn passed(poses: [cyborg_ideas.frames]kit.Pose, x: f64) usize {
    for (go_at..home_at) |t| if (poses[t].x + 26 >= x) return t;
    return home_at;
}

fn place(poses: [cyborg_ideas.frames]kit.Pose, t: usize, hand: [2]f64) [2]f64 {
    const low = ground - radius + 1;
    if (t < shown_at + 9) return .{
        hand[0] + 4 * @min(1, float(t -| shown_at) / 6),
        hand[1] - 2,
    };
    if (t < bowl_at - 6) {
        const u = @min(1, float(t - shown_at - 8) / 4);
        const start = [2]f64{ hand[0] + 4, hand[1] - 2 };
        const bounce: f64 = if (t == shown_at + 13) 2 else 0;
        return .{ start[0] + 4 * u, start[1] + (low - start[1]) * u * u - bounce };
    }
    if (t < bowl_at) return .{ hand[0] - 5, @min(low, hand[1] + 3) };
    if (t < yank_at) {
        const u = @min(1, float(t - bowl_at + 1) / 5);
        return kit.mix(.{ hand[0] + 4, low }, .{ first - 8 + 4 * u, low }, u);
    }
    const struck = [2]f64{ first + 6, ground - 15 };
    if (t < burn_at - 3) {
        const from = [2]f64{ first - 5, low };
        const u = float(t - yank_at) / float(slammed - yank_at);
        if (u >= 1) return .{ struck[0], struck[1] + float((t - slammed) % 2) };
        const back = kit.bend(from, .{ hand[0] - 12, 14 }, .{ hand[0] + 16, 4 }, @min(1, u * 1.5));
        if (u < 0.667) return back;
        return kit.bend(.{ hand[0] + 16, 4 }, .{ first - 4, 2 }, struck, (u - 0.667) * 3);
    }
    if (t < go_at) {
        const u = @min(1, float(t + 4 - burn_at) / 6);
        const spot = [2]f64{ poses[burn_at + 10].x + 20, low };
        const sunk = @min(2, float(t -| burn_at) / 9);
        const at = kit.bend(struck, .{ first - 14, 26 }, spot, u);
        return .{ at[0] + float(t % 2) * u, at[1] + sunk };
    }
    if (t < home_at) return .{ poses[t].x + 24 + 4 * float(@min(t - go_at, 4)) / 4, low };
    const u = float(t - home_at) / 7;
    return kit.bend(.{ poses[home_at].x + 24, low }, .{ hand[0] + 20, 22 }, hand, u * u);
}

fn arm_open(c: Canvas, hand: [2]f64, t: usize) void {
    const u = @min(1, float(t - shown_at + 1) / 5);
    const shut = if (t > home_at + 4) 0.4 else u;
    for ([2]f64{ -1, 1 }) |side| {
        const a = [2]f64{ hand[0] - 3, hand[1] + side };
        const b = [2]f64{ hand[0] + 3 * shut, hand[1] + side * (1 + 2.6 * shut) };
        kit.bar(c, a, b, 2, 1, &.{ .sky, .purple });
    }
    c.put(hand[0] - 1, hand[1], .sand);
}

fn cable(c: Canvas, hand: [2]f64, wheel: [2]f64, t: usize) void {
    var via = kit.mix(hand, wheel, 0.5);
    if (t < bowl_at) via[1] += 4;
    if (t >= bowl_at and t < yank_at) via[1] -= 6 - @min(6, float(t - bowl_at));
    if (t >= yank_at and t < slammed) via = .{ via[0] - 6, @max(3, via[1] - 12) };
    if (t >= slammed and t < burn_at) via[1] -= 5;
    if (t >= burn_at and t < go_at) via[1] += @sin(float(t) * 2.4);
    kit.rope(c, hand, via, wheel, t, .navy, if (t >= burn_at) .sand else .sky);
}

// a toothed rim, three spokes that run to arcs once it is fast, red to white hot
fn disc(c: Canvas, at: [2]f64, t: usize, heat: f64) void {
    const grown = @min(1, float(t - shown_at + 1) / 5);
    const r = radius * grown;
    const fast = heat > 0.6 or (t >= bowl_at and t < burn_at);
    const turn = float(t) * @as(f64, if (fast) 0.9 else 0.35);
    const warm: usize = @intFromFloat(@min(3, heat));
    const rim = [4]kit.Color{ .sky, .orange, .sand, .snow };
    const low = [4]kit.Color{ .purple, .rust, .orange, .sand };
    var dy: f64 = -r - 1;
    while (dy <= r + 1) : (dy += 1) {
        var dx: f64 = -r - 1;
        while (dx <= r + 1) : (dx += 1) {
            const d = std.math.hypot(dx, dy);
            const a = std.math.atan2(dy, dx) + turn;
            // saw teeth raked back; hot, they are tongues of fire
            const rake = @mod(a, kit.tau / 7.0) / (kit.tau / 7.0);
            const teeth: f64 = if (fast) 1.6 else 0.9;
            if (d > r + 0.1 + teeth * rake) continue;
            const thick: f64 = if (fast) 0.6 else 0;
            const bent = if (fast) a - d * 0.32 else a;
            const spoke = @mod(bent, kit.tau / 3.0) < 1.5 / @max(d, 1) + thick;
            const lit = dx + dy < 1;
            const color: kit.Color = pick: {
                if (d > r - 1.8) break :pick (if (lit) rim[warm] else low[warm]);
                if (d < 1.6) break :pick .sand;
                if (spoke) break :pick (if (fast) low[warm] else .sky);
                if (fast) break :pick low[warm -| 1];
                break :pick .navy;
            };
            c.put(at[0] + dx, at[1] + dy, color);
        }
    }
    if (grown >= 1) c.put(at[0] - 3, at[1] - 4, .snow);
}

// the trench it stands and runs in, glowing behind it, then dark earth
fn furrow(c: Canvas, from: f64, to: f64, t: usize) void {
    const age = since(t, burn_at + 3) orelse return;
    const end = pick: {
        if (t < go_at) break :pick from + 3;
        if (t < home_at) break :pick to;
        break :pick second + 34;
    };
    var x = from - @min(7, float(age) / 2);
    while (x < end) : (x += 1) {
        const lead = end - x;
        const old = if (t < go_at) 0 else float(t - go_at) - (x - from) / 7;
        if (old > 44 + 14 * kit.noise(@intFromFloat(x), 3)) continue;
        const wob = @round(kit.noise(@intFromFloat(x / 3), 8));
        const fresh_cut = t < home_at and lead < 26;
        c.put(x, ground, pick: {
            if (fresh_cut and lead < 12) break :pick .sand;
            if (fresh_cut) break :pick .orange;
            break :pick .wine;
        });
        c.put(x, ground + 1, if (fresh_cut) .rust else .ink);
        if (wob > 0) c.put(x, ground - 1, .rust);
        if (@mod(x, 5) < 2) c.put(x, ground + 2, .rust);
    }
}

// torn streaks along the ground behind his heels
fn wake(c: Canvas, poses: [cyborg_ideas.frames]kit.Pose, t: usize) void {
    const pose = poses[t];
    const slow = pose.x - poses[t - 1].x;
    for (0..7) |k| {
        const y = ground - 2 - float(k) * 2.6;
        const long = slow * (1 + 1.6 * kit.noise(k + t / 2, 6));
        if (long < 4) continue;
        const x = pose.x - 8 - 5 * kit.noise(k, t);
        c.line(x - long, y, x, y, &.{if (k % 3 == 0) .snow else .sand});
    }
}

// the burn out: a rooster tail of earth and fire thrown back over him
fn plume(c: Canvas, t: usize, rut: f64) void {
    for (0..18) |back| {
        const born = t -| back;
        if (born < burn_at + 3 or born >= go_at + 6) continue;
        const power = @min(1, float(born - burn_at) / 14);
        const x = if (born < go_at) rut else rut + 7 * float(born - go_at);
        if (born % 2 == 0) kit.clods(c, .{ x - 5, ground - 2 }, back, born, .{
            .n = 2,
            .up = 2 + 3 * power,
            .out = 0.5,
            .lean = -1.2 - 1.6 * power,
            .rest = 3,
            .grass = true,
        });
        kit.sparks(c, .{ x - 3, ground - 1 }, back, born, .{
            .n = 2 + @as(usize, @intFromFloat(power * 3)),
            .aim = -158,
            .fan = 16,
            .speed = 4 + 5 * power,
            .life = 11,
        });
        const drift = x - 10 - float(back) * 1.6;
        if (born % 3 == 0) kit.puff(c, drift, ground - 3, 2 + 2.4 * power, back, 16, born);
    }
}

fn strikes(c: Canvas, layer: Canvas, wheel: [2]f64, t: usize, met: [2]usize) void {
    if (since(t, shown_at + 5)) |age| kit.click(c, wheel, age + 1, .snow);
    if (since(t, shown_at + 12)) |age| kit.clods(c, .{ wheel[0], ground }, age, 3, .{
        .n = 4,
        .up = 1.3,
        .out = 0.8,
        .rest = 4,
    });
    // grinding on the first
    for (0..11) |back| {
        const born = t -| back;
        const turning = (born >= bowl_at and born < yank_at);
        const pressed = born >= slammed and born < burn_at - 3;
        if (!turning and !pressed) continue;
        const spot = if (pressed) [2]f64{ first + 4, ground - 12 } else [2]f64{
            @min(wheel[0], first - 4) + 5,
            if (born >= bitten) ground - 5 else ground,
        };
        const flat = [2]f64{ first - 30 + 5 * float(@min(6, born -| bowl_at)), ground };
        kit.sparks(c, if (born < bitten) flat else spot, back, born, .{
            .n = 3,
            .aim = if (pressed) -130 else -155,
            .fan = 32,
            .speed = 4.5,
        });
    }
    if (since(t, slammed)) |age| {
        kit.burst(layer, .{ first + 5, ground - 11 }, age, 4, 15, &kit.hot);
        kit.lay(c, layer, .rust, ground + 2);
    }
    for (met, [2]f64{ first + 4, second }, 0..) |hit, x, k| if (since(t, hit)) |age| {
        kit.burst(layer, .{ x, ground - 8 }, age, 2 + k, 21, &kit.hot);
        kit.lay(c, layer, .rust, ground + 2);
        const spot = [2]f64{ x, ground - 6 };
        kit.sparks(c, spot, age, 40 + k, .{ .n = 9, .aim = -60, .fan = 60, .speed = 7 });
        const torn: kit.Clods = .{ .n = 6, .up = 3.4, .lean = 0.8, .grass = true };
        kit.clods(c, .{ x, ground }, age, 30 + k, torn);
    };
    if (since(t, home_at + 7)) |age| kit.click(c, wheel, age, .snow);
    if (since(t, home_at)) |age| for (0..3) |k| kit.puff(
        c,
        second + 22 - float(k) * 7 + float(age) * 0.3,
        ground - 2,
        3,
        age + k * 2,
        18,
        k,
    );
}
