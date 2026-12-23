//! breath made visible: the gut blow's splash, the gasp, the gust out of a back, its debris

const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const cyborg_breath = @import("../breath.zig");
const Scratch = @import("../Scratch.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// a level's second ramp, in edge, trail and sparks
pub fn accent(level: usize) []const Color {
    return switch (level) {
        1 => &.{ .wine, .rust, .sand, .snow },
        2 => &.{ .wine, .red, .orange, .sand },
        else => &.{ .purple, .red, .pink, .snow },
    };
}

const lobes_x = [_]f64{ -0.6, 0.65, 0 };
const lobes_y = [_]f64{ 0.25, 0.3, -0.35 };
const lobes_r = [_]f64{ 0.7, 0.62, 0.9 };

/// all of its breath at once, a cloud a second, driven up out of its mouth
pub fn gasp(
    pen: anytype,
    scratch: *Scratch,
    from: [2]f64,
    age: usize,
    count: usize,
    floor: f64,
) void {
    const life = 20;
    if (age >= life) return;
    const layer = scratch;
    const u = float(age) / life;
    const run = ease.out(.cubic, u);
    for (0..count) |k| {
        const aim = -78 - 27 * float(k) + 12 * float(count);
        const far = (17 + 5 * float((k + 1) % 2)) * run;
        const at = cyborg_ink.polar(from, aim, far + 3);
        const r = (3 + 3 * @min(1, float(age + 1) / 4)) * (1 - 0.35 * u);
        // the neck it hangs on, gone once it has left
        if (age < 7) cyborg_ink.bar(layer, from, at, 1.6, r * 1.1, &.{ .snow, .sky });
        for (lobes_x, lobes_y, lobes_r) |dx, dy, s| {
            cyborg_ink.disc(layer, at[0] + dx * r, at[1] + dy * r + 0.8, r * s, .sky, 1);
        }
        for (lobes_x, lobes_y, lobes_r) |dx, dy, s| {
            const x = at[0] + dx * r - 0.7;
            cyborg_ink.disc(layer, x, at[1] + dy * r - 0.6, r * s * 0.72, .snow, 1);
        }
        // the curl in it
        const turn = float(age) * 14;
        for (0..7) |n| {
            const p = cyborg_ink.polar(at, turn + 40 * float(n), r * (0.15 + 0.07 * float(n)));
            layer.put(p[0], p[1], .blue);
        }
    }
    if (u > 0.55) tear(layer, (u - 0.55) * 2, 3);
    layer.lay(pen, .navy, floor + 2);
}

/// the air driven out of its back: a level's own debris rides on it
pub const Gust = struct { far: f64, tall: f64, level: usize, life: usize = 16, floor: f64 };

pub fn gust(
    pen: anytype,
    scratch: *Scratch,
    from: [2]f64,
    age: usize,
    how: Gust,
) void {
    if (age >= how.life) return;
    const layer = scratch;
    const u = float(age) / float(how.life);
    const run = ease.out(.cubic, @min(1, u * 1.5));
    // its own colours a level, the breath in it stays white
    const edge = ([_][2]Color{ .{ .blue, .sky }, .{ .orange, .sand }, .{ .red, .pink } })[
        how.level - 1
    ];
    // lanes stay apart, the grass shows between them
    const lanes: usize = @intFromFloat(@round(how.tall / 6) + 1);
    for (0..lanes) |k| {
        const side = float(k) / float(lanes - 1) * 2 - 1;
        const long = how.far * (1 - 0.35 * side * side) * (0.86 + 0.2 * cyborg_ink.noise(k, 4));
        const tip = long * run;
        const tail = long * ease.out(.cubic, @max(0, u * 1.5 - 0.5)) * 0.95;
        var d = tail;
        while (d < tip) : (d += 0.5) {
            const v = (d - tail) / @max(1, tip - tail);
            const y = from[1] + side * how.tall / 2 * (0.25 + 0.75 * d / long) +
                1.4 * trig.sin(d * 0.16 + float(k) * 2);
            const wide = (0.8 + 2.4 * v) * (1 - 0.6 * u) * (1.2 - 0.5 * @abs(side));
            const rear = if (v > 0.25) Color.sky else edge[0];
            const tone = if (v > 0.6) Color.snow else rear;
            var e: f64 = 0;
            while (e < wide) : (e += 0.5) layer.put(from[0] + d, y + e - wide / 2, tone);
        }
        // the head of a lane rolls in
        if (tip > 12) for (0..9) |n| {
            const turn: f64 = if (side < 0) -1 else 1;
            const y = from[1] + side * how.tall / 2 * (0.25 + 0.75 * tip / long);
            const r = 3.4 * (1 - float(n) / 11) * (1.1 - 0.5 * u);
            const aim = (90 - 34 * float(n)) * turn;
            const p = cyborg_ink.polar(.{ from[0] + tip, y - 2.6 * turn }, aim, r);
            layer.put(p[0], p[1], if (n < 5) .snow else edge[1]);
        };
    }
    if (u > 0.6) tear(layer, (u - 0.6) * 1.8, how.level);
    layer.lay(pen, .navy, how.floor + 3);
    motes(pen, .{ from[0] + 6, from[1] }, age, how.level, .{
        .aim = 0,
        .fan = 24,
        .n = 4 + 2 * how.level,
        .floor = how.floor,
    });
}

pub const Motes = struct { aim: f64, fan: f64 = 50, n: usize = 6, speed: f64 = 5, floor: f64 };

/// a level's own debris: curls of breath, splinters of light, ribbons with torn grass
pub fn motes(pen: anytype, at: [2]f64, age: usize, level: usize, how: Motes) void {
    const ramp = accent(level);
    for (0..how.n) |k| {
        const life = 12 + 8 * cyborg_ink.noise(k, level);
        const u = float(age) / life;
        if (u >= 1) continue;
        const aim = how.aim + how.fan * (float(k) / float(@max(1, how.n - 1)) * 2 - 1);
        const far = 7 + how.speed * (4 + 5 * cyborg_ink.noise(k + 3, 8)) * ease.out(.cubic, u);
        const p = cyborg_ink.polar(at, aim, far);
        const y = @min(how.floor, p[1] + 9 * u * u - 2);
        const turned = float(age) * 24 + float(k) * 70;
        switch (level) {
            1 => {
                const late: cyborg_breath.Age = if (u < 0.75) .whole else .torn;
                const age_now: cyborg_breath.Age = if (u < 0.35) .first else late;
                cyborg_breath.hook(pen, age_now, k, .{ p[0], y }, k % 2 == 1, how.floor + 2);
            },
            2 => {
                const long = 5 * (1 - u) + 1;
                const tip = cyborg_ink.polar(.{ p[0], y }, aim + turned * 0.2, long);
                cyborg_ink.bar(pen, .{ p[0], y + 1 }, .{ tip[0], tip[1] + 1 }, 2, 1, &.{ramp[0]});
                cyborg_ink.bar(pen, .{ p[0], y }, tip, 2, 1, &.{ramp[if (u < 0.35) 3 else 2]});
            },
            else => if (k % 3 == 2) {
                const leaf = cyborg_ink.polar(.{ p[0], y }, turned, 3);
                cyborg_ink.line(pen, p[0], y, leaf[0], leaf[1], &.{ .lime, .ink });
            } else {
                var d: f64 = 0;
                while (d < 11 * (1 - u * 0.7)) : (d += 0.5) {
                    const back = cyborg_ink.polar(.{ p[0], y }, aim + 180, d);
                    const sway = 1.8 * trig.sin(d * 0.7 + float(age) * 0.8);
                    const rear: usize = if (d < 7) 2 else 1;
                    const tone = ramp[if (d < 3) 3 else rear];
                    pen.put(back[0], back[1] + sway, tone);
                    if (d < 6) pen.put(back[0], back[1] + sway + 1, ramp[1]);
                }
            },
        }
    }
}

/// the blow that goes in: long points back over the fist, none over the foe
pub fn splash(
    pen: anytype,
    scratch: *Scratch,
    at: [2]f64,
    age: usize,
    size: f64,
    ramp: []const Color,
    floor: f64,
) void {
    if (age > 5) return;
    const layer = scratch;
    const grown: f64 = ([_]f64{ 0.7, 1, 1.05, 1, 0.9, 0.8 })[age];
    for ([_]f64{ -112, 118, -146, 150 }, [_]f64{ 1, 0.7, 0.62, 0.55 }) |aim, share| {
        const root = cyborg_ink.polar(at, aim, size * 0.17 * float(age));
        const tip = cyborg_ink.polar(at, aim, size * share * grown);
        if (trig.hypot(root[0] - at[0], root[1] - at[1]) > size * share * grown) continue;
        const wide = size * 0.26 * (1 - float(age) * 0.13);
        const tones = [_]Color{ ramp[if (age < 3) 3 else 2], ramp[2], ramp[1] };
        cyborg_ink.bar(layer, root, tip, wide, 0.6, &tones);
    }
    layer.lay(pen, .ink, floor + 3);
}

/// holes eaten into what is drawn apart, more of them the more it is torn
fn tear(scratch: *Scratch, torn: f64, seed: usize) void {
    for (0..scratch.size[1]) |y| {
        if (!scratch.drawn(y)) continue;
        const world_y = y + @as(usize, @intFromFloat(@max(0, scratch.corner[1])));
        for (0..scratch.size[0]) |x| {
            const world_x = x + @as(usize, @intFromFloat(@max(0, scratch.corner[0])));
            const cell = cyborg_ink.noise(
                (world_x + world_y / 2) / 3 + seed * 7,
                (world_y + world_x / 3) / 2 + seed,
            );
            if (cell < torn) scratch.px[y][x] = 0;
        }
    }
}
