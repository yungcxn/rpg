//! the nailer: tack, tack, the crab is nailed to the grass; the last nail brings the ground up

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const slash = @import("../../slash.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("kit.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;

const move = "tl_nailer";
const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = move, .frame = 0, .hold = 17 },
    .{ .move = move, .frame = 1, .hold = 6, .go = 12, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 6, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 1, .hold = 5, .go = 4, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 5, .go = -2, .out = .cubic },
    .{ .move = move, .frame = 1, .hold = 5, .go = 2, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 13, .go = -8, .out = .cubic },
    .{ .move = move, .frame = 3, .hold = 14, .go = -1 },
    .{ .move = move, .frame = 4, .hold = 4, .go = 5, .out = .quart },
    .{ .move = move, .frame = 5, .hold = 24 },
} ++ cyborg_ideas.stand("idle", 2);

fn at_key(index: usize) usize {
    return cyborg_ideas.start_of(&keys, index);
}

const shown_at = at_key(1);
const tacks = [3]usize{ at_key(2) + 2, at_key(4) + 2, at_key(6) + 2 };
const lift_at = at_key(8);
const strike_at = at_key(9) + 1;
const stand_at = at_key(11);
const mob = 106;
// two through its feet, the long one before it
const nails = [3]f64{ mob - 7, mob + 7, mob - 17 };
const half = 27;

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(62, &keys);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const up = plate(t);
        const tilt = if (up > 1) @sin(float(t - strike_at) * 0.3) * 0.1 else 0;
        if (since(t, strike_at)) |age| {
            if (up > 0) pit(c);
            slab(c, layer, up, tilt, age);
        }
        const tugs = t > tacks[1] + 4 and t < strike_at or t > stand_at;
        const tug: f64 = if (tugs and t / 9 % 2 == 0) float(t / 2 % 2) else 0;
        const wild = since(t, strike_at);
        const tacked: ?usize = for (tacks) |at| {
            if (since(t, at)) |age| if (age < 5) break age / 2;
        } else if (tug > 0) 0 else null;
        const thrown: ?usize = if (wild) |age| (if (age < 24) age / 3 % 2 else null) else null;
        const hurt = if (wild != null) thrown else tacked;
        const flash = for ([4]usize{ tacks[0], tacks[1], strike_at, strike_at + 17 }) |at| {
            if (since(t, at)) |age| if (age < 2) break true;
        } else false;
        const lifted = @round(up + tilt * 4) + tug;
        try kit.crab(c, cast, t, mob + tug, .{
            .lift = lifted,
            .hurt = hurt,
            .flash = flash,
            .floor_shade = up == 0,
        });
        for (nails, tacks, 0..) |x, at, k| if (since(t, at)) |age| {
            const long: f64 = pick: {
                if (k < 2) break :pick 6;
                if (t < strike_at) break :pick 13;
                break :pick 3;
            };
            nail(layer, x, ground + 1 - @round(up - tilt * (x - mob)), long, age);
        };
        kit.lay(c, layer, .ink, 63);
        const swinging = since(t, strike_at);
        if (swinging) |age| if (age < 4) swing(c, layer, pose.x, age);
        kit.figure(c, cast, pose, .{});
        if (t >= shown_at and t < stand_at) {
            gun(layer, kit.hand_of(cast, pose, .{}), t);
            kit.lay(c, layer, .ink, ground + 2);
        }
        effects(c, layer, poses, t);
    }
}

fn plate(t: usize) f64 {
    const age = since(t, strike_at + 1) orelse return 0;
    return @round(kit.toss(float(age), 4.3, 0.54));
}

fn aim_of(t: usize) f64 {
    if (t < tacks[0] - 2) return -24;
    if (t < lift_at) return for (tacks) |at| {
        if (t >= at - 2 and t < at + 4) break 38;
    } else 14;
    if (t < strike_at) return -118 - 1.5 * float(@min(8, t - lift_at));
    return 62;
}

// a yellow tool: drum of nails on top, a steel mouth, a piston that sticks out behind when cocked
fn gun(c: Canvas, hand: [2]f64, t: usize) void {
    const age = float(t - shown_at);
    const back = if (t + 6 > stand_at) float(stand_at - t) / 6 else 1;
    const grown = ease.out(.cubic, @min(back, (age + 1) / 7));
    const aim = aim_of(t);
    const shot = for (tacks) |at| {
        if (since(t, at)) |gone| if (gone < 4) break float(gone);
    } else 9;
    const kick: f64 = if (shot < 4) 3 - shot else 0;
    const cocked: f64 = if (t >= lift_at and t < strike_at) @min(6, float(t - lift_at)) else 0;
    const at = kit.polar(hand, aim, -kick);
    const heat: usize = @intFromFloat(@min(2, cocked / 2.5));
    kit.bar(c, kit.polar(at, aim, -4 - cocked), at, 2, 2, &.{ .snow, .sky });
    const knob = kit.polar(at, aim, -5 - cocked);
    if (cocked > 0) kit.bar(c, knob, kit.polar(knob, aim, 1), 5, 5, &.{ .sky, .purple });
    const nose = kit.polar(at, aim, 7 * grown);
    const case = 7 * grown;
    kit.bar(c, kit.polar(at, aim, -2), nose, case, case, &.{ .sand, .sand, .orange, .rust });
    const mouth = kit.polar(at, aim, 11 * grown);
    const glowing = [3]kit.Color{ .purple, .orange, .snow };
    kit.bar(c, nose, mouth, 4, 4, &.{ .sky, .purple });
    c.put(mouth[0], mouth[1], glowing[if (shot < 4) 2 else heat]);
    kit.bar(c, kit.polar(at, aim, 1), kit.polar(at, aim, 2), 7 * grown, 7 * grown, &.{.navy});
    // nails drop into the drum one by one
    const side: f64 = if (@cos(std.math.degreesToRadians(aim)) > 0) -90 else 90;
    for (0..3) |k| {
        const due = 7 + float(k) * 3;
        const spent = t >= tacks[k];
        if (age < due - 3 or spent or t >= strike_at) continue;
        const drop = @max(0, due - age) * 3;
        const root = kit.polar(kit.polar(at, aim, 1 + 2.4 * float(k)), aim + side, 4 + drop);
        const top = kit.polar(root, aim + side, 3);
        kit.bar(c, root, top, 1, 1, &.{.sky});
        c.put(top[0], top[1], .snow);
    }
}

fn nail(c: Canvas, x: f64, y: f64, long: f64, age: usize) void {
    const heat: usize = @min(3, age / 6);
    const head = [4]kit.Color{ .snow, .sand, .orange, .snow };
    const shaft = [4]kit.Color{ .sand, .orange, .rust, .sky };
    var d: f64 = 0;
    while (d < long) : (d += 1) {
        c.put(x, y - d, shaft[heat]);
        if (long > 8) c.put(x + 1, y - d, if (heat < 3) .orange else .sky);
    }
    const wide: f64 = if (long > 8 or long < 4) 3 else 2;
    const cap = [_]kit.Color{ head[heat], shaft[heat] };
    kit.bar(c, .{ x - wide + 1, y - long }, .{ x + wide, y - long }, 2, 2, &cap);
}

fn swing(c: Canvas, layer: Canvas, x: f64, age: usize) void {
    slash.sweep(layer, .{
        .cx = x + 2,
        .cy = ground - 13,
        .r0 = 17,
        .r1 = 25,
        .a0 = -150,
        .a1 = 38,
        .thick = 13 - 2.4 * float(age),
        .bands = if (age < 2) &.{ .snow, .snow, .sand, .orange } else &.{ .sand, .orange, .rust },
        .eat = @max(0, float(age) - 0.5) * 0.24,
        .floor = ground + 1,
    });
    kit.lay(c, layer, .rust, 63);
}

fn pit(c: Canvas) void {
    for (0..2 * half + 1) |k| {
        const x = mob - half + float(k);
        const rough = @round(2 * kit.noise(k / 3, 2));
        for (0..6) |row| c.put(x, ground - 2 + float(row), if (row == 0) .wine else .ink);
        c.put(x, ground - 3 - rough, .rust);
        c.put(x, ground + 4, .rust);
    }
}

// the cut out piece of field: grass on it, earth and roots under it, the nails' points below
fn slab(c: Canvas, layer: Canvas, up: f64, tilt: f64, age: usize) void {
    if (up < 1) {
        // back in its place: the crack round it stays a while
        if (age > 40) return;
        for (0..2 * half + 1) |k| {
            const x = mob - half + float(k);
            if (age > 24 and kit.noise(k / 3, 7) < float(age - 24) / 16) continue;
            const jag = @round(kit.noise(k / 4, 5) * 2);
            c.put(x, ground + 2 + jag, if (age < 5) .sand else .ink);
            c.put(x, ground - 5 + jag, if (k % 7 < 4) .wine else .clear);
        }
        return;
    }
    if (up > 6) for ([3]f64{ nails[0], nails[1], nails[2] }) |x| {
        const y = ground + 9 - up + tilt * (x - mob);
        kit.bar(layer, .{ x, y }, .{ x, y + 5 }, 2, 0.6, &.{ .snow, .sky });
    };
    for (0..2 * half + 1) |k| {
        const off = float(k) - half;
        const x = mob + off;
        const top = @round(ground - 4 - up + tilt * off);
        const edge = @min(1, (half - @abs(off)) / 5);
        const thick = 5 + (5 + 4 * kit.noise(k / 3, 6)) * edge;
        var y: f64 = 0;
        while (y < 6 + thick) : (y += 1) {
            const stone = kit.noise(k / 3, @as(usize, @intFromFloat(y / 2)) + 20) > 0.94;
            const layered: kit.Color = pick: {
                if (y < 8) break :pick .orange;
                if (y < 12) break :pick .rust;
                break :pick .wine;
            };
            const earth: kit.Color = if (stone) .sand else layered;
            const tuft = kit.noise(k, @intFromFloat(y)) > 0.62;
            const sod: kit.Color = if (y == 5 or tuft) .lime else .green;
            layer.put(x, top + y, if (y < 6) sod else earth);
        }
        const under = top + 6 + thick;
        if (k % 9 == 4) for (0..4) |r| layer.put(x + float(r % 2), under + float(r), .rust);
    }
    kit.lay(c, layer, .ink, 63);
}

fn effects(c: Canvas, layer: Canvas, poses: [cyborg_ideas.frames]kit.Pose, t: usize) void {
    for (0..3) |k| if (since(t, shown_at + 7 + k * 3)) |age| {
        kit.click(c, .{ poses[t].x + 12 + float(k) * 2, ground - 18 }, age, .snow);
    };
    for (tacks, nails, 0..) |at, x, k| {
        const age = since(t, at) orelse continue;
        const foot = [2]f64{ x, ground };
        if (age < 3) {
            const from = [2]f64{ poses[at].x + 17, ground - 9 };
            kit.bar(layer, from, foot, 1, 4 - float(age), &.{ .snow, .sand });
            kit.lay(c, layer, if (age < 2) .orange else .rust, ground + 1);
        }
        kit.burst(layer, .{ x, ground - 4 }, age, k + 2, 8 + 2 * float(k), &kit.hot);
        kit.lay(c, layer, .rust, ground + 1);
        kit.sparks(c, foot, age, k * 6, .{ .n = 6, .aim = -100, .fan = 60, .speed = 5 });
        kit.clods(c, foot, age, k * 4 + 1, .{ .n = 4, .up = 2.4, .out = 1.6, .grass = true });
        // the spent cap jumps out behind
        const cap: kit.Clods = .{ .n = 1, .up = 4, .out = 0, .lean = -1.6, .colors = &.{.sand} };
        kit.clods(c, .{ poses[at].x + 8, ground - 14 }, age, 5, cap);
        kit.puff(c, poses[at].x + 14, ground - 14 - float(age) * 0.4, 2.4, age, 15, k);
    }
    // steam from the cocked piston
    for (0..12) |back| {
        const born = t -| back;
        if (born < lift_at + 5 or born >= strike_at or born % 3 != 0) continue;
        const way = float(back) * 1.5;
        kit.puff(c, poses[born].x - 16 - way, ground - 27, 1.8, back, 12, born);
    }
    if (since(t, strike_at)) |age| {
        const spot = [2]f64{ nails[2], ground - 2 };
        kit.burst(layer, spot, age, 9, 23, &kit.hot);
        kit.lay(c, layer, .rust, ground + 3);
        kit.sparks(c, spot, age, 17, .{ .n = 12, .aim = -90, .fan = 80, .speed = 7, .life = 12 });
        const torn: kit.Clods = .{ .n = 14, .up = 4, .out = 3, .grass = true };
        kit.clods(c, .{ mob, ground }, age, 60, torn);
    }
    // the plate claps home
    if (since(t, strike_at + 17)) |age| for (0..8) |k| {
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const row = float(k / 2);
        if (way < 0 and row > 0) continue;
        const far = (12 - row * 2) * ease.out(.cubic, float(age) / 14);
        const slide = way * (half - 1 + row * 2 + far);
        const r = if (way > 0) 4 - row * 0.5 else 2;
        kit.puff(c, mob + slide, ground - row, r, age + k / 3, 20, k);
    };
}
