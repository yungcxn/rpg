//! a picture taken with the lens eye: what he does to the print happens to what is on it

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const form_saber = @import("../../saber.zig");
const slash = @import("../../slash.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const lab = @import("lab.zig");

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Color = palette.Color;

const start = 26;
const keys = cyborg_ideas.stand("idle", 1) ++ [_]Key{
    .{ .move = "od_look", .frame = 0, .hold = 9 },
    .{ .move = "od_look", .frame = 1, .hold = 7, .go = -3, .out = .cubic },
    .{ .move = "od_snip", .frame = 0, .hold = 9, .go = 3 },
    .{ .move = "od_snip", .frame = 1, .hold = 5, .go = 4, .out = .cubic },
    .{ .move = "od_snip", .frame = 2, .hold = 11 },
    .{ .move = "idle", .frame = 1, .hold = 10 },
    .{ .move = "od_look", .frame = 0, .hold = 11, .go = -4 },
    .{ .move = "od_look", .frame = 1, .hold = 8, .go = -4, .out = .cubic },
    .{ .move = "od_crush", .frame = 0, .hold = 7, .go = 5 },
    .{ .move = "od_crush", .frame = 1, .hold = 6, .go = -2 },
    .{ .move = "od_crush", .frame = 2, .hold = 14 },
    .{ .move = "od_crush", .frame = 3, .hold = 11, .go = 1 },
} ++ cyborg_ideas.stand("idle", 1);
const first_flash = cyborg_ideas.start_of(&keys, 2);
const cut_at = cyborg_ideas.start_of(&keys, 4);
const second_look = cyborg_ideas.start_of(&keys, 7);
const second_flash = cyborg_ideas.start_of(&keys, 8);
const taken = cyborg_ideas.start_of(&keys, 9);
const crushed = cyborg_ideas.start_of(&keys, 11);
const tossed = cyborg_ideas.start_of(&keys, 12);

const lone = 126;
const pair = [2]f64{ 118, 143 };
const small = Rect{ .x = lone, .y = 47, .w = 28, .h = 22 };
const large = Rect{ .x = 130, .y = 46, .w = 54, .h = 24 };
const sepia = [_]Color{ .snow, .sand, .orange, .rust, .wine };

const Rect = struct { x: f64, y: f64, w: f64, h: f64 };

pub fn draw(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const alone = try lab.layer(cast);
    try lab.crab(alone, cast, 0, lone, .{ .shaded = false });
    const both = try lab.layer(cast);
    for (pair) |x| try lab.crab(both, cast, 0, x, .{ .shaded = false });
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const eye = [2]f64{ pose.x + 5, ground - 13 };
        try far_side(c, cast, t, alone, both);
        if (since(t, second_look)) |age| finder(c, large, age, 11);
        if (t >= 12) finder(c, small, t - 12, 9);
        cyborg_ideas.body(c, cast, pose, null);
        for ([_]usize{ first_flash, second_flash }, [_]Rect{ small, large }) |at, frame| {
            if (since(t, at)) |age| flash(c, eye, frame, age);
            if (t < at and t + 6 >= at) form_fx.star(
                c,
                eye[0],
                eye[1],
                float(t + 6 - at) / 2,
                1,
                &.{ .snow, .sky },
            );
        }
        if (since(t, first_flash + 1)) |age| {
            const u = ease.out(.cubic, @min(1, float(age) / 11));
            const hang = [2]f64{ start + 27, ground - 13 };
            const at = [2]f64{
                lab.mix(small.x, hang[0], u),
                lab.mix(small.y, hang[1], u) - 9 * @sin(u * std.math.pi),
            };
            if (t < cut_at + 1) {
                print(c, alone, small, at, 1, age, null);
            } else halves(c, alone, at, t - cut_at - 1);
        }
        if (t >= cut_at and t < second_look) try blade(c, cast, pose, t - cut_at);
        if (since(t, second_flash + 1)) |age| held(c, both, pose, t, age);
    }
}

// what is left standing in the field: cut on the print's line, crushed as the print is
fn far_side(c: Canvas, cast: Cast, t: usize, alone: Canvas, both: Canvas) !void {
    const parted = cut_at + 3;
    if (t < parted) {
        const lit = t == first_flash or t == first_flash + 1;
        try lab.crab(
            c,
            cast,
            if (t < first_flash) t else 0,
            lone,
            .{ .solid = if (lit) .snow else null },
        );
    } else if (t < parted + 20) {
        const age = t - parted;
        const apart = 9 * ease.out(.cubic, @min(1, float(age) / 9));
        const drop = 0.06 * float(age * age);
        if (age > 1) form_fx.shade(c, lone, ground + 1, 9);
        const middle = [2]f64{ small.x, small.y };
        split(c, alone, middle, middle, small, apart, @min(4, drop), .{
            .keep = 1.7 - float(age) / 12,
            .edge = if (age < 9) .snow else .pink,
            .solid = if (age < 2) .snow else null,
        });
        if (age < 5) {
            const long = 20 - float(age) * 2.5;
            c.line(
                lone - long,
                small.y + long * slope,
                lone + long,
                small.y - long * slope,
                &.{ .sky, .snow, .sky },
            );
        }
        lab.chips(
            c,
            age,
            lone,
            small.y,
            .{ .count = 12, .way = -40, .fan = 330, .colors = &.{ .snow, .pink, .red, .wine } },
        );
    }
    const come = second_look - 13;
    if (t < come) return;
    if (t < crushed + 2) {
        const lit = t == second_flash or t == second_flash + 1;
        for (pair) |x| {
            const walk = 60 * (1 - lab.part(t, come, second_look + 2));
            try lab.crab(c, cast, if (t < second_flash) t else 0, x + walk, .{
                .walks = walk > 0,
                .solid = if (lit) .snow else null,
            });
        }
        return;
    }
    const age = t - crushed - 2;
    const thrown = since(t, tossed);
    if (thrown) |flown| if (flown > 16) {
        lab.chips(
            c,
            flown - 17,
            large.x - 34,
            ground,
            .{ .count = 14, .fan = 170, .colors = &.{ .pink, .red, .wine, .navy } },
        );
        if (flown < 25) lab.dust(c, flown - 17, large.x - 34, ground, 4, .{ .snow, .sand, .rust });
        return;
    };
    const lifted = if (thrown) |flown| float(flown) else 0;
    const x = large.x - lifted * 2;
    const arc = lifted * 3.4 - lifted * lifted * 0.21;
    const y = lab.mix(large.y, ground - 6, @min(1, float(age) / 6)) - arc;
    if (age < 14) for (0..11) |k| {
        const a = float(k) * std.math.tau / 11 + form_fx.noise(k, 2) * 0.4;
        const far = 30 - float(age) * 1.2 + form_fx.noise(4, k) * 9;
        const color: Color = if (age < 6) .navy else .lime;
        var d: f64 = 11;
        while (d < far) : (d += 1) lab.turf(
            c,
            x + @cos(a) * d,
            large.y + 4 + @sin(a) * d * 0.45,
            color,
        );
    };
    form_fx.shade(c, x, ground + 1, 8);
    crumple(c, both, large, .{ x, y }, squeeze(age), 0.35 * lifted, false);
    if (age < 3) lab.dust(c, age * 2, x, ground, 6, .{ .snow, .sand, .rust });
}

const slope = 0.55;

fn squeeze(age: usize) f64 {
    const steps = [_]f64{ 0.86, 0.8, 0.6, 0.55, 0.55, 0.42, 0.37, 0.36 };
    return steps[@min(steps.len - 1, age)];
}

// the corners of a view finder close on what he looks at
fn finder(c: Canvas, frame: Rect, age: usize, ends: usize) void {
    if (age >= ends) return;
    const open = 9 * (1 - ease.out(.cubic, float(age) / float(ends - 2)));
    const w = frame.w / 2 + 1 + @max(0, open);
    const h = frame.h / 2 + 1 + @max(0, open) * 0.6;
    for ([_]f64{ -1, 1 }) |sx| for ([_]f64{ -1, 1 }) |sy| {
        for (0..6) |k| {
            const color: Color = if (age % 4 < 2) .snow else .sky;
            c.put(frame.x + sx * (w - float(k)), frame.y + sy * h, color);
            c.put(frame.x + sx * (w - float(k)), frame.y + sy * (h - 1), .ink);
            if (k < 5) c.put(frame.x + sx * w, frame.y + sy * (h - float(k)), color);
            if (k > 0 and k < 5) c.put(frame.x + sx * (w - 1), frame.y + sy * (h - float(k)), .ink);
        }
    };
}

// four thin rays from the lens to the corners of the picture, eaten from the lens, and the glint
fn flash(c: Canvas, eye: [2]f64, frame: Rect, age: usize) void {
    if (age > 6) return;
    for ([_]f64{ -1, 1 }) |sx| for ([_]f64{ -1, 1 }) |sy| {
        const corner = [2]f64{ frame.x + sx * frame.w / 2, frame.y + sy * frame.h / 2 };
        const eaten = @min(1, float(age) / 5);
        const steps: usize = @intFromFloat(corner[0] - eye[0]);
        for (0..steps) |k| {
            const u = float(k) / float(steps);
            if (u < eaten or (age > 0 and (k / 5 + age) % 3 == 0)) continue;
            const at = lab.mix_at(eye, corner, u);
            c.put(at[0], at[1], if (age < 2) .snow else .sky);
        }
    };
    const long = [_]f64{ 15, 10, 7, 4, 3, 2, 1 };
    const tall = [_]f64{ 6, 12, 4, 7, 2, 2, 1 };
    form_fx.star(c, eye[0], eye[1], long[age], tall[age], &.{ .snow, .snow, .sky });
    if (age < 3) c.disc(eye[0], eye[1], 2.8 - float(age) * 0.6, .snow, 1);
}

// the picture as paper: a snow border, brown tones that come up out of the white
fn paper(src: Canvas, frame: Rect, u: f64, v: f64, age: usize) Color {
    if (@abs(u) > frame.w / 2 - 1.5 or @abs(v) > frame.h / 2 - 1.5) return .snow;
    const index = src.index_at(frame.x + u, frame.y + v) orelse 0;
    const shown = float(age) - 3 - form_fx.noise(@intFromFloat(u + 90), @intFromFloat(v + 90)) * 5;
    if (shown < 0) return .snow;
    if (index == lab.index_of(.clear)) return if (v > 8) .orange else .sand;
    if (shown < 3) return .orange;
    const color: Color = @fromBackingInt(@as(u4, @intCast(index)));
    return sepia[4 - form_fx.rank(color)];
}

const Bent = struct { lean: f64 = 0 };

fn print(
    c: Canvas,
    src: Canvas,
    frame: Rect,
    at: [2]f64,
    scale: f64,
    age: usize,
    bent: ?Bent,
) void {
    const sway = @sin(float(age) * 0.5) * 0.12 * @max(0, 1 - float(age) / 14);
    const lean = if (bent) |b| b.lean else sway;
    const w = @round(frame.w * scale / 2);
    const h = @round(frame.h * scale / 2);
    var y = -h - 1;
    while (y <= h + 1) : (y += 1) {
        var x = -w - 1;
        while (x <= w + 1) : (x += 1) {
            const px = @round(at[0]) + x;
            const py = @round(at[1]) + y + @round(x * lean);
            const rim = @abs(x) > w or @abs(y) > h;
            if (rim and @abs(x) > w and @abs(y) > h) continue;
            c.put(px, py, if (rim) .ink else paper(src, frame, x / scale, y / scale, age));
        }
    }
}

const Part = struct { keep: f64 = 1, edge: Color = .snow, solid: ?Color = null };

// a picture or a crab in two along the line of the cut, the upper half sliding off the lower
fn split(
    c: Canvas,
    src: Canvas,
    from: [2]f64,
    to: [2]f64,
    frame: Rect,
    apart: f64,
    drop: f64,
    how: Part,
) void {
    var y = -frame.h / 2 - 2;
    while (y <= frame.h / 2 + 2) : (y += 1) {
        var x = -frame.w / 2 - 3;
        while (x <= frame.w / 2 + 3) : (x += 1) {
            const index = src.index_at(from[0] + x, from[1] + y) orelse continue;
            if (index == lab.index_of(.clear)) continue;
            const over = y + x * slope;
            const upper = over < 0;
            const px = to[0] + x + if (upper) apart * 0.8 else -apart * 0.3;
            const py = to[1] + y + if (upper) -apart * 0.45 + drop * 2 else drop;
            if (lab.torn(x, y, 3, 1 - how.keep)) continue;
            const cut = @abs(over) < 1.1;
            const own = if (cut) lab.index_of(how.edge) else index;
            const shown = if (how.solid) |s| lab.index_of(s) else own;
            c.put_raw(px, @min(py, ground + 4), shown);
        }
    }
}

fn halves(c: Canvas, src: Canvas, at: [2]f64, age: usize) void {
    if (age > 22) return;
    const apart = 6 * ease.out(.cubic, @min(1, float(age) / 8));
    const old = float(age);
    for ([_]bool{ true, false }) |upper| {
        const side: f64 = if (upper) 1 else -1;
        const turn = side * old * 0.035;
        const x0 = at[0] + side * apart * 0.7;
        const heavy: f64 = if (upper) 0.056 else 0.07;
        const y0 = at[1] - side * apart * 0.6 + heavy * old * old;
        const w = small.w / 2 + 1;
        const h = small.h / 2 + 1;
        var y = -h;
        while (y <= h) : (y += 0.7) {
            var x = -w;
            while (x <= w) : (x += 0.7) {
                const over = y + x * slope;
                if ((over < 0) != upper) continue;
                const px = x0 + x * @cos(turn) - y * @sin(turn);
                const py = y0 + x * @sin(turn) + y * @cos(turn);
                if (py > ground + 5) continue;
                if (lab.torn(x, y, 3, (old - 12) / 9)) continue;
                const rim = @abs(x) > w - 1 or @abs(y) > h - 1 or @abs(over) < 0.8;
                const lit = @abs(over) < 0.8 and age < 6;
                c.put(px, py, pick: {
                    if (lit) break :pick .snow;
                    if (rim) break :pick .ink;
                    break :pick paper(src, small, x, y, 40);
                });
            }
        }
    }
}

fn blade(c: Canvas, cast: Cast, pose: cyborg_ideas.Pose, age: usize) !void {
    if (age > 13) return;
    const hand = cast.mark("hand", pose);
    const level = form_saber.levels[0];
    if (age < 5) slash.sweep(c, .{
        .cx = pose.x + 6,
        .cy = ground - 9,
        .r0 = 20,
        .r1 = 33,
        .a0 = -98,
        .a1 = 24,
        .thick = 7 - float(age) * 1.3,
        .bands = if (age < 2) &.{ .snow, .snow, .sky, .blue } else &.{ .snow, .sky, .blue },
        .eat = ([_]f64{ 0, 0.1, 0.4, 0.66, 0.85 })[age],
        .breaks = @min(1, age / 2),
        .feather = 4,
        .floor = ground,
    });
    const len: usize = if (age < 9) level.len else 13 - age;
    if (len > 1) try form_saber.beam(cast.env, c, level, hand, 14, len);
}

// the large print in his machine hand, taken, drawn in, crushed, tossed behind him
fn held(c: Canvas, src: Canvas, pose: cyborg_ideas.Pose, t: usize, age: usize) void {
    if (t < taken + 4) {
        const to = [2]f64{ pose.x + 30, ground - 15 };
        const u = ease.out(.cubic, @min(1, float(age) / 11));
        const at = [2]f64{
            lab.mix(large.x, to[0], u),
            lab.mix(large.y, to[1], u) - 6 * @sin(u * std.math.pi),
        };
        print(c, src, large, at, 1, age + 4, null);
        return;
    }
    if (t < crushed) {
        const u = lab.part(t, taken + 4, crushed);
        print(
            c,
            src,
            large,
            .{ pose.x + lab.mix(34, 21, u), ground - lab.mix(16, 13, u) },
            1,
            40,
            .{ .lean = -0.25 * u },
        );
        return;
    }
    if (since(t, tossed)) |flown| {
        const f = float(flown);
        const x = pose.x - 2 - f * 2;
        const y = ground - 18 - f * 2.6 + f * f * 0.21;
        if (y < ground + 1) {
            crumple(c, src, large, .{ x, y }, 0.17, -f * 0.5, true);
        } else lab.chips(
            c,
            flown -| 18,
            x,
            ground,
            .{ .count = 5, .speed = 1.4, .colors = &.{ .snow, .sand, .orange } },
        );
        return;
    }
    const pressed = t - crushed;
    const steps = [_]f64{ 0.5, 0.46, 0.34, 0.3, 0.3, 0.24, 0.19, 0.17 };
    const at = [2]f64{ pose.x + 12, ground - 9 };
    crumple(c, src, large, at, steps[@min(steps.len - 1, pressed)], float(pressed / 2) * 0.7, true);
    if (pressed % 5 < 2) for (0..5) |k| {
        const a = -2.6 + float(k) * 0.52;
        const near = 9 + float(pressed % 5) * 3;
        const from = [2]f64{ at[0] + @cos(a) * near, at[1] + @sin(a) * near };
        c.line(from[0], from[1], from[0] + @cos(a) * 3, from[1] + @sin(a) * 3, &.{.snow});
    };
    lab.chips(
        c,
        pressed,
        at[0],
        at[1],
        .{ .count = 7, .size = 3, .speed = 1.8, .colors = &.{ .snow, .sand, .orange, .rust } },
    );
}

// a picture pressed into a ball: facets that do not meet, dark in the folds
fn crumple(
    c: Canvas,
    src: Canvas,
    frame: Rect,
    at: [2]f64,
    scale: f64,
    turn: f64,
    as_paper: bool,
) void {
    const round = @min(1, (1 - scale) * 1.7);
    const across = if (as_paper) scale * 1.3 else lab.mix(1, 0.62, round);
    const w = lab.mix(frame.w / 2, 15, round) * across;
    const h = lab.mix(frame.h / 2, 13, round) * (if (as_paper) scale * 1.5 else across * 1.06);
    var y = -h - 2;
    while (y <= h + 2) : (y += 1) {
        var x = -w - 2;
        while (x <= w + 2) : (x += 1) {
            const u = (@cos(turn) * x + @sin(turn) * y) / w;
            const v = (@cos(turn) * y - @sin(turn) * x) / h;
            const cell = facet(u, v);
            const jag = 0.82 + 0.34 * form_fx.noise(cell.near, 11);
            const d = lab.mix(@max(@abs(u), @abs(v)), std.math.hypot(u, v) / jag, round);
            if (d > 1.1) continue;
            const folded = round > 0.2 and cell.gap < 1.6 / w;
            const jump = (form_fx.noise(cell.near, 3) - 0.5) * 16 * round;
            const sx = u * frame.w * 0.42 + jump;
            const sy = v * frame.h * 0.42 + jump * 0.3;
            const color: Color = pick: {
                if (d > 1.0 - 0.6 / h) break :pick .ink;
                if (as_paper) break :pick paper_ball(src, frame, sx, sy, cell, folded);
                break :pick crab_ball(src, frame, sx, sy, cell, folded);
            };
            c.put(at[0] + x, at[1] + y, color);
        }
    }
}

const Facet = struct { near: usize, gap: f64, lit: bool };

fn facet(u: f64, v: f64) Facet {
    var best: f64 = 9;
    var second: f64 = 9;
    var near: usize = 0;
    var way: f64 = 0;
    for (0..9) |k| {
        const a = float(k) * 2.4;
        const r = 0.28 * @sqrt(float(k)) * (0.8 + 0.4 * form_fx.noise(k, 17));
        const dx = u - @cos(a) * r;
        const dy = v - @sin(a) * r;
        const d = std.math.hypot(dx, dy);
        if (d < best) {
            second = best;
            best = d;
            near = k;
            way = dx + dy;
        } else second = @min(second, d);
    }
    return .{ .near = near, .gap = second - best, .lit = way < 0 };
}

fn paper_ball(src: Canvas, frame: Rect, u: f64, v: f64, cell: Facet, folded: bool) Color {
    if (folded) return .rust;
    return if (cell.lit) .snow else paper(src, frame, u, v, 40);
}

fn crab_ball(src: Canvas, frame: Rect, u: f64, v: f64, cell: Facet, folded: bool) Color {
    if (folded) return .ink;
    const index = src.index_at(frame.x + u, frame.y + v) orelse 0;
    const bare = index == lab.index_of(.clear) or index == lab.index_of(.ink);
    if (!bare and cell.near % 3 != 0) return @fromBackingInt(@as(u4, @intCast(index)));
    if (cell.near % 2 == 0) return if (cell.lit) .orange else .rust;
    return if (cell.lit) .blue else .navy;
}
