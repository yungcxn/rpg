//! Shadow's abyss as drawn: the dive as a dart, the fin, the leaping beast, the hole it leaves

// round 5 to 14 (kb/design/forms.txt): a low arc head first into the ground, a fin a short way
// under the grass, a shadow beast leaping out and diving back in on a set spot, the hole into the
// abyss it came out of; frames of two ticks, px ahead of where he dived from, or of the burst

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("../ink.zig");
const trig = @import("engine:trig.zig");
const art_form_vampire_shadow = @import("../shadow.zig");

const View = art_form_vampire_shadow.View;
const float = vampire_ink.float;
const lerp = vampire_ink.lerp;
const noise = vampire_ink.noise;
const tau = std.math.tau;

/// the vampire folded into his wings for the dive: a sleek dart of night, head first along
/// `angle`, rounded at the head, the two wing tips flared out at the tail
pub const Dart = struct {
    at: [2]f64,
    angle: f64,

    const len: f64 = 22;

    // half the dart's width along it (0 the tail .. 1 the head): sin(pi u^0.7), its power kept in
    // a table (no math call on the frame path)
    const steps = 512;
    const swell = blk: {
        @setEvalBranchQuota(100_000);
        var out: [steps + 1]f64 = undefined;
        for (&out, 0..) |*half, k| {
            const u = float(k) / steps;
            half.* = 5 * @sin(std.math.pi * std.math.pow(f64, u, 0.7));
        }
        break :blk out;
    };

    pub fn in(d: Dart, x: f64, y: f64) bool {
        const c = trig.cos(d.angle);
        const s = trig.sin(d.angle);
        const dx = x - d.at[0];
        const dy = y - d.at[1];
        const u = (dx * c + dy * s + len / 2) / len;
        const off = @abs(-dx * s + dy * c);
        if (u < 0 or u > 1) return false;
        const at_step = u * steps;
        const k: usize = @min(steps - 1, @as(usize, @intFromFloat(at_step)));
        if (off <= lerp(swell[k], swell[k + 1], at_step - float(k))) return true;
        const spike = (0.24 - u) * 28;
        return u < 0.24 and off <= spike and off >= spike - 2;
    }

    fn at_head(d: Dart, back: f64) [2]f64 {
        const r = len / 2 - back;
        return .{ d.at[0] + trig.cos(d.angle) * r, d.at[1] + trig.sin(d.angle) * r };
    }

    /// cut at the `ground` it goes into, his pale hair at the head, an eye on the face side
    pub fn draw(d: Dart, pen: anytype, ground: f64) void {
        var mask: art_form_vampire_shadow.Mask = undefined;
        const from = [2]f64{ d.at[0] - 14, d.at[1] - 14 };
        const to = [2]f64{ d.at[0] + 14, d.at[1] + 14 };
        mask.over(from, to);
        mask.add(from, to, d);
        mask.cut_below(ground + 1);
        mask.draw(pen, 0.1);
        for ([_]f64{ 0, 1, 2 }) |back| {
            const hair = d.at_head(back);
            if (hair[1] <= ground) pen.put(hair[0], hair[1], if (back < 1) .snow else .sky);
        }
        const eye = d.at_head(4);
        const face = [2]f64{ eye[0] - trig.sin(d.angle), eye[1] + trig.cos(d.angle) };
        if (face[1] <= ground) pen.put(face[0], face[1], .red);
    }
};

/// px ahead of his feet the dive leaves them at, its body's height there and how deep it ends
const dive_from: f64 = 6;
const dive_high: f64 = 20;
const dive_deep: f64 = 6;
const dive_arc: f64 = 9;

/// the dive `u` of its way (0..1): sprung off the stroke in a low arc ahead, head first into the
/// ground `entry` px ahead of `feet`
pub fn dive(view: View, feet: [2]f64, entry: f64, u: f64) Dart {
    const ahead = lerp(dive_from, entry, u);
    const up = lerp(dive_high, -dive_deep, u) + dive_arc * 4 * u * (1 - u);
    const falling = dive_high + dive_deep - dive_arc * 4 * (1 - 2 * u);
    const off = art_form_vampire_shadow.turned(view, ahead, 0);
    const way = art_form_vampire_shadow.turned(view, entry - dive_from, 0);
    return .{
        .at = .{ feet[0] + off[0], feet[1] + off[1] - up },
        .angle = trig.atan2(way[1] + falling, way[0]),
    };
}

/// the beast's fin cutting through the ground ahead: a swept fin of night with a purple leading
/// edge, two red eyes under it, a v of torn ground opening behind
pub fn fin(pen: anytype, view: View, at: [2]f64, t: usize) void {
    const x, const ground = at;
    if (view == .side) {
        var y: f64 = 0;
        while (y < 10) : (y += 1) {
            const lean = y * 0.8;
            var dx: f64 = -9 + lean;
            while (dx <= 1 - y * 0.2) : (dx += 1) {
                pen.put(x + dx - lean, ground - y, if (dx > -y * 0.3) .purple else .ink);
            }
        }
        pen.put(x + 1, ground + 1, .red);
        pen.put(x + 3, ground + 1, .red);
    } else narrow_fin(pen, view, at);
    var d: f64 = 3;
    while (d < 26) : (d += 1) {
        if ((@as(usize, @intFromFloat(d)) + t) % 4 == 0) continue;
        const spread = d * 0.16 * (if (view == .side) @as(f64, 1) else 2);
        const color: palette.Color = if (d < 12) .ink else .navy;
        for ([_]f64{ -spread, 1 + spread }) |across| {
            const off = art_form_vampire_shadow.turned(view, -d, across);
            pen.put(x + off[0], ground + 1 + off[1], color);
        }
    }
    if (t % 2 == 0) for (0..3) |k| {
        const off = art_form_vampire_shadow.turned(view, -2 - float(k) * 2, 0);
        const up = 1 + float((t + k) % 3);
        pen.put(x + off[0], ground + off[1] - up, if (k == 1) .lime else .green);
    };
}

// the fin head on or from behind: a blade standing over the grass
fn narrow_fin(pen: anytype, view: View, at: [2]f64) void {
    var y: f64 = 0;
    while (y < 11) : (y += 1) {
        const half = @floor((11 - y) * 0.28);
        var dx = -half;
        while (dx <= half) : (dx += 1) {
            pen.put(at[0] + dx, at[1] - y, if (dx == -half or y > 9) .purple else .ink);
        }
    }
    if (view != .front) return;
    pen.put(at[0] - 2, at[1] + 1, .red);
    pen.put(at[0] + 2, at[1] + 1, .red);
}

/// the beast's leap from the burst to the touch down: a thrown arc over the ground, carried on
/// under it both ways; up and down the screen its height leans it aside, so the arc still shows
pub const Leap = struct {
    view: View,
    burst: [2]f64,
    land: [2]f64,

    const height: f64 = 32;
    const height_steep: f64 = 40;
    const lean: f64 = 0.7;
    /// the snout stands this far over the ground as it breaks out and touches down
    const snout_up: f64 = 2;

    /// px along the ground
    fn length(leap: Leap) f64 {
        return switch (leap.view) {
            .side => leap.land[0] - leap.burst[0],
            .front => leap.land[1] - leap.burst[1],
            .back => leap.burst[1] - leap.land[1],
        };
    }

    /// height over the ground `along` px past the burst
    fn up(leap: Leap, along: f64) f64 {
        const v = along / leap.length();
        const top: f64 = if (leap.view == .side) height else height_steep;
        return snout_up + 4 * top * v * (1 - v);
    }

    /// the point of the path `along` px past the burst
    pub fn at(leap: Leap, along: f64) [2]f64 {
        const over = leap.up(along);
        const off = art_form_vampire_shadow.turned(leap.view, along, 0);
        const aside: f64 = if (leap.view == .side) 0 else over * lean;
        return .{ leap.burst[0] + off[0] + aside, leap.burst[1] + off[1] - over };
    }

    /// px past the burst the head is at, `u` of the way in the air (at an even pace, a thrown
    /// body); past the touch down it dives on faster, in its own element
    pub fn head(leap: Leap, u: f64) f64 {
        const far = leap.length();
        return if (u <= 1) far * u else far + (u - 1) * far * dive_speed_up;
    }

    const dive_speed_up: f64 = 1.4;
};

/// the shadow beast of the abyss (round 6: "it should leap out like a fish clapping once on
/// the ground"): a long sleek body of night round a spine of points from the forked tail fin
/// to the snout, a horned wolfish head with open jaws, spines down the back, forelegs reaching;
/// the spine lies on the beast's own path through the air (round 12: "the jump is still
/// uncanny"), so it turns as it flies and never pivots round a point
pub const Beast = struct {
    // the spine from the tail (0) to the snout (last), screen px; the points out of the ground
    spine: [count][2]f64,
    out: [2]usize = .{ 0, count - 1 },
    jaw: f64 = 1,

    pub const count = 13;
    /// between two spine points: the body is 48 px long
    pub const gap: f64 = 4;
    // round 8: "the fish like beast could be a bit fatter"
    const radii = [count]f64{ 1, 1.9, 3, 4.3, 5.8, 7, 7.8, 7.3, 5.6, 4.5, 5.4, 4.6, 2.8 };
    // how far the spine bends to the path (0 a straight body along its chord, 1 every point on
    // the path): a fish is stiff, it turns along its arc and bends only a little
    const flex: f64 = 0.5;

    // the head and the chest along the spine (-1 the tail .. 1 the snout)
    const head_u: f64 = 0.78;
    const chest_u: f64 = 0.25;

    /// laid back along the leap from the snout `head` px past the burst, a point every gap, then
    /// stiffened toward its chord
    pub fn on(leap: Leap, head: f64) Beast {
        var beast: Beast = .{ .spine = undefined };
        const spine = &beast.spine;
        var along = head;
        var last = leap.at(along);
        spine[count - 1] = last;
        var shown: [2]usize = .{ count - 1, 0 };
        note(&shown, count - 1, leap.up(along));
        var k: usize = count - 1;
        while (k > 0) {
            along -= 0.25;
            const p = leap.at(along);
            if (trig.hypot(p[0] - last[0], p[1] - last[1]) < gap) continue;
            k -= 1;
            spine[k] = p;
            last = p;
            note(&shown, k, leap.up(along));
        }
        if (leap.view != .side) beast.out = shown;
        const mid = spine[count / 2];
        const snout = spine[count - 1];
        const chord = [2]f64{ snout[0] - spine[0][0], snout[1] - spine[0][1] };
        const len = @max(0.001, trig.hypot(chord[0], chord[1]));
        for (spine, 0..) |*p, i| {
            const off = (float(i) - float(count / 2)) * gap / len;
            const straight = [2]f64{ mid[0] + chord[0] * off, mid[1] + chord[1] * off };
            p.* = .{ lerp(straight[0], p[0], flex), lerp(straight[1], p[1], flex) };
        }
        return beast;
    }

    fn note(shown: *[2]usize, k: usize, up: f64) void {
        if (up < 0) return;
        shown.* = .{ @min(shown[0], k), @max(shown[1], k) };
    }

    const Frame = struct { at: [2]f64, along: [2]f64 };

    /// the spine's point and heading at `u` (-1 the tail .. 1 the snout)
    pub fn frame(b: *const Beast, u: f64) Frame {
        const f = std.math.clamp((u + 1) / 2 * (count - 1), 0, count - 1);
        const k: usize = @min(count - 2, @as(usize, @intFromFloat(f)));
        const s = f - float(k);
        const from = b.spine[k];
        const to = b.spine[k + 1];
        const d = [2]f64{ to[0] - from[0], to[1] - from[1] };
        const len = @max(0.001, trig.hypot(d[0], d[1]));
        return .{
            .at = .{ from[0] + d[0] * s, from[1] + d[1] * s },
            .along = .{ d[0] / len, d[1] / len },
        };
    }

    /// a point `dx` ahead along the spine at `u` and `dy` below it
    fn local(b: *const Beast, u: f64, dx: f64, dy: f64) [2]f64 {
        const f = b.frame(u);
        return .{
            f.at[0] + f.along[0] * dx - f.along[1] * dy,
            f.at[1] + f.along[1] * dx + f.along[0] * dy,
        };
    }

    /// whether the spine at `u` is out of the ground
    fn shows(b: *const Beast, u: f64) bool {
        const f = (u + 1) / 2 * (count - 1);
        return f >= float(b.out[0]) and f <= float(b.out[1]) + 1;
    }

    fn cover(b: *const Beast, mask: *art_form_vampire_shadow.Mask) void {
        for (b.out[0]..@max(b.out[0], b.out[1])) |k| {
            mask.add_capsule(b.spine[k], b.spine[k + 1], (radii[k] + radii[k + 1]) / 2);
        }
        if (b.out[0] == 0) {
            const fork = b.local(-1, -3, 0);
            mask.add_triangle(b.spine[0], b.local(-1, -8, -7), fork);
            mask.add_triangle(b.spine[0], b.local(-1, -7, 6), fork);
        }
        for (0..5) |k| {
            const u = -0.45 + float(k) * 0.2;
            if (!b.shows(u)) continue;
            const top = radii[@intFromFloat((u + 1) / 2 * (count - 1))] - 0.5;
            const tall = 3.5 - @abs(u - 0.05) * 2;
            mask.add_triangle(
                b.local(u, -2, -top + 1),
                b.local(u, 1.5, -top + 1),
                b.local(u, -4, -top - tall),
            );
        }
        if (b.shows(head_u)) {
            mask.add_capsule(b.local(head_u, -1, -3), b.local(head_u, -7, -8), 1.1);
            mask.add_capsule(b.local(head_u, 3, 2), b.local(head_u, 9, 2 + b.jaw * 5), 1.4);
        }
        if (b.shows(chest_u)) for (0..2) |k| {
            const reach = float(k) * 3;
            const paw = b.local(chest_u, 7 - reach, 10);
            mask.add_capsule(b.local(chest_u, -reach, 4), paw, 1.4);
        };
    }

    /// with its eyes, fangs, claws and the vampire's eyes faint in its chest, cut at `cut` (the
    /// ground from the side)
    pub fn draw(b: *const Beast, pen: anytype, cut: f64, t: usize) void {
        var from = b.spine[0];
        var to = b.spine[0];
        for (b.spine) |p| {
            from = .{ @min(from[0], p[0]), @min(from[1], p[1]) };
            to = .{ @max(to[0], p[0]), @max(to[1], p[1]) };
        }
        var mask: art_form_vampire_shadow.Mask = undefined;
        mask.over(.{ from[0] - 14, from[1] - 14 }, .{ to[0] + 14, to[1] + 14 });
        b.cover(&mask);
        mask.cut_below(cut);
        mask.draw(pen, 0.12);
        if (b.shows(head_u)) {
            for (0..3) |k| {
                const eye = b.local(head_u, float(k) * 1.6, -1.5 + float(k % 2) * 0.5);
                if (eye[1] <= cut - 1) pen.put(eye[0], eye[1], .red);
            }
            var f: f64 = 3;
            while (f <= 8) : (f += 2) {
                const top = b.local(head_u, f, 2.5);
                const bottom = b.local(head_u, f, 3 + b.jaw * 4);
                if (top[1] <= cut - 1) pen.put(top[0], top[1], .snow);
                if (bottom[1] <= cut - 1) pen.put(bottom[0], bottom[1], .snow);
            }
        }
        if (!b.shows(chest_u)) return;
        for (0..2) |k| {
            const claw = b.local(chest_u, 7 - float(k) * 3, 10.5);
            if (claw[1] <= cut) pen.put(claw[0], claw[1], .snow);
        }
        const heart = b.local(chest_u, 0, 0);
        if (heart[1] <= cut - 1 and (t / 3) % 4 != 0) {
            pen.put(heart[0] - 1, heart[1], .red);
            pen.put(heart[0] + 1, heart[1], .red);
        }
    }
};

/// the clap where the beast goes back in, `radius` its splash area: a flash ring thrown out to the
/// area's edge, cracks, night thrown out both sides
pub fn clap(pen: anytype, x: f64, ground: f64, radius: f64, age: usize) void {
    const a = float(age);
    if (age < 5) {
        const wide = 8 + a * (radius - 8) / 4;
        const color: palette.Color = if (age < 2) .snow else .purple;
        const gaps: usize = if (age < 2) 0 else 2;
        vampire_ink.loop(pen, x, ground + 1, wide, 2 + a * 1.2, color, gaps, 0);
    }
    if (age < 20) for (0..9) |k| {
        const ang = std.math.pi * (float(k) / 8) + (noise(k, 5) - 0.5) * 0.4;
        const len = @min(a * 3, 6 + noise(k, 6) * 8);
        var d: f64 = 6;
        while (d < 6 + len) : (d += 1) {
            pen.put(x + trig.cos(ang) * d * 1.6, ground + 1 + trig.sin(ang) * d * 0.25, .ink);
        }
    };
    art_form_vampire_shadow.splash(pen, x - 10, ground, age, 21, 1);
    art_form_vampire_shadow.splash(pen, x + 10, ground, age, 22, 1);
}

/// the print the clap leaves (round 10 pick): the ground torn open into the abyss the beast came
/// out of: a ragged hole of night with stars twinkling deep in it, its far wall navy under a
/// purple lip, cracks run out through the grass; it heals in from the rim to a smaller scar,
/// `gone` (0..1) closes it
pub fn hole(pen: anytype, x0: f64, ground: f64, age: usize, gone: f64, t: usize) void {
    // the prints lie a bit in front of the ground line, so the feet standing on it hide little
    const y0 = ground + 3;
    const open = @min(1, float(age + 1) / 3) * (1 - gone);
    const heal = std.math.clamp(float(age -| 12) / 30, 0, 0.3);
    const rx = 20 * open * (1 - heal);
    if (rx < 1) return;
    const ry = rx * 0.28;
    for (0..10) |k| {
        const a = tau * (float(k) + noise(k, 61) * 0.6) / 10;
        const len = (6 + noise(k, 62) * 10) * open;
        var d: f64 = 0;
        while (d < len) : (d += 1) {
            const x = x0 + trig.cos(a) * (rx + d);
            const y = y0 + trig.sin(a) * (ry + d * 0.28);
            if (!pen.kept(x, y, 1 - d / len * 0.5)) continue;
            pen.put(x, y, .ink);
            if (d < len * 0.4) pen.put(x, y + 1, .navy);
        }
    }
    var py = @floor(y0 - ry - 2);
    while (py <= y0 + ry + 2) : (py += 1) {
        var px = @floor(x0 - rx - 2);
        while (px <= x0 + rx + 2) : (px += 1) {
            const dx = (px - x0) / @max(rx, 0.1);
            const dy = (py - y0) / @max(ry, 0.1);
            const ragged = 1 + (noise(@intFromFloat(px + 400), 63) - 0.5) * 0.3;
            const d = (dx * dx + dy * dy) / ragged;
            if (d > 1.35) continue;
            if (d > 1) {
                pen.put(px, py, if (dy < 0) .purple else .navy);
                continue;
            }
            // past 0 also at the map's edge; 600 keeps every step below
            const column: usize = @intFromFloat(px + 600);
            const star = noise(column - 100, @intFromFloat(py + 500)) < 0.1;
            const lit = (t / 3 + column) % 5 != 0;
            const twinkle: palette.Color = if ((column + t / 4) % 3 == 0) .sky else .snow;
            const deep: palette.Color = if (star and lit) twinkle else .ink;
            pen.put(px, py, if (dy < -0.45) .navy else deep);
        }
    }
}

/// night running off him as he rises out of the hole, `depth` px still under
pub fn runs_off(pen: anytype, x0: f64, ground: f64, depth: f64, age: usize) void {
    for (0..5) |k| {
        const fall = float((age + k) % 4) * 3;
        const x = x0 - 5 + float(k) * 2.5;
        const y = ground - 14 + depth + noise(k, age) * 8 + fall;
        if (y < ground + 1) pen.put(x, y, if (k % 2 == 0) .ink else .navy);
    }
}

test "the leaping beast turns along its arc, never round a point, and goes in head first" {
    const t = std.testing;
    for ([_]View{ .side, .front, .back }) |view| {
        const land = art_form_vampire_shadow.turned(view, 58, 0);
        const leap: Leap = .{ .view = view, .burst = .{ 500, 500 }, .land = .{
            500 + land[0], 500 + land[1],
        } };
        var last: ?f64 = null;
        for (1..11) |k| {
            const beast: Beast = .on(leap, leap.head(float(k) / 10));
            const head = beast.frame(Beast.head_u).along;
            const angle = trig.atan2(head[1], head[0]);
            if (last) |before| {
                var turn = angle - before;
                if (turn < -std.math.pi) turn += tau;
                if (turn > std.math.pi) turn -= tau;
                // up the screen it leans right and comes back over the left
                if (view == .back) turn = -turn;
                const most: f64 = if (view == .side) 0.4 else 1;
                try t.expect(turn > -0.02 and turn < most);
            }
            last = angle;
            for (beast.spine[1..], beast.spine[0 .. Beast.count - 1]) |p, q| {
                const apart = trig.hypot(p[0] - q[0], p[1] - q[1]);
                // the steep arc turns tighter, the stiffened body closes up a little in it
                const slack: f64 = if (view == .side) 0.6 else 2.6;
                try t.expect(@abs(apart - Beast.gap) < slack);
            }
        }
        // down into the ground at the end
        try t.expect(trig.sin(last.?) > 0.3);
    }
}
