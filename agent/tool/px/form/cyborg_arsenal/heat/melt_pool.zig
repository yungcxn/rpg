//! the poured melt: a flat pool that sets into plates of unlike size and breaks along their seams

const std = @import("std");
const hot_iron = @import("hot_iron.zig");
const kicked = @import("kicked.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const Fx = kicked.Fx;
const float = hot_iron.float;
const ground = hot_iron.ground;
const noise = hot_iron.noise;

// frames its plates fly and lie once it breaks: the end of its life
pub const breaking = 44;

const middle = ground + 1;
const most = 30;

const Plate = struct { d: f64, v: f64, weight: f64 };

/// the plates' middles, laid along the pool in uneven steps on two or three rows
fn plates_of(long: f64, seed: usize, out: *[most]Plate) []Plate {
    var n: usize = 0;
    var d: f64 = 2 + 3 * noise(seed, 40);
    while (d < long - 1 and n < most) : (n += 1) {
        const big = noise(n * 3 + seed, 41);
        out[n] = .{
            .d = d,
            .v = ([3]f64{ -2.4, 2.2, 0.2 })[(n + seed) % 3] + noise(n + seed, 42) - 0.5,
            .weight = if (big > 0.62) 14 else big * 5,
        };
        d += 1.6 + 5 * big;
    }
    return out[0..n];
}

const Found = struct { plate: usize, seam: f64 };

fn plate_at(plates: []const Plate, d: f64, v: f64) Found {
    var best: f64 = 1e9;
    var second: f64 = 1e9;
    var found: usize = 0;
    for (plates, 0..) |plate, k| {
        const far = (d - plate.d) * (d - plate.d) + 3.6 * (v - plate.v) * (v - plate.v);
        const now = far - plate.weight;
        if (now < best) {
            second = best;
            best = now;
            found = k;
        } else second = @min(second, now);
    }
    return .{ .plate = found, .seam = @sqrt(@max(0, second + 30)) - @sqrt(@max(0, best + 30)) };
}

/// how deep a point lies inside the pool's outline, 0 and less is grass
fn depth(d: f64, v: f64, long: f64) f64 {
    const cap = @min(d + 0.4, long - d + 0.4);
    if (cap <= 0) return -1;
    const round = @sqrt(1 - std.math.pow(f64, 1 - @min(1, cap / 10), 2));
    const up = 4.0 * round + 0.9 * @sin(d * 0.41 + 1.7) + 0.6 * @sin(d * 0.17 + 4);
    const down = 3.9 * round + 0.8 * @sin(d * 0.33 + 0.4) + 0.6 * @sin(d * 0.73 + 2);
    return if (v < 0) up + v else down - v;
}

/// `size` how long it gets, `pace` px a frame its crest runs, `aim` the frames its breaking takes
/// from the far end to the near one
pub fn draw(pen: Pen, fx: Fx) void {
    const age = float(fx.age);
    const front = @min(fx.size, age * fx.pace);
    const runs = age * fx.pace < fx.size;
    const done = @max(0, age - fx.size / fx.pace);
    const breaks = float(fx.life - breaking);
    var room: [most]Plate = undefined;
    const plates = plates_of(fx.size, fx.seed, &room);
    if (age < breaks) kit.glow(
        pen.c,
        fx.at[0] + front * (if (runs) @as(f64, 1) else 0.6),
        (12 + 5 * float(fx.heat)) * @min(1, (breaks - age) / 20),
        hot_iron.light(fx.heat),
    ) else scorch(pen, fx, plates, age - breaks);
    var whole = false;
    var v: f64 = -7;
    while (v <= 6) : (v += 1) {
        var d: f64 = -1;
        while (d <= front + 1) : (d += 1) {
            const deep = depth(d, v, if (runs) front else fx.size);
            if (deep <= 0) continue;
            const found = plate_at(plates, d, v);
            if (age >= breaks + goes_at(plates[found.plate], fx)) continue;
            const old = @max(0, (front - d) / fx.pace) + done;
            pen.layer.put(fx.at[0] + d, @round(middle + v), tone(fx, found, deep, old, d, v, age));
            whole = true;
        }
    }
    const swell = if (runs) @min(1, age / 4) else @max(0, 1 - done / 6);
    if (swell > 0) crest(pen, fx, front, swell);
    const edge = if (done < 14) hot_iron.rim(fx.heat) else .ink;
    if (whole) kit.lay(pen.c, pen.layer, edge, 63);
    if (age >= breaks) for (plates, 0..) |plate, k| {
        const gone = age - breaks - goes_at(plate, fx);
        if (gone >= 0) flies(pen, fx, plates, k, gone);
    };
}

fn goes_at(plate: Plate, fx: Fx) f64 {
    return @floor(fx.aim * (1 - plate.d / fx.size));
}

/// molten: lights that drift along it; then a skin in plates, the seams go out last
fn tone(fx: Fx, found: Found, deep: f64, old: f64, d: f64, v: f64, age: f64) Color {
    const ramp = hot_iron.heats[fx.heat];
    const sets = 9 + 5 * float(fx.heat) + 9 * noise(found.plate, fx.seed + 3) + 2.2 * deep;
    if (old < sets) {
        const cooler = old > sets - 6;
        if (deep < 1.2) return if (cooler) .red else ramp[0];
        const drift = @sin(d * 0.3 - age * 0.35 + v * 1.3) + @sin(d * 0.13 + age * 0.2 - v);
        if (cooler) return if (drift > 0.9) ramp[1] else .orange;
        return if (drift > 0.5) ramp[2] else ramp[1];
    }
    const set = old - sets;
    if (found.seam < 0.75 and deep > 1) {
        return hot_iron.stage(set, &.{ 8, 30 }, &.{ .orange, .red, .wine });
    }
    if (set < 4) return .wine;
    return if (deep < 1.6 and v < 0 or found.seam > 2.2 and v < 0.6) .navy else .ink;
}

/// the wave that runs ahead: a crest curled over its own front
fn crest(pen: Pen, fx: Fx, front: f64, swell: f64) void {
    const high = (4 + 4 * float(fx.heat)) * swell;
    const ramp = hot_iron.heats[fx.heat];
    const wide = 5 + high * 0.7;
    var back: f64 = 0;
    while (back <= @min(front, wide)) : (back += 1) {
        const near = 1 - back / wide;
        const x = fx.at[0] + front - back;
        const top = @round(high * near * near + 1);
        var j: f64 = -3;
        while (j < top) : (j += 1) {
            const under = top - 1 - j;
            pen.layer.put(x, ground - j, hot_iron.stage(under, &.{ 1, 3 }, &.{
                ramp[2], ramp[1], ramp[0],
            }));
        }
        if (back < 0.25 * wide and high > 5) for (0..3) |k| {
            const over = float(k);
            pen.layer.put(x + 2 + over, ground - top + 1 + over * 0.7, ramp[2]);
            pen.layer.put(x + 1 + over, ground - top + 2 + over * 0.7, ramp[1]);
        };
    }
}

/// the burnt grass under it, closing in from the rim
fn scorch(pen: Pen, fx: Fx, plates: []const Plate, gone: f64) void {
    const shut = gone / breaking * 5;
    var v: f64 = -7;
    while (v <= 6) : (v += 1) {
        var d: f64 = 0;
        while (d <= fx.size) : (d += 1) {
            const deep = depth(d, v, fx.size);
            if (deep <= shut or gone < goes_at(plates[plate_at(plates, d, v).plate], fx)) continue;
            const x = fx.at[0] + d;
            const cell = noise(@intFromFloat(d / 2), @intFromFloat(v + 9));
            if (cell > 1.35 - gone / breaking) continue;
            pen.c.put(x, @round(middle + v), if (cell > 0.6) .rust else .wine);
        }
    }
}

/// one plate of it: thrown up the higher the smaller, turning over, its red side under it; it lies
/// a while and crumbles
fn flies(pen: Pen, fx: Fx, plates: []const Plate, k: usize, gone: f64) void {
    const plate = plates[k];
    const light = 1 - plate.weight / 14;
    const up = 1.1 + 1.7 * light + 0.9 * noise(k, fx.seed + 8);
    const fall = 0.24;
    const live = @min(gone, 2 * up / fall);
    const lain = gone - live;
    const rests = 7 + 9 * noise(k, 12);
    if (lain > rests) return;
    const side = (noise(k, fx.seed + 5) - 0.5) * 1.5;
    const x = fx.at[0] + plate.d + side * live;
    const y = middle + plate.v - up * live + fall * live * live / 2;
    // half turns, so that it comes down flat
    const turn = @round(1 + 2 * light) * std.math.pi * live / (2 * up / fall);
    const flat = @cos(turn);
    const thin = @max(0.3, @abs(flat));
    // it shows its red face only as it turns past, else a red edge under a black plate
    for ([2]f64{ 1, 0 }) |low| {
        var v: f64 = -7;
        while (v <= 7) : (v += 1) {
            var u: f64 = -12;
            while (u <= 12) : (u += 1) {
                const d = @round(plate.d + u);
                const from = plate.v + v / thin;
                if (depth(d, from, fx.size) <= 0) continue;
                const found = plate_at(plates, d, from);
                if (found.plate != k or found.seam < 0.3) continue;
                const crumb = noise(@intFromFloat((u + 40) / 2), @intFromFloat((v + 20) / 2));
                if (lain > 0 and crumb < lain / rests) continue;
                const hot: Color = if (gone < 7) .orange else .red;
                const red = if (found.seam < 1.3 and low == 0) .wine else hot;
                const top: Color = if (v < 0) .navy else .ink;
                const under = low == 1 or (flat < 0 and live < gone + 0.5 and lain == 0);
                const cooled = if (gone < 24) red else .wine;
                const colour = if (under) cooled else top;
                pen.layer.put(x + u, y + v + low, colour);
            }
        }
    }
    kit.lay(pen.c, pen.layer, .ink, 63);
}

/// it strains in the crust: the seams round its legs tear open, crumbs fly
pub fn strain(pen: Pen, fx: Fx) void {
    if (fx.age > 11) return;
    const age = float(fx.age);
    const long = 9 * @min(1, (age + 2) / 5);
    const colour = hot_iron.stage(age, &.{ 5, 9 }, &.{ .sand, .orange, .red });
    for ([_][2]f64{ .{ -1, 0.25 }, .{ 1, 0.2 }, .{ -0.7, 0.5 }, .{ 0.75, 0.45 } }, 0..) |way, k| {
        var far: f64 = 6;
        while (far < 6 + long * (0.6 + 0.4 * noise(k, fx.seed))) : (far += 1) {
            const jag = @round(noise(@intFromFloat(far / 2), k + fx.seed) * 2 - 1);
            const y = ground + 1 + way[1] * (far - 5) + jag * 0.6;
            const x = fx.at[0] + way[0] * far;
            const on = pen.c.index_at(x, y) orelse continue;
            if (on == @backingInt(Color.green) or on == @backingInt(Color.lime)) continue;
            pen.c.put(x, y, colour);
        }
    }
    kit.clods(pen.c, fx.at, fx.age, fx.seed, .{
        .n = 4,
        .up = 1.7,
        .out = 1.4,
        .colors = &.{ .ink, .wine, .orange },
        .rest = 3,
    });
}
