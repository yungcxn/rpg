//! the foes of the punch's heavy: one that winds up, one folded round the fist, one without breath

const std = @import("std");
const art = @import("art");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const FormRig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const breath_gale = @import("gale.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;

pub const second = 30;
const pant = 15;

pub const Push = struct { at: usize, by: f64, up: f64 = 0, long: usize = 7, flash: bool = true };

pub const Spell = struct { at: usize, seconds: usize };

pub const Foe = struct {
    x: f64,
    big: bool = false,
    from: ?struct { x: f64, start: usize, long: usize } = null,
    // it fills its chest and lifts its claw or hammer, until something stops it
    winds: []const struct { at: usize, until: usize } = &.{},
    // the frames its own blow lands
    strikes: []const usize = &.{},
    // folded round the fist
    folds: []const struct { at: usize, until: usize } = &.{},
    // pumped: the strokes; it swells after each and is full before the last
    strokes: []const usize = &.{},
    // false: the last stroke comes before it is
    full: bool = true,
    pushes: []const Push = &.{},
    breathless: []const Spell = &.{},
    // it tries to strike without breath
    fails: ?usize = null,
    // it reels out of his way, `up` px deeper into the picture
    aside: ?struct { at: usize, up: f64, by: f64 } = null,
    dies: bool = false,

    fn spell(foe: Foe, t: usize) ?Spell {
        for (foe.breathless) |spent| {
            if (t >= spent.at and t < spent.at + spent.seconds * second) return spent;
        }
        return null;
    }

    /// 0 to 1: how far it has reeled out of his way
    fn gone_aside(foe: Foe, t: usize) f64 {
        const aside = foe.aside orelse return 0;
        const u = @min(1, float(t -| aside.at) / 16);
        return u * u * (3 - 2 * u);
    }

    pub fn where(foe: Foe, t: usize) [2]f64 {
        var x = foe.x;
        var lift: f64 = 0;
        for (foe.pushes) |push| if (kit.since(t, push.at)) |age| {
            x += push.by * ease.out(.cubic, @min(1, float(age) / float(push.long)));
            if (push.up > 0) lift = kit.toss(float(age), push.up, 0.34);
        };
        if (foe.from) |from| {
            const u = @min(1, float(t -| from.start) / float(from.long));
            x += (from.x - foe.x) * (1 - u);
        }
        if (foe.aside) |aside| x += aside.by * foe.gone_aside(t);
        return .{ x, lift };
    }

    fn landing(foe: Foe) usize {
        const last = foe.pushes[foe.pushes.len - 1];
        return last.at + @as(usize, @intFromFloat(2 * last.up / 0.34));
    }

    /// where its breath leaves it: over its eyes, clear of him
    pub fn mouth(foe: Foe, t: usize) [2]f64 {
        const x = foe.where(t)[0];
        const up = if (foe.aside) |aside| @round(aside.up * foe.gone_aside(t)) else 0;
        return if (foe.big) .{ x - 6, ground - 17 - up } else .{ x - 5, ground - 12 - up };
    }

    pub fn draw(foe: Foe, c: Canvas, cast: kit.Cast, t: usize) !void {
        const deep: usize = if (foe.aside) |aside| @intFromFloat(@round(
            aside.up * foe.gone_aside(t),
        )) else 0;
        if (deep == 0) return foe.stands(c, cast, t);
        const layer = try kit.fresh(cast);
        try foe.stands(layer, cast, t);
        for (deep..c.h) |row| for (0..c.w) |column| {
            const index = layer.px[row * c.w + column];
            if (index != 0) c.px[(row - deep) * c.w + column] = index;
        };
    }

    fn stands(foe: Foe, c: Canvas, cast: kit.Cast, t: usize) !void {
        const at = foe.where(t);
        if (foe.dies and t >= foe.landing()) return wreck(c, t - foe.landing(), at[0]);
        var flash = false;
        var hurt: ?usize = null;
        for (foe.pushes) |push| if (kit.since(t, push.at)) |age| {
            flash = flash or (age == 0 and push.flash);
            if (age < 9) hurt = age / 3;
        };
        if (at[1] > 0) return tumble(c, cast, at, t / 3, foe.spell(t) != null);
        for (foe.strikes) |strike| if (kit.since(t, strike)) |age| {
            const head = at[0] - @as(f64, if (foe.big) 21 else 13);
            kit.clods(c, .{ head, ground }, age, strike, .{ .n = 6, .up = 2.6, .grass = true });
            kit.puff(c, head, ground, 3, age, 11, strike);
        };
        const how = foe.stand(t, hurt);
        form_fx.shade(c, at[0], ground + 1, if (foe.big) 9 else 7);
        const layer = try kit.fresh(cast);
        if (!foe.big) {
            try crab(layer, cast, at[0], how);
            return press(c, layer, at[0], how, flash, foe.spell(t) != null);
        }
        const rows = try big_one(layer, cast, at[0], how);
        press(c, layer, at[0], how, flash, foe.spell(t) != null);
        hammer(c, rows, grip_of(at[0], how), how, flash);
    }

    /// 0 empty, 1 full: the air pumped into it, a stroke a step
    pub fn swell(foe: Foe, t: usize) f64 {
        var out: f64 = 0;
        for (foe.strokes[0 .. foe.strokes.len - 1]) |stroke| if (kit.since(t, stroke)) |age| {
            const u = @min(1, float(age -| 1) / 6);
            // it overshoots a little and settles
            out += u + 0.35 * @sin(u * std.math.pi);
        };
        return out / float(foe.strokes.len - 1);
    }

    pub fn is_full(foe: Foe, t: usize) bool {
        if (foe.strokes.len < 2 or !foe.full) return false;
        const last = foe.strokes[foe.strokes.len - 1];
        return t >= foe.strokes[foe.strokes.len - 2] + 5 and t < last;
    }

    fn stand(foe: Foe, t: usize, hurt: ?usize) Stand {
        for (foe.strikes) |strike| if (kit.since(t + 2, strike)) |age| if (age < 12) {
            const back = @max(0, float(age) - 6) / 6;
            return .{
                .look = .low,
                .lean = -5 * (1 - back),
                .tall = 0.9 + 0.1 * back,
                .arm = ([_]f64{ -40, 20 })[@min(1, age)] * @as(f64, if (age < 2) 1 else 0) +
                    @as(f64, if (age < 2) 0 else 68 * (1 - back)),
            };
        };
        if (foe.fails) |fails| if (kit.since(t, fails)) |age| if (age < 24) {
            return failing(age, foe.big);
        };
        for (foe.folds) |folds| if (t >= folds.at and t < folds.until) {
            const age = t - folds.at;
            return .{
                .look = .low,
                .wide = if (age < 3) 0.72 else 0.8,
                .tall = if (age < 3) 1.22 else 1.12 + 0.03 * float(age / 2 % 2),
                .lean = -3,
                .arm = 40,
            };
        };
        if (foe.strokes.len > 0) if (kit.since(t, foe.strokes[0])) |_| {
            var count: usize = 0;
            var age: usize = 0;
            for (foe.strokes) |stroke| if (kit.since(t, stroke)) |a| {
                count += 1;
                age = a;
            };
            const last = count == foe.strokes.len;
            if (!last or age < 3) {
                const share = @min(1, float(foe.strokes.len) / 3);
                const full = foe.swell(t) * share;
                const shakes: f64 = if (foe.is_full(t) and t % 2 == 0) 1 else 0;
                if (last) return .{ .look = .stand, .wide = 0.74, .tall = 0.86, .arm = 40 };
                return .{
                    .look = .stand,
                    .wide = if (age < 2) 0.88 else 1,
                    .tall = 1 + 0.2 * full,
                    .belly = full * @as(f64, if (foe.big) 1.1 else 0.7),
                    .off = shakes,
                    .arm = -14 * full,
                    .tight = foe.is_full(t) and t % 4 < 2,
                };
            }
        };
        if (foe.big) for (foe.pushes) |push| if (push.long >= 12) {
            // shoved: thrown back from its hips, a sway, slowly upright
            const age = float(kit.since(t, push.at) orelse continue);
            if (age < 24) return .{
                .look = .hurt,
                .lean = 8 * @min(1, (age + 1) / 3) * (1 - @max(0, age - 8) / 16),
                .arm = -24 + age,
            };
        };
        if (foe.spell(t)) |spent| {
            const age = (t - spent.at) % pant;
            const deep = @sin(float(age) / pant * std.math.tau);
            return if (foe.big) .{
                // hung over, the hammer's head in the grass
                .look = .low,
                .wide = 1.06 + 0.04 * deep,
                .tall = 0.8 + 0.05 * deep,
                .lean = -7 - 0.6 * deep,
                .arm = 60,
            } else .{
                .look = .low,
                .wide = 1 + 0.05 * deep,
                .tall = 0.86 + 0.13 * deep,
                .lean = -1 - @round(deep),
            };
        }
        if (hurt) |frame| return .{ .look = .hurt, .frame = frame, .lean = 2 };
        for (foe.winds) |winds| if (t >= winds.at and t < winds.until) {
            const long = @min(9, 0.6 * float(winds.until - winds.at));
            const age = float(t - winds.at);
            const u = @min(1, age / long);
            return .{
                .look = if (t - winds.at < 4) .stand else .rear,
                // its chest fills
                .tall = 1 + 0.14 * u,
                .wide = 1 + 0.2 * u,
                .lean = 3 * u,
                .arm = -52 * ease.out(.cubic, u),
                .glint = if (u >= 1) @intFromFloat(@floor(age - long)) else null,
            };
        };
        const walks = if (foe.from) |from| t < from.start + from.long else false;
        if (walks) return .{ .look = .walk, .frame = t / 3 };
        return .{ .look = .stand, .frame = (t / 6) % 2 };
    }
};

// up it comes, half as high and shaking, hangs, and falls on its face
fn failing(age: usize, big: bool) Stand {
    const shake: f64 = if (age % 2 == 0) 0 else 1;
    // the big one hardly gets its hammer off the grass
    const up = float(@min(age, 9)) / 9;
    if (age < 9) return .{
        .look = if (big or age < 3) .low else .rear,
        .tall = (if (big) @as(f64, 0.76) else 0.86) + 0.12 * up,
        .lean = shake + 1 - (1 - up) * @as(f64, if (big) 8 else 1),
        .arm = 62 - 30 * up + 3 * shake,
        .shade = true,
    };
    if (age < 12) return .{ .look = .low, .tall = 0.6, .wide = 1.2, .lean = -8, .arm = 66 };
    const back = float(age - 12) / 12;
    return .{
        .look = .low,
        .tall = 0.6 + 0.14 * back,
        .wide = 1.2 - 0.1 * back,
        .lean = if (big) -8 else -3,
        .arm = 64,
    };
}

const Stand = struct {
    look: enum { stand, walk, rear, low, hurt },
    frame: usize = 0,
    wide: f64 = 1,
    tall: f64 = 1,
    // px its top stands behind its feet
    lean: f64 = 0,
    // px it stands off its place
    off: f64 = 0,
    // the air in it: the share its middle is wider, all of it on the far side
    belly: f64 = 0,
    // full: its skin shines
    tight: bool = false,
    // the big one's hammer in degrees, down is more
    arm: f64 = 0,
    glint: ?usize = null,
    // it has no breath although it moves
    shade: bool = false,
};

fn crab(c: Canvas, cast: kit.Cast, x: f64, how: Stand) !void {
    const spec = cast.crab_idle.spec;
    const jab = try cast.env.rig("crab_jab", spec);
    const rig: FormRig = switch (how.look) {
        .stand => cast.crab_idle,
        .walk => cast.crab_walk,
        .rear, .low => jab,
        .hurt => cast.crab_hurt,
    };
    const frame = switch (how.look) {
        .rear => 0,
        .low => 3,
        .stand, .walk, .hurt => how.frame % rig.frames.len,
    };
    try rig.put(cast.env.arena, c, frame, @round(x), ground, .{ .flip = true });
    if (how.glint) |age| glint(c, .{ @round(x) - 7, ground - 17 }, age);
}

const big_spec: FormRig.Spec = .{
    .frame_w = 64,
    .center = 32,
    .ground = 30,
    .mark_dx = 0,
    .mark_dy = 0,
};
const top_row = 5;

// the shaft over his shoulders with the cap at its end, and the head that hangs off it
fn of_hammer(i: usize, down: usize) bool {
    if (down < 4) return true;
    if (down < 5) return i >= 30;
    if (down < 7) return i > 34;
    return down < 10 and i > 40;
}

/// his body without the hammer
fn big_one(c: Canvas, cast: kit.Cast, x: f64, how: Stand) ![]const []const u8 {
    const rig = try cast.env.rig("banger_walk", big_spec);
    const frame = switch (how.look) {
        .walk => how.frame / 2,
        .stand, .rear, .low, .hurt => 0,
    };
    const rows = rig.frames[frame % rig.frames.len];
    const top = top_of(rows);
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        if (j < top or of_hammer(i, j - top)) continue;
        c.put_raw(@round(x) - (float(i) - 32), ground - 30 + float(j), index);
    };
    return rows;
}

fn top_of(rows: []const []const u8) usize {
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        // the head stands a little over the shaft
        if (index != 0 and index != art.Grid.hole and i < 34) return j;
    };
    return top_row;
}

/// where his hands hold the shaft: they sink as the hammer does
fn grip_of(x: f64, how: Stand) [2]f64 {
    const low = @max(0, how.arm) / 62;
    const up = (22 - 7 * low) * how.tall;
    return .{ @round(x) - 1 - 4 * low + bent(how, up) + how.off, @round(ground - up) };
}

/// one stiff thing turned about his grip, laid on last
fn hammer(c: Canvas, rows: []const []const u8, grip: [2]f64, how: Stand, flash: bool) void {
    const top = top_of(rows);
    const angle = std.math.degreesToRadians(how.arm);
    var y: f64 = -28;
    while (y <= 28) : (y += 1) {
        var dx: f64 = -28;
        while (dx <= 28) : (dx += 1) {
            const i = @round(32 - (dx * @cos(angle) - y * @sin(angle)));
            const j = @round(dx * @sin(angle) + y * @cos(angle)) + float(top) + 2;
            if (i < 0 or i >= 64 or j < float(top) - 1 or j >= float(top) + 10) continue;
            const column: usize = @intFromFloat(i);
            const row: usize = @intFromFloat(j);
            if (row >= top and !of_hammer(column, row - top)) continue;
            const index = rows[row][column];
            if (index == 0 or index == art.Grid.hole) continue;
            const px = @round(grip[0]) + dx;
            const py = grip[1] + y;
            if (py > ground + 1) continue;
            const ink = index == @backingInt(Color.ink);
            if (flash and !ink) c.put(px, py, .snow) else c.put_raw(px, py, index);
        }
    }
    if (how.glint) |age| glint(c, kit.polar(grip, 180 - how.arm, 17), age);
}

// one slanting gleam that runs up the edge and is gone
fn glint(c: Canvas, at: [2]f64, age: usize) void {
    if (age > 5) return;
    const run = float(age);
    const a = [2]f64{ at[0] - 3 + run, at[1] + 3 - run };
    c.line(a[0], a[1], a[0] + 3, a[1] - 3, &.{ .snow, .snow, .sand });
}

const shining = [_][2]Color{
    .{ .rust, .orange }, .{ .orange, .sand }, .{ .navy, .blue }, .{ .blue, .sky },
};
const breathless_skin = [_][2]Color{
    .{ .orange, .peach }, .{ .rust, .pink },   .{ .red, .pink },
    .{ .wine, .purple },  .{ .navy, .purple }, .{ .blue, .purple },
};

fn recolored(index: u8, pairs: []const [2]Color) u8 {
    for (pairs) |pair| if (index == @backingInt(pair[0])) return @backingInt(pair[1]);
    return index;
}

// px it stands ahead at a height: straight for a crab, the big one hangs over from its hips
fn bent(how: Stand, up: f64) f64 {
    if (up <= 0) return 0;
    if (how.lean > -5) return how.lean * up / 18;
    return how.lean * std.math.pow(f64, up / 18, 2);
}

/// a body from its own layer onto the grass: swollen, pressed, leant, white or pale
fn press(c: Canvas, layer: Canvas, x: f64, how: Stand, flash: bool, spent: bool) void {
    const half: f64 = if (how.arm != 0) 7 else 9;
    const high: f64 = (if (how.arm != 0) @as(f64, 24) else 15) * how.tall;
    for (0..c.h) |row| for (0..c.w) |column| {
        const up = ground - float(row);
        const round = how.belly * @sin(std.math.pi * @min(1, @max(0, up + 1) / high));
        const lean = @round(bent(how, up));
        const far = float(column) - @round(x) - lean - how.off - half * round;
        const from_x = @round(x) + far / (how.wide + round);
        const from_y = if (up > 0) ground - up / how.tall else float(row);
        const index = layer.index_at(from_x, from_y) orelse continue;
        if (index == 0) continue;
        const ink = index == @backingInt(Color.ink);
        const calm = if (how.tight) recolored(index, &shining) else index;
        const shown = if (spent or how.shade) recolored(index, &breathless_skin) else calm;
        if (flash and !ink) c.set(column, row, .snow) else c.px[row * c.w + column] = shown;
    };
}

/// the breath it still has: a torn wisp a second left with every pant, up from its mouth
pub fn pants(foe: Foe, c: Canvas, t: usize) void {
    if (foe.spell(t)) |spent| if (kit.since(t, spent.at + 6)) |since| {
        const born = t - since % pant;
        const left = (spent.at + spent.seconds * second - born + second - 1) / second;
        const flat = if (foe.fails) |fails| t >= fails and t < fails + 14 else false;
        if (foe.where(born)[1] == 0 and !flat) for (0..left) |k| {
            const age = kit.since(t, born + k * 2) orelse continue;
            const aside = float(k) * 7 - 3.5 * float(left - 1);
            breath_gale.wisp(c, foe.mouth(born), age, aside, k + born);
        };
    };
    if (foe.strokes.len > 1 and foe.is_full(t)) {
        // full: it leaks at its seams
        const x = foe.where(t)[0] + 8;
        const top: f64 = if (foe.big) 30 else 18;
        const age = (t - foe.strokes[foe.strokes.len - 2]) % 6;
        for ([_]f64{ 118, 62 }, [_]f64{ -4, 9 }) |aim, side| {
            const a = kit.polar(.{ x + side, ground - top }, -aim, 1 + float(age));
            const b = kit.polar(a, -aim, 4 - 0.5 * float(age));
            c.line(a[0], a[1], b[0], b[1], &.{ .snow, .sky });
        }
    }
    for (foe.winds) |winds| if (kit.since(t, winds.at)) |age| if (t < winds.until and age < 10) {
        // the air it draws in before its blow
        const at = foe.mouth(t);
        for ([_]f64{ 150, 184, 218 }, 0..) |aim, k| {
            const far = 15 - 1.6 * float((age + 3 * k) % 9);
            const a = kit.polar(.{ at[0] - 2, at[1] + 2 }, aim, far);
            const b = kit.polar(.{ at[0] - 2, at[1] + 2 }, aim - 12, far - 4);
            c.line(a[0], a[1], b[0], b[1], &.{ .snow, .sky });
        }
    };
    if (foe.fails) |fails| if (kit.since(t, fails + 9)) |age| {
        const front = foe.where(fails)[0] - @as(f64, if (foe.big) 20 else 12);
        kit.puff(c, front, ground, 3, age, 12, fails);
    };
}

fn wreck(c: Canvas, age: usize, x: f64) void {
    kit.puff(c, x - 5, ground - 3, 4, age, 13, 4);
    kit.puff(c, x + 6, ground - 2, 3, age, 11, 9);
    if (age < 7) kit.burst(c, .{ x, ground - 6 }, age, 5, 11, &.{ .snow, .sand, .orange, .wine });
    kit.clods(c, .{ x, ground - 7 }, age, 31, .{
        .n = 9,
        .up = 3.4,
        .out = 2.4,
        .colors = &.{ .orange, .red, .wine },
    });
}

/// a crab turning over in the air, a quarter a step
fn tumble(c: Canvas, cast: kit.Cast, at: [2]f64, turns: usize, spent: bool) void {
    form_fx.shade(c, at[0], ground + 1, @max(3, 7 - at[1] * 0.1));
    const rig: FormRig = cast.crab_hurt;
    for (rig.frames[1 % rig.frames.len], 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const dx = rig.spec.center - float(i);
        const dy = float(j) - (rig.spec.ground - 7);
        const p: [2]f64 = switch (turns % 4) {
            0 => .{ dx, dy },
            1 => .{ -dy, dx },
            2 => .{ -dx, -dy },
            else => .{ dy, -dx },
        };
        const shown = if (spent) recolored(index, &breathless_skin) else index;
        c.put_raw(@round(at[0]) + p[0], @round(ground - 7 - at[1]) + p[1], shown);
    };
}
