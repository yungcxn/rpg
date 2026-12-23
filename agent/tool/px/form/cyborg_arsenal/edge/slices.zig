//! take c, slices: a bite cuts the foe's own picture, its slices slip along the blade

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");
const bite_scene = @import("bite_scene.zig");
const cutout = @import("cutout.zig");
const foe_stance = @import("foe_stance.zig");

const float = kit.float;

pub const take: bite_scene.Take = .{
    .rhythm = .{
        .teeth = .{ &.{3}, &.{3}, &.{3} },
        .late = .{ 6, 6, 6 },
        .hang = 4,
        .flies_on = true,
    },
    .lies = 22,
    .tumbles = false,
    .under = under,
    .behind = behind,
    .foe = foe,
    .front = front,
};

const Line = struct { at: [2]f64, angle: f64, slab: bool = false };
// px the pieces stand apart at the last bite, frames of light over it, the frame it claps shut
const open_gap = 4.5;
const flash = 2;
const shuts = 7;

// all bites of a cut open one wound, there the last one falls too
fn line_of(bite: HitReel.Bite, x: f64, age: usize) Line {
    if (bite.flown) return .{ .at = .{ x, kit.ground - lance_height }, .angle = 0 };
    const high = height_of(bite);
    return .{ .at = .{ x, kit.ground - up_at(bite, age) - high }, .angle = tilt_of(bite.cut) };
}

// where his blade is as the lance strikes
const lance_height = 5;

fn height_of(bite: HitReel.Bite) f64 {
    if (bite.cut == .lance) return lance_height;
    return if (bite.foe == .heavy) 13 else 8;
}

fn up_at(bite: HitReel.Bite, age: usize) f64 {
    const half: f64 = if (bite.foe == .heavy) 7 else 10;
    return foe_stance.raised(foe_stance.after(bite, age, true), half);
}

fn tilt_of(cut: HitReel.Cut) f64 {
    return switch (cut) {
        .chop, .saw => 24,
        .back => -32,
        .lance => 0,
    };
}

// the last bite: one cut through the middle; level 2 a second one across it; at level 3 they lie
// side by side and the foe stands in slabs
fn crossed(reel: *const HitReel, bite: HitReel.Bite, x: f64, up: f64, out: *[3]Line) []const Line {
    const angle = tilt_of(bite.cut);
    const heavy = bite.foe == .heavy;
    const at = [2]f64{ x, kit.ground - up - height_of(bite) };
    out[0] = .{ .at = at, .angle = angle, .slab = reel.level == 2 };
    if (reel.level == 0) return out[0..1];
    if (reel.level == 1) {
        out[1] = .{ .at = at, .angle = if (angle == 0) 40 else -angle * 1.15 };
        return out[0..2];
    }
    const thick: f64 = if (heavy) 7 else 3;
    out[1] = .{ .at = kit.polar(at, angle - 90, thick), .angle = angle, .slab = true };
    out[2] = .{ .at = kit.polar(at, angle + 90, thick), .angle = angle, .slab = true };
    if (bite.cut == .lance) {
        out[1].at[1] = at[1] - 6;
        return out[0..2];
    }
    // a small foe is too low for the middle one
    return if (heavy) out else out[1..3];
}

/// the newest string of bites on a foe
fn string(bites: []const HitReel.Bite) []const HitReel.Bite {
    if (bites.len == 0) return bites;
    return bites[bites.len - 1 - bites[bites.len - 1].nth ..];
}

// the light between the slices falls on the grass
fn under(c: Canvas, reel: *const HitReel, t: usize) void {
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (!bite.last or age > 6) continue;
        kit.glow(c, reel.spot(bite.foe, bite.at), 15 + 4 * float(reel.level) - float(age), .lime);
    }
}

// a cut as light: a lens, thickest in the foe, a needle past both sides of it
fn lens(c: Canvas, line: Line, half: f64, wide: f64, hollow: f64, tone: kit.Color) void {
    cut_short(c, line, .{ half, half }, wide, hollow, tone);
}

// `halves_of`: how far it goes before and after its middle
fn cut_short(
    c: Canvas,
    line: Line,
    halves_of: [2]f64,
    wide: f64,
    hollow: f64,
    tone: kit.Color,
) void {
    const unit = kit.polar(.{ 0, 0 }, line.angle, 1);
    const room = (kit.ground + 1 - line.at[1]) / @max(0.02, @abs(unit[1]));
    const back = if (unit[1] < 0) @min(halves_of[0], room) else halves_of[0];
    const ahead = if (unit[1] > 0) @min(halves_of[1], room) else halves_of[1];
    var d = -back;
    while (d <= ahead) : (d += 0.4) {
        // the light lets go of the foe first, the two needles run on
        if (@abs(d) < hollow or (d < 0 and hollow > 0 and d > -hollow - 8)) continue;
        const w = wide * (1 - @abs(d) / (if (d < 0) back else ahead));
        const p = kit.polar(line.at, line.angle, d);
        c.disc(p[0], p[1], @max(0.4, w), tone, 1);
    }
}

fn behind(c: Canvas, reel: *const HitReel, t: usize) void {
    const ramp = cutout.ramps[reel.level];
    for ([_]HitReel.Foe{ .heavy, .crab }) |who| {
        var list: [48]HitReel.Bite = undefined;
        const cuts = string(reel.fallen(who, t, &list));
        if (cuts.len == 0) continue;
        const newest = cuts[cuts.len - 1];
        const age = t - newest.at;
        const grown = float(reel.level);
        if (!newest.last) {
            if (age > 2) continue;
            const line = line_of(newest, reel.spot(who, t), age);
            const half = 17 + 2 * grown + 2 * float(newest.nth);
            const wide = 2.1 - 0.7 * float(age);
            lens(c, line, half + 1, wide + 1.1, 0, ramp[2]);
            lens(c, line, half, wide, 0, ramp[@min(1, age)]);
            continue;
        }
        if (age > @as(usize, if (reel.level == 2) 8 else 4)) continue;
        const now = float(age);
        const hollow = if (age < flash) 0 else 13 + 9 * (now - flash);
        var cross: [3]Line = undefined;
        const lines = crossed(reel, newest, reel.spot(who, newest.at), up_at(newest, 0), &cross);
        const main = cross[0];
        const half = 31 + 5 * grown + now * 2;
        // the lance's light is born in the foe, thin as his blade: clear of his face
        const thrust = newest.cut == .lance;
        const back = if (thrust) thrust_back else half;
        const full = if (thrust) 2.7 else 4.4 + 0.5 * grown;
        const wide = full * (if (age < flash) 1 - 0.13 * now else 0.5);
        // at level 3 its front half is what flies on
        const flies = reel.level == 2 and who == .crab;
        const waits: f64 = if (age < flash) 32 else 0;
        const front_half = if (flies) waits else half;
        const edge: kit.Color = if (age == 0) .ink else ramp[2];
        cut_short(c, main, .{ back + 2, front_half + 1 }, wide + 1.2, hollow, edge);
        cut_short(c, main, .{ back, front_half }, wide, hollow, ramp[if (age < 4) 0 else 1]);
        if (reel.level == 2 and age < flash) for (lines) |line| {
            cut_short(c, line, .{ @min(back, half * 0.8) + 1.5, 30 }, 1.7, 0, edge);
            cut_short(c, line, .{ @min(back, half * 0.8), 28 }, 0.8, 0, ramp[0]);
        };
        if (reel.level == 2) flown_cut(c, reel, newest, main, age);
    }
}

// level 3: the long cut goes on by itself, a sword's length: after the chop through the grass,
// after the lance into who stands behind
fn flown_cut(c: Canvas, reel: *const HitReel, bite: HitReel.Bite, line: Line, age: usize) void {
    if (age < 1 or bite.foe == .heavy) return;
    const ramp = cutout.ramps[2];
    const now = float(age);
    // only the lance's has to wait for the light over the foe
    const far = HitReel.flown_far(age) + @as(f64, if (bite.cut == .lance) 0 else 14);
    const along = bite.cut == .chop;
    const mid: Line = .{
        .at = if (along)
            .{ line.at[0] + far, kit.ground - 1 }
        else
            kit.polar(line.at, line.angle, far),
        .angle = if (along) 0 else line.angle,
    };
    const half = 16 * (1 - now / 11);
    lens(c, mid, half + 1, 3.4 - now * 0.2, 0, ramp[2]);
    lens(c, mid, half, 2.2 - now * 0.2, 0, ramp[if (age < 5) 0 else 1]);
    if (along) kit.clods(c, .{ mid.at[0], kit.ground }, age, reel.level + bite.at, .{
        .n = 5,
        .up = 1.8,
        .out = 1.2,
        .colors = &.{ .lime, .navy },
        .grass = true,
        .rest = 2,
    });
}

const thrust_back = 10;

const Piece = struct { away: [2]f64, over: bool, edge: f64, key: usize };

// the piece a point belongs to and the way it leaves the middle
fn piece_at(lines: []const Line, x: f64, y: f64) Piece {
    var out: Piece = .{ .away = .{ 0, 0 }, .over = false, .edge = 99, .key = 0 };
    for (lines) |line| {
        const unit = kit.polar(.{ 0, 0 }, line.angle, 1);
        const across = (y - line.at[1]) * unit[0] - (x - line.at[0]) * unit[1];
        const side: f64 = if (across > 0) 1 else -1;
        out.away[0] -= unit[1] * side;
        out.away[1] += unit[0] * side;
        out.key = out.key * 2 + @intFromBool(across > 0);
        out.over = across <= 0;
        out.edge = @min(out.edge, @abs(across));
    }
    // slabs go by their place in the stack, pieces round a middle all as far
    const slabs = lines[0].slab;
    const long = if (slabs) 2 else @max(0.01, std.math.hypot(out.away[0], out.away[1]));
    out.away = .{ out.away[0] / long, out.away[1] / long };
    if (slabs) out.over = @popCount(out.key) % 2 == 0;
    return out;
}

fn foe(c: Canvas, reel: *const HitReel, _: usize, shown: bite_scene.Shown) void {
    if (shown.bites.len == 0) return bite_scene.lay_plain(c, shown.layer);
    const cuts = string(shown.bites);
    const newest = cuts[cuts.len - 1];
    const age = shown.bitten.?;
    if (!newest.last) return wound(c, reel, shown, line_of(newest, shown.x, age), age);
    var cross: [3]Line = undefined;
    // in the air it parts through its middle, so that no piece is a crumb
    const up = if (shown.thrown == null) up_at(newest, age) else 8 - lance_height;
    const lines = crossed(reel, newest, shown.x, up, &cross);
    if (shown.thrown) |flown| return apart(c, reel, shown, &cross, lines.len, flown);
    if (age > shuts) return healed(c, reel, shown, lines, age);
    const ramp = cutout.ramps[reel.level];
    const dark = darks[reel.level];
    // struck shut in the light, then it stands open, sinks and claps to
    const share = ([shuts + 1]f64{ 0.7, 0.85, 1, 1, 1, 0.9, 0.5, -0.2 })[age];
    const unit = kit.polar(.{ 0, 0 }, lines[0].angle, 1);
    for (shown.layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const x = float(i % c.w);
        const y = float(i / c.w);
        const piece = piece_at(lines, x, y);
        const above = piece_at(lines[0..1], x, y).over;
        const over = if (lines[0].slab) piece.over else above;
        // the thick green blade lies in this gap
        const rises: f64 = if (lines[0].slab and newest.cut == .lance and above) 3 else 0;
        const side: f64 = if (over) 3 * share else -3 * share;
        const to = [2]f64{
            x + @round(piece.away[0] * open_gap * share + unit[0] * side),
            y + @round((piece.away[1] * open_gap - rises) * share + unit[1] * side),
        };
        if (to[1] > kit.ground + 3) continue;
        const ink = index == @backingInt(kit.Color.ink);
        if (piece.edge < @as(f64, if (lines[0].slab) 0.5 else 0.9)) {
            c.put(to[0], to[1], ramp[if (age < flash) 0 else 1]);
        } else if (age < flash) {
            c.put(to[0], to[1], if (ink) .ink else dark);
        } else c.put_raw(to[0], to[1], index);
    }
}

// the struck foe against its cuts: the darkest step of the blade that still shows its lines
const darks = [3]kit.Color{ .navy, .wine, .navy };

// a small bite: the upper half is prised up, a px further each time, and it stays open
fn wound(c: Canvas, reel: *const HitReel, shown: bite_scene.Shown, line: Line, age: usize) void {
    const ramp = cutout.ramps[reel.level];
    const bite = shown.bites[shown.bites.len - 1];
    const closing: f64 = if (bite.flown and age > 6) float(age - 6) else 0;
    const kick: f64 = if (age < 2) 1 else 0;
    const open = @max(0, 1 + @min(3, float(bite.nth)) + kick - closing);
    const unit = kit.polar(.{ 0, 0 }, line.angle, 1);
    const off = [2]f64{ @round(unit[1] * open + unit[0] * open * 0.6), -@round(unit[0] * open) };
    const light = ramp[@min(1, age / 3)];
    for (0..2) |pass| for (shown.layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const x = float(i % c.w);
        const y = float(i / c.w);
        const piece = piece_at(&.{line}, x, y);
        if (pass == 1) {
            const by = if (piece.over) off else .{ 0, 0 };
            c.put_raw(x + by[0], y + by[1], index);
        } else if (piece.edge < 1 and open > 0) for (0..9) |k| {
            const share = float(k) / 8;
            const deep = open > 2 and share > 0.3 and share < 0.75 and age > 1;
            const tone = if (deep) ramp[2] else light;
            c.put(x + @round(off[0] * share), y + @round(off[1] * share), tone);
        };
    };
}

// shut again: the cut stays a while as a thin line and goes out
fn healed(
    c: Canvas,
    reel: *const HitReel,
    shown: bite_scene.Shown,
    lines: []const Line,
    age: usize,
) void {
    const ramp = cutout.ramps[reel.level];
    bite_scene.lay_plain(c, shown.layer);
    const heat = age / 7;
    if (heat > 3) return;
    for (shown.layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const x = float(i % c.w);
        const y = float(i / c.w);
        if (piece_at(lines, x, y).edge < 0.6) c.put(x, y, ramp[heat]);
    }
}

// felled by the lance: thrown up it comes apart where it was cut, each piece falls by itself
fn apart(
    c: Canvas,
    reel: *const HitReel,
    shown: bite_scene.Shown,
    cross: *[3]Line,
    count: usize,
    age: usize,
) void {
    const ramp = cutout.ramps[reel.level];
    const lying = bite_scene.flight + 7;
    if (kit.since(age, lying)) |gone| {
        if (gone < cutout.crumbles) {
            const layer = kit.fresh(reel.cast) catch return;
            apart(layer, reel, shown, cross, count, lying - 1);
            cutout.crumble(layer, gone);
            bite_scene.lay_plain(c, layer);
        }
        return chips(c, shown.x, gone);
    }
    if (reel.level == 2) return in_three(c, shown, age);
    for (cross[0..count]) |*line| {
        line.at[1] -= shown.lift;
        line.angle += 20;
    }
    const lines = cross[0..count];
    var low: [8]f64 = @splat(0);
    for (shown.layer.px, 0..) |index, i| if (index != 0) {
        const y = float(i / c.w);
        const key = piece_at(lines, float(i % c.w), y).key;
        low[key] = @max(low[key], y);
    };
    const now = float(age);
    for (shown.layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const x = float(i % c.w);
        const y = float(i / c.w);
        const piece = piece_at(lines, x, y);
        const reach = low[piece.key] + shown.lift;
        const up = 4 - 1.3 * piece.away[1];
        const own = up * (now + 1) - 0.35 * (now + 1) * (now + 1);
        const down = @min(kit.ground - reach, -own);
        const out = 5 + @min(now, bite_scene.flight + 1) * 0.9;
        const to = [2]f64{ x + @round(piece.away[0] * out), y + @round(shown.lift + down) };
        const heat: usize = @intFromFloat(@min(3, now / 6));
        if (piece.edge < 0.9) c.put(to[0], to[1], ramp[heat]) else c.put_raw(to[0], to[1], index);
    }
}

// what lies there goes to bits of shell
fn chips(c: Canvas, x: f64, gone: usize) void {
    for ([3]f64{ -11, 0, 11 }, 0..) |side, k| {
        cutout.scatter(c, .{ x + side, kit.ground - 4 }, gone + 2, 23 + k * 11, .{
            .n = 4,
            .aim = -90 + side * 4,
            .fan = 45,
            .speed = 1.6,
            .rest = 4,
        });
    }
}

// level 3: claw, shell and hind legs as three big pieces, thrown on by the lance; each turns
// over, comes down by itself and lies
fn in_three(c: Canvas, shown: bite_scene.Shown, age: usize) void {
    const Part = struct { from: f64, to: f64, out: f64, up: f64, turn: f64 };
    const parts = [3]Part{
        .{ .from = -30, .to = -4, .out = -1.9, .up = 3.4, .turn = -30 },
        .{ .from = -4, .to = 4, .out = -0.5, .up = 4.6, .turn = 30 },
        .{ .from = 4, .to = 30, .out = 1.3, .up = 2.9, .turn = 45 },
    };
    const fall = 0.76;
    const middle = kit.ground - 7;
    for (parts) |part| {
        const airborne = @min(float(age) + 1, 2 * part.up / fall);
        const down = @min(3, float(age) + 1 - airborne);
        const high = kit.toss(airborne, part.up, fall) + @max(0, down * (2 - down));
        const own = (@max(part.from, -10) + @min(part.to, 10)) / 2;
        // it lies flat on its side or on its back, never askew
        const turned = part.turn * @round(airborne);
        const angle = if (high < 0.5) @round(turned / 90) * 90 else turned;
        const at = [2]f64{ @round(shown.x + own + part.out * airborne), @round(middle - high) };
        const unit = kit.polar(.{ 0, 0 }, angle, 1);
        const rest: f64 = if (high < 0.5) 3 else 0;
        var dy: f64 = -13;
        while (dy <= 13) : (dy += 1) {
            var dx: f64 = -13;
            while (dx <= 13) : (dx += 1) {
                const across = unit[0] * dx + unit[1] * dy + own;
                if (across < part.from or across >= part.to) continue;
                const row = middle - shown.lift + unit[0] * dy - unit[1] * dx;
                const index = shown.layer.index_at(shown.x + across, row) orelse continue;
                if (index == 0 or at[1] + dy + rest > kit.ground) continue;
                const open = (part.from > -30 and across < part.from + 1) or
                    (part.to < 30 and across >= part.to - 1);
                const cooled: kit.Color = if (age < 6) .snow else .lime;
                if (open) {
                    c.put(at[0] + dx, at[1] + dy + rest, cooled);
                } else c.put_raw(at[0] + dx, at[1] + dy + rest, index);
            }
        }
    }
}

fn front(c: Canvas, reel: *const HitReel, t: usize) void {
    const ramp = cutout.ramps[reel.level];
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (!bite.last) continue;
        const shut = kit.since(age, shuts) orelse continue;
        if (bite.cut == .lance) continue;
        // the slices clap together
        const at = [2]f64{ reel.spot(bite.foe, t), kit.ground - 9 };
        if (shut < 3) for ([2]f64{ 0, 180 }) |aim| {
            const a = kit.polar(at, aim - 8, 12 + 2 * float(shut));
            const b = kit.polar(at, aim - 8, 17 + 2 * float(shut) - float(shut));
            c.line(a[0], a[1], b[0], b[1], &.{ramp[shut]});
        };
        cutout.scatter(c, at, shut, bite.at, .{ .n = 1 + reel.level, .aim = -80, .rest = 4 });
    }
}
