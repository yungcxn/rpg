//! take b, grind: the blade is a saw: sparks pour off the seam, more with every bite

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");
const bite_scene = @import("bite_scene.zig");
const cutout = @import("cutout.zig");
const ribbon_blade = @import("ribbon_blade.zig");

const float = kit.float;

pub const take: bite_scene.Take = .{
    .rhythm = .{
        // the saw takes hold: closer and closer
        .teeth = .{ &.{ 5, 4 }, &.{ 5, 4, 3 }, &.{ 5, 4, 3 } },
        .late = .{ 5, 5, 5 },
        .hang = 3,
    },
    .lies = 13,
    .under = under,
    .behind = behind,
    .foe = foe,
    .front = front,
    .edge = teeth,
};

const seam_life = 20;

// the sparks light the grass
fn under(c: Canvas, reel: *const HitReel, t: usize) void {
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (!bite.last or age > 9) continue;
        kit.glow(c, bite.point[0], (13 + 3 * float(reel.level)) * (1 - float(age) / 11), .lime);
    }
}

fn aim_of(bite: HitReel.Bite) f64 {
    if (bite.foe == .heavy) return -136;
    return switch (bite.cut) {
        // the teeth of a saw throw their sparks the way the blade runs
        .chop, .saw => -26,
        .back => -58,
        .lance => -22,
    };
}

fn behind(c: Canvas, reel: *const HitReel, t: usize) void {
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (bite.last) {
            spray(c, reel, bite, age, .{
                .aim = aim_of(bite),
                .seed = bite.at,
            });
            if (reel.level > 0) spray(c, reel, bite, age, .{
                .aim = second(bite),
                .seed = bite.at + 31,
                .thin = true,
            });
            embers(c, reel, bite, age);
            continue;
        }
        if (t >= bite.at + 4 or stuck_deeper(reel, bite, t)) continue;
        fan(c, reel, bite, age, .{ .aim = aim_of(bite), .seed = t });
        if (reel.level == 0 or bite.nth == 0 or toothed(reel, bite)) continue;
        fan(c, reel, bite, age, .{ .aim = second(bite), .seed = t + 31, .thin = true });
    }
}

// held in the heavy foe the teeth are enough: light on light would hide it
fn toothed(reel: *const HitReel, bite: HitReel.Bite) bool {
    return reel.level == 2 and bite.cut == .saw and !bite.last;
}

fn stuck_deeper(reel: *const HitReel, bite: HitReel.Bite, t: usize) bool {
    for (reel.bites[0..reel.bite_count]) |other| {
        if (other.at > bite.at and other.at <= t) return true;
    }
    return false;
}

// from level 2 on a thin jet goes back past his shoulder too
fn second(bite: HitReel.Bite) f64 {
    if (bite.foe == .heavy) return -48;
    return if (bite.cut == .back) -168 else -152;
}

fn front(c: Canvas, reel: *const HitReel, t: usize) void {
    // it falls apart where it was sawn: the last of the heat bursts out of the cut
    if (kit.since(t, reel.thrown_at + bite_scene.flight)) |age| {
        var split = reel.bites[0];
        split.point = .{ reel.spot(.crab, t), kit.ground - 6 };
        split.last = true;
        spray(c, reel, split, age, .{ .aim = -86, .seed = 77 });
    }
    for (reel.bites[0..reel.bite_count]) |bite| {
        const age = cutout.age_of(bite, t) orelse continue;
        if (age > 26) continue;
        if (bite.last and reel.level == 2) loose_teeth(c, reel, bite, age);
        if (bite.last) cutout.scatter(c, bite.point, age, bite.at, .{
            .n = 2 + reel.level,
            .aim = aim_of(bite),
            .speed = 3.4,
            .rest = 4,
        });
        if (age > 0) continue;
        const ramp = cutout.ramps[reel.level];
        const wide: f64 = if (bite.last) 2.2 else 1.2;
        c.disc(bite.point[0], bite.point[1], wide + 1.2, ramp[2], 1);
        c.disc(bite.point[0], bite.point[1], wide, .snow, 1);
    }
}

const Fan = struct { aim: f64, seed: usize, thin: bool = false };

fn ray(c: Canvas, ramp: [4]kit.Color, a: [2]f64, b: [2]f64, wide: f64, heat: usize) void {
    if (a[1] > kit.ground) return;
    const end = [2]f64{ b[0], @min(b[1], kit.ground) };
    // cold it is a thin dart
    if (heat >= 2) return c.line(a[0], a[1], end[0], end[1], &.{ramp[2]});
    kit.bar(c, a, end, wide + 1.6, 1, &.{ramp[2]});
    kit.bar(c, a, kit.mix(a, end, 0.8), wide, 0.6, &.{ramp[heat]});
    kit.bar(c, kit.mix(a, end, 0.45), end, 1, 0.6, &.{ramp[heat + 1]});
}

// a tooth's fan: another set of rays each frame, longer and more of them each time
fn fan(c: Canvas, reel: *const HitReel, bite: HitReel.Bite, age: usize, how: Fan) void {
    const tooth = float(bite.nth);
    const whole = if (toothed(reel, bite)) 2 else 4 + bite.nth / 2;
    const n: usize = if (how.thin) 3 else whole;
    const open: f64 = if (how.thin) 7 else 16 + 5 * tooth;
    const long = (21 + 3 * tooth) * (if (age % 2 == 0) @as(f64, 1) else 0.8);
    for (0..n) |k| {
        const side = float(k) / float(n - 1) * 2 - 1;
        const angle = how.aim + side * open + 60 / float(n) * (form_fx.noise(k, how.seed) - 0.5);
        // a long one beside a short one, never a feather
        const share = (if ((k + how.seed) % 2 == 0) @as(f64, 1) else 0.55) -
            0.2 * form_fx.noise(k * 3, how.seed + 7);
        const a = kit.polar(bite.point, angle, 5);
        ray(c, cutout.ramps[reel.level], a, kit.polar(bite.point, angle, long * share), 1, 0);
    }
}

// the last tooth: the longest rays, whole for a frame, then they tear loose and fall as darts
fn spray(c: Canvas, reel: *const HitReel, bite: HitReel.Bite, age: usize, how: Fan) void {
    // where the slit is torn it needs the room
    const whole: usize = if (reel.level == 2) 6 else 8;
    const n = if (how.thin) 3 else whole;
    const open: f64 = if (how.thin) 8 else 44;
    const full: f64 = (if (how.thin) @as(f64, 28) else 36) + 3 * float(reel.level);
    const now = float(age);
    for (0..n) |k| {
        const side = float(k) / float(n - 1) * 2 - 1;
        const angle = how.aim + side * open + 60 / float(n) * (form_fx.noise(k, how.seed) - 0.5);
        const even = k % 2 == 0;
        const share = (if (even) @as(f64, 1) else 0.6) - 0.2 * form_fx.noise(k * 3, how.seed);
        const lasts: f64 = if (even) 7 else 5;
        if (now >= lasts) continue;
        const gone = ease.out(.cubic, now / lasts);
        const sink = 0.16 * now * now;
        const far = full * share * (1 + 0.35 * gone);
        // clear of the foe, or both are one white tangle
        const near = @min(far - 2, 12 + (full * share - 5) * 1.2 * gone);
        const a = kit.polar(bite.point, angle, near);
        const b = kit.polar(bite.point, angle, far);
        const wide: f64 = if (how.thin) 1 else 1.9 * (1 - 0.6 * gone);
        const heat = @as(usize, @intFromBool(age > 1)) + @intFromBool(age > 4);
        const low = [2]f64{ b[0], b[1] + sink };
        ray(c, cutout.ramps[reel.level], .{ a[0], a[1] + sink }, low, wide, heat);
    }
}

// a few hop on over the grass
fn embers(c: Canvas, reel: *const HitReel, bite: HitReel.Bite, age: usize) void {
    if (age < 4 or age > 15) return;
    const ramp = cutout.ramps[reel.level];
    for (0..4 + reel.level) |k| {
        const side: f64 = if (bite.foe == .heavy) -1 else 1;
        const way = [2]f64{ side * (2 + 3 * form_fx.noise(k, bite.at)), -1.6 };
        const at = at_time(bite.point, way, float(age));
        const last = at_time(bite.point, way, float(age) - 0.7);
        c.line(last[0], last[1], at[0], at[1], &.{ramp[@min(3, age / 4)]});
    }
}

fn at_time(from: [2]f64, way: [2]f64, now: f64) [2]f64 {
    const live = @max(0, now);
    const drag = (1 - std.math.pow(f64, 0.86, live)) / 0.14;
    const x = from[0] + way[0] * drag;
    const y = from[1] + way[1] * drag + 0.16 * live * live;
    if (y <= kit.ground) return .{ x, y };
    const over = y - kit.ground;
    return .{ x, kit.ground - @min(4, over * 0.6) * @max(0, 1 - over / 9) };
}

// level 3: the blade's own edge grows teeth, and they run along it like a chain
fn teeth(c: Canvas, reel: *const HitReel, t: usize) void {
    if (reel.level != 2) return;
    const step = reel.steps[t];
    var newest: ?HitReel.Bite = null;
    for (reel.bites[0..reel.bite_count]) |bite| if (bite.at <= t) {
        newest = bite;
    };
    const bite = newest orelse return;
    const age = t - bite.at;
    if (bite.last and age > 2) return;
    const held = toothed(reel, bite);
    const grown = @min(@as(f64, if (held) 1 else 2), float(bite.nth));
    const tall: f64 = if (bite.last) 5.5 else 2.5 + grown;
    // none over the foe or past it
    const edge: f64 = if (bite.foe == .heavy) 11 else 9;
    const clear = if (held or bite.last) reel.spot(bite.foe, t) - edge else float(c.w);
    const layer = kit.fresh(reel.cast) catch return;
    const along = kit.polar(.{ 0, 0 }, step.angle, 1);
    const run = @mod(float(t) * 2.5, tooth_gap);
    for ([2]f64{ -1, 1 }) |side| {
        var d = 7 + (if (side < 0) run else tooth_gap - run);
        while (d < reel.reach() - 1) : (d += tooth_gap) {
            const on = kit.polar(step.hand, step.angle, d);
            if (on[0] > clear) break;
            const out = [2]f64{ -along[1] * side, along[0] * side };
            const root = [2]f64{ on[0] + out[0] * 1.5, on[1] + out[1] * 1.5 };
            // hooked the way the chain runs
            const lean = 2.5 * -side;
            spike(layer, root, .{
                along[0] * lean + out[0] * (tall + 1.5),
                along[1] * lean + out[1] * (tall + 1.5),
            }, .snow);
        }
    }
    ribbon_blade.ring(layer, null, .navy);
    ribbon_blade.lay_above(c, layer);
}

const tooth_gap = 7;

// a tooth: broad at its root, one px at its point
fn spike(c: Canvas, root: [2]f64, out: [2]f64, tone: kit.Color) void {
    const long = std.math.hypot(out[0], out[1]);
    const unit = [2]f64{ out[0] / long, out[1] / long };
    var d: f64 = 0;
    while (d <= long) : (d += 0.4) {
        const half = 2.2 * (1 - d / long);
        var side = -half;
        while (side <= half) : (side += 0.4) c.put(
            root[0] + unit[0] * d - unit[1] * side,
            root[1] + unit[1] * d + unit[0] * side,
            tone,
        );
    }
}

fn torn_along(bite: HitReel.Bite) f64 {
    return switch (bite.cut) {
        .chop => 84,
        .saw => 28,
        .back => -40,
        .lance => 0,
    };
}

// frames it is one dark shape
const torn_dark = 4;

// the last bite of the toothed blade: a ragged line through the whole foe, light, then a black
// crack that closes from its ends
fn rip(c: Canvas, shown: bite_scene.Shown, bite: HitReel.Bite, age: usize) void {
    if (age > 12) return;
    const angle = torn_along(bite);
    const long: f64 = 22 - 1.6 * float(age -| 3);
    const at = [2]f64{ shown.x, bite.point[1] - shown.lift };
    const unit = kit.polar(.{ 0, 0 }, angle, 1);
    const tone: kit.Color = if (age < torn_dark) .snow else .ink;
    const tall: f64 = if (shown.foe == .heavy) 3 else 2.2;
    var d = -long;
    while (d <= long) : (d += 0.3) {
        // the saw's own teeth: a slow way out, a sharp one back
        const jag = tall * (@mod(d + 70, 5) / 5 - 0.5);
        for ([3]f64{ -0.6, 0, 0.6 }) |half| {
            const side = jag + half;
            const x = at[0] + unit[0] * d - unit[1] * side;
            const y = at[1] + unit[1] * d + unit[0] * side;
            const index = shown.layer.index_at(x, y) orelse continue;
            if (index != 0) c.put(x, y, tone);
        }
    }
}

fn flung(bite: HitReel.Bite) f64 {
    return switch (bite.cut) {
        .chop => -24,
        .back => -44,
        .lance => -14,
        .saw => -118,
    };
}

// its teeth break off and fly on along the cut, turn over, stick in the grass and go out
fn loose_teeth(c: Canvas, reel: *const HitReel, bite: HitReel.Bite, age: usize) void {
    if (age < 1) return;
    const layer = kit.fresh(reel.cast) catch return;
    const now = float(age);
    for (0..5) |k| {
        const own = flung(bite) + 54 * (float(k) / 4 - 0.5);
        const push = kit.polar(.{ 0, 0 }, own, ([5]f64{ 5, 9.5, 6.5, 11, 6 })[k]);
        const from = kit.polar(bite.point, own, 13 + 3 * float(k % 2));
        const far = 5 * (1 - std.math.pow(f64, 0.8, now));
        const x = from[0] + push[0] * far;
        const y = @min(kit.ground - 1, from[1] + push[1] * far - 0.8 * now + 0.16 * now * now);
        if (age > 6 + k % 3) continue;
        const long: f64 = if (age > 5) 3.4 else 5;
        const tone: kit.Color = if (age < 6) .snow else .lime;
        spike(layer, .{ x, y }, kit.polar(.{ 0, 0 }, own + 50 * now, long), tone);
    }
    ribbon_blade.ring(layer, null, .navy);
    bite_scene.lay_plain(c, layer);
}

// the cuts glow on in the shell and cool; just after the last bite all of them are white again
fn foe(c: Canvas, reel: *const HitReel, t: usize, shown: bite_scene.Shown) void {
    const ramp = cutout.ramps[reel.level];
    const flash = shown.bitten != null and shown.bitten.? == 0;
    if (shown.thrown) |age| if (age >= bite_scene.flight) return apart(c, reel, shown, age);
    if (shown.bites.len == 0) return bite_scene.lay_plain(c, shown.layer);
    const newest = shown.bites[shown.bites.len - 1];
    const torn = newest.last and reel.level == 2;
    const cut_dark = newest.last and shown.bitten.? < @as(usize, if (torn) torn_dark else 2);
    if (cut_dark) {
        cutout.print(c, shown.layer, darkest[reel.level], .ink);
    } else if (flash) {
        lit(c, shown.layer, ramp, toothed(reel, newest));
    } else bite_scene.lay_plain(c, shown.layer);
    // torn right through it shows the one slit, no other light on it
    if (torn) return rip(c, shown, newest, t - newest.at);
    for (shown.bites) |bite| {
        const cold = t - bite.at;
        const same = newest.last and bite.at + newest.nth * 6 > newest.at;
        const age = if (same) t - newest.at else cold;
        if (age > seam_life) continue;
        // navy on the shell is a slot, not a glow: green stays green
        const coldest: usize = if (reel.level == 2) 1 else 2;
        const heat = @min(coldest, (age + 1) / 7);
        seam(c, reel, shown, bite, ramp[heat]);
    }
    if (!newest.last) return;
    if (reel.level > 0) drip(c, reel, shown, newest, t - newest.at);
}

// a tooth lights the shell from inside, in the colour of the blade
fn lit(c: Canvas, layer: Canvas, ramp: [4]kit.Color, dark_horn: bool) void {
    for (layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const color: kit.Color = @fromBackingInt(@as(u4, @intCast(index)));
        const step = form_fx.rank(color);
        const tone = if (color == .ink) color else ramp[3 - @min(3, step -| 1)];
        // a white horn would melt into the blade's teeth
        c.set(i % layer.w, i / layer.w, if (dark_horn and tone == .snow) .navy else tone);
    }
}

fn seam(
    c: Canvas,
    reel: *const HitReel,
    shown: bite_scene.Shown,
    bite: HitReel.Bite,
    tone: kit.Color,
) void {
    const at = [2]f64{
        shown.x + bite.point[0] - reel.spot(bite.foe, bite.at),
        bite.point[1] - shown.lift,
    };
    const long: f64 = if (bite.last) 13 else 6 + float(bite.nth);
    const level = @abs(@cos(std.math.degreesToRadians(bite.angle))) > 0.7;
    var d = -long;
    while (d <= long) : (d += 0.5) {
        var p = kit.polar(at, bite.angle, d);
        // a sawn edge, not a ruled one
        const jag: f64 = if (@mod(@floor((d + 40) / 3), 2) == 0) 0 else 1;
        p[if (level) 1 else 0] += jag;
        const covered = shown.layer.index_at(p[0], p[1]) orelse continue;
        // the horn is no shell
        const horn = covered == @backingInt(kit.Color.sand);
        if (covered != 0 and !horn) c.put(p[0], p[1], tone);
    }
}

const darkest = [3]kit.Color{ .navy, .wine, .navy };

// the cut runs hot: two drops fall out of its low end, splash and die in the grass
fn drip(
    c: Canvas,
    reel: *const HitReel,
    shown: bite_scene.Shown,
    bite: HitReel.Bite,
    age: usize,
) void {
    const ramp = cutout.ramps[reel.level];
    for (0..2) |k| {
        const own = kit.since(age, 5 + k * 6) orelse continue;
        const x = shown.x - 4 + 7 * float(k);
        const from = bite.point[1] + 3 - shown.lift;
        const y = from + 0.45 * float(own * own);
        if (y < kit.ground) {
            c.line(x, y - 2 - 0.4 * float(own), x, y, &.{ramp[1]});
            c.put(x, y, ramp[0]);
            continue;
        }
        const fell: usize = @intFromFloat(@ceil(@sqrt(@max(0, kit.ground - from) / 0.45)));
        const lain = own - fell;
        if (lain > 5) continue;
        const wide = 1 + float(lain);
        const tone = ramp[@min(2, 1 + lain / 3)];
        c.put(x - wide, kit.ground - @as(f64, if (lain < 3) 1 else 0), tone);
        c.put(x + wide, kit.ground - @as(f64, if (lain < 3) 1 else 0), tone);
        if (lain < 4) c.put(x, kit.ground, tone);
    }
}

// sawn through: the two halves drop open, the cut edge glows, then they go to pieces
fn apart(c: Canvas, reel: *const HitReel, shown: bite_scene.Shown, age: usize) void {
    const ramp = cutout.ramps[reel.level];
    const down = age - bite_scene.flight;
    const middle = [2]f64{ shown.x, kit.ground - 5 };
    if (kit.since(down, 7)) |gone| {
        const layer = kit.fresh(reel.cast) catch return;
        apart(layer, reel, shown, age - gone - 1);
        cutout.crumble(layer, gone);
        bite_scene.lay_plain(c, layer);
        for ([2]f64{ -5, 5 }, 0..) |side, k| {
            cutout.scatter(c, .{ middle[0] + side, middle[1] }, gone + 1, 17 + k * 9, .{
                .n = 5,
                .aim = if (k == 0) -125 else -55,
                .fan = 40,
                .speed = 1.8,
                .rest = 5,
            });
        }
        return;
    }
    const gap = @min(5, 2 + float(down) * 0.8);
    const wide = shown.layer.w;
    for (shown.layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const x = float(i % wide);
        const y = float(i / wide);
        const cut = shown.x + (y - kit.ground + 8) * 0.4;
        const right = x > cut;
        const edge = @abs(x - cut) < 1.2;
        const to = x + (if (right) gap else -gap);
        if (edge) c.put(to, y, ramp[@min(1, down / 4)]) else c.put_raw(to, y, index);
    }
}
