//! the blade level looks (kb/design.txt blade levels): each class's 3 looks, its smears and thrust
// FIXME: 1641 lines of two things: ten weapons' recipes (looks, blade and smear shape fns) and
// the drawing engine (Pose, blade, paint_stroke, smear, thrust, tidy, outline from line ~1264);
// a weapon's parts lie far apart (the sword's look at the top, hook at ~929, smear_hook at
// ~1163): blade_looks/<weapon>.zig with each weapon's look, blades and smears together, the
// engine its own file (tools FIXME.txt blade.zig + blade/)
// FIXME: the source named below (agent/crew/weapon-look-1/mock.zig) no longer exists

// ported from the weapon-look mockups the user picked (agent/crew/weapon-look-1/mock.zig): a
// blade is a shape function in blade space (u along it from the hand, v across, +v the edge
// side), curved blades a stroke of whole px rows; a smear a shaped band along the tip's arc
const std = @import("std");
const palette = @import("palette");
const Grid = @import("Grid.zig");

const Color = palette.Color;
// FIXME: fourteen one and two letter colour aliases (K, w, n, r, u_, y, e, ...) file wide, and
// the code then names its own vars yy and uu to dodge them: write Color's names (.ink, .wine)
const K = Color.ink;
const w = Color.wine;
const n = Color.navy;
const r = Color.red;
const u_ = Color.rust;
const o = Color.orange;
const s = Color.sand;
const b = Color.blue;
const y = Color.sky;
const e = Color.peach;
const W = Color.snow;
const pu = Color.purple;
const gn = Color.green;
const li = Color.lime;
const none = Color.clear;

// FIXME: arcs_of and long are weapon traits as hard coded lists that belong in one weapon
// table (the weapon spread thread)
pub const Weapon = enum {
    hedgecutter,
    bridgebreaker,
    wren,
    moon,
    fallow,
    dreck,
    shears,
    reach,
    boulderhead,
    wellchain,
};

/// the weapon whose arcs (hand marks, lengths, smear radii) a weapon swings: the moon sword the
/// Bridgebreaker's (kb/design.txt moon sword)
pub fn arcs_of(weapon: Weapon) Weapon {
    return if (weapon == .moon) .bridgebreaker else weapon;
}

/// a two handed weapon as long as Bridgebreaker: its spec length and smear radius
pub fn long(weapon: Weapon) bool {
    return switch (arcs_of(weapon)) {
        .bridgebreaker, .fallow, .reach, .boulderhead => true,
        else => false,
    };
}
pub const levels = 3;

// lit: the edge faces the upper left light; tick: the frame (the hum and the blink run on it);
// hone: the recover frame, the hedge blades' edge honed bright
const Shade = struct { lit: bool, tick: u32, hone: bool };
const BladeFn = *const fn (u: f32, v: f32, c: Shade) Color;
// t 0 at the tail, 1 at the head; d the depth inside the tip path (0 at its rim); len the arc
// length back from the head
const SmearFn = *const fn (t: f32, d: f32, len: f32, x: i32, y: i32) Color;

// a curved blade's rows: a rounded centre line from `start` along u, bent by `bend` u squared
// across, each row a copy moved by a whole px, so bands stay clean at every angle
// a row's root: its colour up to `root_upto` of the length (the white hot root of a glow blade)
const Row = struct {
    off: i32,
    color: Color,
    upto: f32 = 1,
    root: ?Color = null,
    root_upto: f32 = 0,
};
const Stroke = struct {
    start: f32,
    len: f32,
    bend: f32,
    rows: []const Row,
    hum: ?Color = null,
    blink: ?Color = null,
    // a 4 point sparkle at the tip on the contact frame, its arms in this colour
    spark: ?Color = null,
    // flame tongues rising off the blade, flickering per frame: body, tip
    tongues: ?[2]Color = null,
};

const Look = struct {
    blade: BladeFn,
    // u where the blade leaves the guard: a shortened spec shortens only past it
    start: f32,
    stroke: ?Stroke = null,
    outline: Color = K,
    // the outline on the side away from the light, one step darker than the lit side's
    rim_shadow: ?Color = null,
    smear: SmearFn,
    facet: f32 = 0,
    // the thrust band: how far it runs past the point, its height
    lead: f32 = 1,
    band: f32 = 5,
    // how deep the stab band may run (a smear with teeth and cinders keeps them to its arcs)
    band_max: f32 = std.math.inf(f32),
    // a stab's flash: two lines closing on the point, their front and tail colours
    cone: ?[2]Color = null,
};

// FIXME: level is u2 while levels = 3 (look(.., 3) indexes past the end), and the same count is
// looks / Look in src/game/art/base/blade_pack.zig: one Level type, one name
pub fn look(weapon: Weapon, level: u2) *const Look {
    return &all[@backingInt(weapon)][level];
}

// FIXME: [10] and the row order must match Weapon by hand: std.enums.EnumArray(Weapon, ...)
const all = [10][levels]Look{
    .{
        .{ .blade = hook, .start = 4, .smear = smear_hook },
        .{ .blade = slasher, .start = 4.5, .smear = smear_slash, .facet = 33 },
        .{ .blade = sawback, .start = 4, .smear = smear_saw },
    },
    .{
        .{ .blade = girder, .start = 5.5, .smear = smear_girder, .facet = 22, .band = 8 },
        .{ .blade = truss, .start = 5.5, .smear = smear_truss, .band = 7 },
        .{ .blade = span, .start = 5.2, .smear = smear_span, .band = 8 },
    },
    .{
        lamp_look(cool_lamp, b),
        lamp_look(warm_lamp, u_),
        .{
            .blade = fire_hilt,
            .start = 4.3,
            .stroke = .{
                .start = 4.3,
                .len = 14.5,
                .bend = -0.022,
                .hum = W,
                .spark = s,
                .tongues = .{ r, w },
                .rows = &.{
                    .{ .off = 1, .color = o, .upto = 0.85, .root = s, .root_upto = 0.6 },
                    .{ .off = 0, .color = s, .root = W, .root_upto = 0.7 },
                    .{ .off = -1, .color = r, .upto = 0.8 },
                },
            },
            .outline = r,
            .rim_shadow = w,
            .smear = smear_fire,
            .lead = 6,
            .band = 3,
            .band_max = 3.6,
        },
    },
    .{ basalt_look(0), basalt_look(1), basalt_look(2) },
    .{ fallow_look(0), fallow_look(1), fallow_look(2) },
    .{ knife_look(0), knife_look(1), knife_look(2) },
    .{ shear_look(0), shear_look(1), shear_look(2) },
    .{ reach_look(0), reach_look(1), reach_look(2) },
    .{ boulderhead_look(0), boulderhead_look(1), boulderhead_look(2) },
    .{ wellchain_look(0), wellchain_look(1), wellchain_look(2) },
};
// Shears (kb/design.txt blade levels, agent/drafts/weapon-look-4): half a sheep shear, the
// spring bow's half curled back behind the hand as its guard. 1 the split half, a flat
// triangle; 2 ground to a needle, red thread on the grip, a fleece tuft in the bow; 3 the needle
// grown long and broad, both edges live, the bow ground into a hooked second edge, a gleam
// running down it
fn shear_look(comptime level: u2) Look {
    return .{
        .blade = switch (level) {
            0 => split_shear,
            1 => needle_shear,
            else => spring_shear,
        },
        .start = 1,
        .smear = switch (level) {
            0 => smear_snip,
            1 => smear_fleece,
            else => smear_jaw,
        },
        .lead = @floatFromInt(level + 1),
        .band = if (level == 2) 4 else 3,
    };
}

// the spring bow's half: a ring arc behind the hand, open toward the blade on the spine side
fn bow(uu: f32, v: f32, radius: f32, sharp: bool) Color {
    const cu: f32 = -2.0;
    const cv: f32 = -radius + 0.6;
    const d = @sqrt(sq(uu - cu) + sq(v - cv));
    if (d < radius - 1.1 or d > radius) return none;
    if (uu > cu + 0.4 and v < cv) return none;
    if (sharp and d > radius - 0.55 and uu < cu) return W;
    return if (uu < cu) b else n;
}

fn grip(uu: f32, v: f32, threaded: bool) Color {
    if (uu <= -2 or uu > 1 or v < -1 or v >= 0.6) return none;
    if (threaded) return if (@mod(fl(uu), 2) == 0) r else w;
    return if (fl(uu) == -1) s else u_;
}

fn fleece(uu: f32, v: f32, at: [2]f32, size: f32, squash: f32, split: f32) Color {
    const fu = uu + at[0];
    const fv = v + at[1];
    if (sq(fu) + sq(fv) * squash >= size) return none;
    return if (fv < split) W else s;
}

// each point is kept a px row wide to its end (the blade is sampled on whole px)
fn split_shear(uu: f32, v: f32, _: Shade) Color {
    if (uu > 1 and uu < 11) {
        const t = (uu - 1) / 10;
        const edge = @max(-0.9 + 2.9 * (1 - t), 0.3);
        if (v > -1.0 and v < edge) {
            if (v > edge - 0.9) return W;
            return if (v < -0.2) b else y;
        }
    }
    const k = bow(uu, v, 2.4, false);
    if (k != none) return k;
    return grip(uu, v, false);
}

fn needle_shear(uu: f32, v: f32, c: Shade) Color {
    if (uu > 1 and uu < 13.5) {
        const t = (uu - 1) / 12.5;
        const edge = @max(-0.8 + 2.2 * (1 - t * t), 0.2);
        if (v > -0.9 and v < edge) {
            if (v > edge - 0.9) return if (c.lit or c.hone) W else y;
            return if (v < -0.1) b else y;
        }
    }
    const tuft = fleece(uu, v, .{ 3.6, 2.4 }, 3.2, 1.4, 0);
    if (tuft != none) return tuft;
    const k = bow(uu, v, 2.6, false);
    if (k != none) return k;
    return grip(uu, v, true);
}

fn spring_shear(uu: f32, v: f32, c: Shade) Color {
    if (uu > 1 and uu < 15) {
        const t = (uu - 1) / 14;
        const edge = @max(-1.3 + 3.4 * (1 - t * t), 0.2);
        if (v > -1.3 and v < edge) {
            const gleam = @as(f32, @floatFromInt(c.tick % 14)) + 1;
            if (@abs(uu - gleam) < 0.6) return W;
            if (v > edge - 0.9 or v < -0.7) return W;
            return y;
        }
    }
    const tuft = fleece(uu, v, .{ 4.2, 2.8 }, 5, 1.3, -0.3);
    if (tuft != none) return tuft;
    const k = bow(uu, v, 3.3, true);
    if (k != none) return k;
    return grip(uu, v, true);
}

// 1: a short steel sliver off the blade's arc
fn smear_snip(t: f32, d: f32, _: f32, _: i32, _: i32) Color {
    const thick = 0.8 + 2.6 * t;
    if (d < -0.3 or d > thick or t < 0.2) return none;
    return if (d < 0.8) W else if (d < 2) y else b;
}

// 2: the sliver, fleece shed off its tail
fn smear_fleece(t: f32, d: f32, _: f32, x: i32, yy: i32) Color {
    if (t < 0.55 and d > -3.5 and d < 1) {
        const h = hash(@divFloor(x, 2), @divFloor(yy, 2));
        if (h % 5 == 0) return if (h % 2 == 0) W else s;
    }
    const thick = 0.6 + 2.0 * t;
    if (d < -0.3 or d > thick or t < 0.3) return none;
    return if (d < 0.8) W else y;
}

// 3: a jaw, a bright crescent closing to a snap at its head, more fleece shed off its tail
fn smear_jaw(t: f32, d: f32, len: f32, x: i32, yy: i32) Color {
    if (t < 0.6 and d > -4 and d < 0.5) {
        const h = hash(@divFloor(x, 2), @divFloor(yy, 2));
        if (h % 4 == 0) return if (h % 2 == 0) W else s;
    }
    var thick = 0.7 + 2.8 * std.math.pow(f32, t, 1.4);
    if (len < 2.5) thick += 2.0;
    if (d < -0.5 or d > thick or t < 0.2) return none;
    if (d < 0.9) return W;
    if (d < 2.0) return y;
    return b;
}

// Shepherd's Reach (kb/design.txt blade levels, agent/drafts/weapon-look-4): a herder's long ash
// staff, u 0 at the fore hand, the haft running back through the rear one; the crook on the
// leading side (+v), so it hangs under a levelled Reach and hits first in a strike. 1 the plain
// crook, its hook ground sharp, a short spike forged on; 2 a bigger crook with a brass herd bell
// in it, a leaf blade, cord where the hands go; 3 a long bright leaf blade forged into the
// crook, the bell kept, the herd's red ribbon streaming back from the collar
fn reach_look(comptime level: u2) Look {
    return .{
        .blade = switch (level) {
            0 => plain_crook,
            1 => bell_crook,
            else => leaf_crook,
        },
        .start = reach_collar,
        .smear = switch (level) {
            0 => smear_wool,
            1 => smear_peal,
            else => smear_ribbon,
        },
        .lead = 2,
        // the flash alone but for the ribbon's whip
        .band = if (level == 2) 6 else 0,
        .cone = switch (level) {
            0 => .{ W, s },
            1 => .{ s, o },
            else => .{ W, y },
        },
    };
}

// u where the iron meets the haft: a shortened spec shortens only past it
const reach_collar = 11;
const reach_butt = -13;

fn staff(uu: f32, v: f32, c: Shade) Color {
    if (uu < reach_butt or uu > reach_collar or v < -1 or v >= 1) return none;
    return if ((v >= 0) == c.lit) s else u_;
}

// the crook's hook: a ring past the haft's end, open back toward the hand
fn crook(uu: f32, v: f32, at: f32, radius: f32) Color {
    const side = radius - 0.3;
    const d = @sqrt(sq(uu - at) + sq(v - side));
    if (d < radius - 1.15 or d > radius) return none;
    if (uu < at - 0.6 and v > side) return none;
    if (d > radius - 0.6 and uu > at - 0.5) return W;
    return if (v > side) b else n;
}

// a brass herd bell, its mouth dark, its short cord up into the hook
fn herd_bell(uu: f32, v: f32, at: [2]f32) Color {
    const bu = uu - at[0];
    const bv = v - at[1];
    if (@abs(bu) < 0.5 and bv < -1.6 and bv > -2.6) return s;
    if (@abs(bu) >= 1.6 or bv <= -1.6 or bv >= 1.6) return none;
    if (bv > 0.8) return if (@abs(bu) < 0.7) w else o;
    return if (bu < 0) s else o;
}

fn plain_crook(uu: f32, v: f32, c: Shade) Color {
    if (uu > 15 and uu < 21.5) {
        const half = 1.1 * (1 - (uu - 15) / 6.5) + 0.2;
        if (@abs(v) < half) return if ((v >= 0) == c.lit) W else y;
    }
    const iron = crook(uu, v, 15.6, 4);
    if (iron != none) return iron;
    if (uu > 13 and uu < 14 and @abs(v) < 1.3) return n;
    if (uu >= 11 and uu <= 13 and v >= -1 and v < 1) return n;
    return staff(uu, v, c);
}

fn bell_crook(uu: f32, v: f32, c: Shade) Color {
    if (uu > 15 and uu < 24) {
        const t = (uu - 15) / 9;
        const half = 1.9 * @sin(std.math.pi * @min(1, t * 1.25)) * (1 - 0.6 * t) + 0.15;
        if (@abs(v) < half) {
            const lv = if (c.lit) v else -v;
            return if (lv > half - 0.9) W else if (lv < -half + 0.8) n else b;
        }
    }
    const bell = herd_bell(uu, v, .{ 11.8, 6.6 });
    if (bell != none) return bell;
    const iron = crook(uu, v, 14.6, 4.6);
    if (iron != none) return iron;
    if (uu >= 11 and uu < 13.2 and @abs(v) < 1.3) return n;
    if (uu > 1 and uu < 4 and fl(uu * 2) != 3 and v >= -1 and v < 1) return w;
    return staff(uu, v, c);
}

fn leaf_crook(uu: f32, v: f32, c: Shade) Color {
    if (uu > 13.5 and uu < 28) {
        const t = (uu - 13.5) / 14.5;
        const belly = @sin(std.math.pi * @min(1, 0.18 + t * 0.9));
        const half = 2.6 * belly * (1 - 0.45 * t) + 0.2;
        if (@abs(v) < half) {
            const lv = if (c.lit) v else -v;
            if (lv > half - 1) return W;
            if (@abs(v) < 0.45 and t < 0.8) return n;
            return if (lv < -half + 0.9) b else y;
        }
    }
    const bell = herd_bell(uu, v, .{ 9.8, 6.4 });
    if (bell != none) return bell;
    const iron = crook(uu, v, 12.6, 4);
    if (iron != none) return iron;
    if (uu > 11 and uu < 13.5 and @abs(v) < 1.4) return if (fl(uu) == 12) s else n;
    if (uu > 2 and uu < 11) {
        const tick: f32 = @floatFromInt(c.tick);
        const wave = -2.6 - 1.4 * (11 - uu) / 9 + 0.9 * @sin(uu * 0.9 + tick * 1.3);
        if (@abs(v - wave) < 0.75) return if (v < wave) r else w;
    }
    if (@abs(uu) < 0.6 and @abs(v) < 1.3) return w;
    return staff(uu, v, c);
}

// 1: a thin wool white line, curling at its head like the crook
fn smear_wool(t: f32, d: f32, len: f32, x: i32, yy: i32) Color {
    var thick = 0.6 + 1.3 * std.math.pow(f32, t, 0.8);
    if (len < 3) thick += 1.4 * (1 - len / 3);
    if (d < -0.4 or d > thick) return none;
    if (t < 0.3) return if (hash(x, yy) % 3 == 0) s else none;
    return if (d < 0.7) W else s;
}

// 2: the same line ringing, the bell's peals as brass ripples along it
fn smear_peal(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
    const thick = 0.7 + 1.6 * t;
    const peal = @mod(len, 6.5);
    if (peal < 1.1 and t > 0.25 and d > -2.2 and d < thick + 1.6) return if (peal < 0.55) s else o;
    if (d < -0.4 or d > thick or t < 0.25) return none;
    return if (d < 0.7) W else s;
}

// 3: a broad steel band, the red ribbon whipping along its rim
fn smear_ribbon(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
    const thick = 0.8 + 3.6 * std.math.pow(f32, t, 1.2);
    const wave = -1.8 + 1.3 * @sin(len * 0.55);
    if (t > 0.15 and @abs(d - wave) < 0.7) return if (d < wave) r else w;
    if (d < -0.4 or d > thick) return none;
    return if (d < 0.7) W else if (d < 2.2) y else b;
}

// Boulderhead (kb/design.txt blade levels, agent/drafts/weapon-look-4): a ship's mast, its butt
// behind the hands, a stone on its top. 1 a field stone strapped on with two ropes, 2 the stone
// squared and bound in two iron hoops, rivets bright, 3 a millstone, its furrows ground in, the
// mast through its eye, an iron rim
fn boulderhead_look(comptime level: u2) Look {
    return .{
        .blade = switch (level) {
            0 => field_stone,
            1 => hooped_stone,
            else => millstone,
        },
        .start = mast_top,
        .smear = switch (level) {
            0 => smear_clods,
            1 => smear_slab,
            else => smear_mill,
        },
        .band = 7 + @as(f32, @floatFromInt(level)),
    };
}

// u where the mast's top meets the stone: a shortened spec shortens only past it
const mast_top = 12;

fn mast(uu: f32, v: f32, c: Shade, to: f32) Color {
    if (uu < -6 or uu > to or v < -1 or v >= 1) return none;
    return if ((v < 0) == c.lit) o else u_;
}

// the stone's light: the lit side toward the upper left, its middle tone, its dark under side
fn stone_shade(du: f32, v: f32, c: Shade, radius: f32) Color {
    const lv = if (c.lit) v else -v;
    const q = (lv - du * 0.5) / radius;
    return if (q > 0.45) y else if (q > -0.35) b else n;
}

fn field_stone(uu: f32, v: f32, c: Shade) Color {
    const du = uu - 18.5;
    const ang = std.math.atan2(v, du);
    const radius = 5.2 + 0.6 * @sin(3 * ang + 0.7) + 0.35 * @cos(5 * ang);
    const d = @sqrt(du * du + v * v);
    if (d < radius) {
        // the two rope straps from the mast
        if (@abs(@abs(v) - 1.8) < 0.55 and du < radius * 0.55) return if (d < radius - 1) s else o;
        if (fl(du) == -2 and fl(v) == (if (c.lit) @as(i32, 2) else -3)) return W;
        return stone_shade(du, v, c, radius);
    }
    // the lashing round the mast
    if (uu > 12 and uu < 14.2 and @abs(v) < 1.5) return s;
    return mast(uu, v, c, 14);
}

fn hooped_stone(uu: f32, v: f32, c: Shade) Color {
    const du = uu - 19.5;
    const q = std.math.pow(f32, @abs(du) / 6.0, 6) + std.math.pow(f32, @abs(v) / 5.4, 6);
    if (q <= 1) {
        if (@abs(@abs(du) - 3.2) < 1.0) {
            return if (@abs(v) < 0.6 or @abs(@abs(v) - 3.4) < 0.5) W else n;
        }
        const lv = if (c.lit) v else -v;
        const light = (lv - du * 0.5) / 5;
        return if (light > 0.3) y else if (light > -0.5) b else n;
    }
    // the mast's iron cap
    if (uu > 12 and uu < 14.2 and @abs(v) < 1.5) return n;
    return mast(uu, v, c, 14.2);
}

fn millstone(uu: f32, v: f32, c: Shade) Color {
    const du = uu - 20.5;
    const d = @sqrt(du * du + v * v);
    const radius: f32 = 7.4;
    if (d >= radius) return mast(uu, v, c, 13.2);
    const ang = std.math.atan2(v, du);
    // the iron rim and its rivets
    if (d > radius - 1) return if (@mod(ang * 8 / std.math.pi, 2) < 0.35) W else n;
    // the eye, the mast's wedge in it
    if (d < 1.4) return K;
    if (d < 2.2) return u_;
    // the furrows
    if (@mod(ang * 6 / (2 * std.math.pi) + d * 0.09, 1) < 0.22 and d > 2.4) return b;
    const lv = if (c.lit) v else -v;
    return if ((lv - du * 0.5) / radius < -0.4) b else y;
}

// 1: a heavy short band shedding clods of earth
fn smear_clods(t: f32, d: f32, _: f32, x: i32, yy: i32) Color {
    const thick = 2 + 6.5 * std.math.pow(f32, t, 1.1);
    if (d < -0.4 or d > thick) return none;
    const h = hash(@divFloor(x, 2), @divFloor(yy, 2));
    if (t < 0.45) return if (h % 3 == 0) clod(h) else none;
    if (d < 0.8) return s;
    if (d < 3.0) return if (h % 5 == 0) w else o;
    if (d < 5.5) return if (h % 4 == 0) w else u_;
    return w;
}

// a clod of earth thrown off a smear's tail, its colour by the hash
fn clod(h: u32) Color {
    return if (h % 2 == 0) u_ else w;
}

// 2: the earth band made iron, a dark slab of weight: its rim struck bright with sparks where
// the hoops grind, rust lines where they ran, its square tail run out into speed lines still
// shedding clods
fn smear_slab(t: f32, d: f32, len: f32, x: i32, yy: i32) Color {
    const thick: f32 = 9;
    if (d < -0.4 or d > thick) return none;
    const h = hash(@divFloor(x, 2), @divFloor(yy, 2));
    if (t < 0.5) {
        if (@mod(d, 2.5) > 1.0) return if (t < 0.35 and h % 5 == 0) clod(h) else none;
        if (t < 0.5 - 0.35 * (1 - d / thick)) return none;
        return if (d < 1) W else if (d < 4) b else n;
    }
    if (d < 0.8) return if (@mod(len, 5) < 1.2) s else W;
    if (@abs(d - 2.8) < 0.6 or @abs(d - 6.4) < 0.6) return u_;
    return if (d < 2.2) y else if (d < 4.6) b else n;
}

// 3: the millstone turning, furrows streaking through a wide band, flour blowing out of its tail
fn smear_mill(t: f32, d: f32, len: f32, x: i32, yy: i32) Color {
    const thick = 2 + 9 * std.math.pow(f32, t, 0.9);
    if (t < 0.4 and d > -2.5 and d < thick + 1) {
        const h = hash(@divFloor(x, 2), @divFloor(yy, 2));
        if (h % 3 != 0) return none;
        return if (h % 2 == 0) W else s;
    }
    if (d < -0.4 or d > thick) return none;
    if (d < 1) return n;
    if (@mod(len + d * 1.6, 4.5) < 1.1) return b;
    return if (d < 4) W else s;
}

// Well Chain (kb/design.txt blade levels, the four; agent/drafts/weapon-look-4): only the head
// at the chain's end is drawn here, `wellchain_len` out from the hand along the frame's angle; the
// links run live from the hand to it (view/fight/wellchain.zig). 1 the well's plain iron J hook,
// 2 the bucket's hoop hammered into a grapnel, rust bright at the barbs, 3 an old world crane
// magnet, a red painted horseshoe whose poles hum bright
const wellchain_len = @import("blade_room").wellchain_len;
// u past the chain's end the longest head reaches: no spec length ever stretches a head
const wellchain_head = 8;

fn wellchain_look(comptime level: u2) Look {
    return .{
        .blade = switch (level) {
            0 => bucket_hook,
            1 => grapnel,
            else => crane_magnet,
        },
        .start = wellchain_len + wellchain_head,
        .smear = switch (level) {
            0 => smear_drops,
            1 => smear_rust,
            else => smear_filings,
        },
        .band = if (level == 2) 4 else 3,
    };
}

fn bucket_hook(uu: f32, v: f32, _: Shade) Color {
    const h = uu - wellchain_len;
    if (h >= -0.5 and h < 3 and @abs(v) < 0.6) return b;
    const d = @sqrt(sq(h - 4) + sq(v - 1.6));
    if (d <= 0.9 or d >= 2.2 or (h <= 4 and v <= 1.6)) return none;
    if (h < 3.4 and v > 2.4) return W;
    return if (v < 1.6) y else b;
}

fn grapnel(uu: f32, v: f32, _: Shade) Color {
    const h = uu - wellchain_len;
    if (h >= -0.5 and h < 7.5 and @abs(v) < 0.6) {
        return if (h > 6.5) W else if (fl(h) == 1) o else u_;
    }
    // the arms bent back from the crown like an anchor's, the barbs bright
    const d = @sqrt(sq(h - 3.2) + sq(v));
    if (d <= 2.8 or d >= 4.0 or h <= 2.9) return none;
    if (h < 4.2 and @abs(v) > 2.6) return W;
    return if (h > 6) o else u_;
}

fn crane_magnet(uu: f32, v: f32, c: Shade) Color {
    const h = uu - wellchain_len;
    if (h >= -0.5 and h < 1.2 and @abs(v) < 0.7) return n;
    const du = h - 4.2;
    const lit_side = (v < 0) == c.lit;
    if (du < 0) {
        const d = @sqrt(du * du + v * v);
        if (d > 1.6 and d < 4.2) return if (lit_side) r else w;
        return none;
    }
    const av = @abs(v);
    if (du >= 4.5 or av <= 1.6 or av >= 4.2) return none;
    if (du > 2.6) return if (c.tick % 4 < 2) W else y;
    return if (lit_side) r else w;
}

fn sq(x: f32) f32 {
    return x * x;
}

// 1: the wet chain flings well water off its arc, the tail breaking into drops
fn smear_drops(t: f32, d: f32, _: f32, x: i32, yy: i32) Color {
    const thick = 0.6 + 2.6 * std.math.pow(f32, t, 1.2);
    if ((d > -4 and d < -0.5 and t > 0.3) or (t < 0.5 and d > -0.5 and d < thick)) {
        if (hash(x, @divFloor(yy, 2)) % 7 == 0) return if (@mod(yy, 2) == 0) W else y;
        return none;
    }
    if (d < -0.5 or d > thick) return none;
    if (d < 0.8) return W;
    if (d < 2) return y;
    return b;
}

// 2: the grapnel cuts a rust crescent at full reach
fn smear_rust(t: f32, d: f32, _: f32, x: i32, yy: i32) Color {
    const thick = 0.8 + 4.2 * std.math.pow(f32, t, 1.2);
    if (d < -0.4 or d > thick) return none;
    if (t < 0.4) return if (hash(@divFloor(x, 2), @divFloor(yy, 2)) % 3 == 0) u_ else none;
    if (d < 0.8) return W;
    if (d < 2.2) return o;
    if (d < 3.6) return u_;
    return w;
}

// 3: the magnet drags iron filings along its arc: a lit rim, a thick band of 2 px clumps that
// thins to loose clumps at the tail, one dashed field line outside the rim
fn smear_filings(t: f32, d: f32, len: f32, x: i32, yy: i32) Color {
    if (t < 0.15) return none;
    if (@abs(d + 2) < 0.55 and t > 0.4 and @mod(len, 6) < 3.5) return y;
    const thick = 1.5 + 4.5 * std.math.pow(f32, t, 1.1);
    if (d < -0.4 or d > thick) return none;
    if (d < 1 and t > 0.35) return W;
    const hs = hash(@divFloor(x, 2), @divFloor(yy, 2));
    if (t < 0.45 and hs % 3 != 0) return none;
    return switch (hs % 4) {
        0 => n,
        1, 2 => b,
        else => y,
    };
}

// Dreck (kb/design.txt Dreck): the never washed knife, short, one hand, a rag round the grip
// and a dark iron bolster; rust to rot by level: 1 steel spotted with rust, 2 rust eaten
// through, two holes and a nicked edge, 3 a rotten broken stub with a serrated edge
const knife_tips = [levels]f32{ 9.5, 9.5, 8 };
const knife_bolster = 3.2;

fn knife_look(comptime level: u2) Look {
    return .{
        .blade = knife(level),
        .start = knife_bolster + 0.8,
        .smear = smear_grime(level),
        .lead = 2,
        .band = 3,
        .band_max = 3,
    };
}

fn knife(comptime level: u2) BladeFn {
    const point = knife_tips[level];
    return struct {
        fn f(uu: f32, v: f32, c: Shade) Color {
            if (uu < -1 or uu > point + 0.5) return none;
            if (uu < 0) return if (@abs(v) <= 0.9) (if (level == 2) gn else w) else none;
            if (uu < knife_bolster) {
                if (@abs(v) > 0.85) return none;
                const band = @mod(uu + @as(f32, level) * 0.3, 1.1) < 0.55;
                return switch (level) {
                    0 => if (band) s else u_,
                    1 => if (band) u_ else w,
                    else => if (band) gn else w,
                };
            }
            if (uu < knife_bolster + 0.8)
                return if (@abs(v) <= 1.4) (if (level == 0) n else if (c.lit) u_ else w) else none;
            const t = uu - knife_bolster - 0.8;
            const len = point - knife_bolster - 0.8;
            const k = t / len;
            // a clipped point: the edge curves up to meet a straight spine
            const half: f32 = 1.4;
            const edge_out = if (k < 0.6) half else half * (1 - (k - 0.6) / 0.4);
            if (v < -0.9 or v > edge_out) return none;
            return switch (level) {
                0 => steel(t, v, edge_out, c),
                1 => eaten(t, v, edge_out, c),
                else => rot(t, v, edge_out, k, c),
            };
        }

        fn steel(t: f32, v: f32, edge_out: f32, c: Shade) Color {
            if (v > edge_out - 0.8) return if (c.lit or c.hone) W else y;
            if (v < -0.4) return b;
            if (hash(fl(t * 1.2), fl(v + 4)) % 5 == 0) return u_;
            return y;
        }

        fn eaten(t: f32, v: f32, edge_out: f32, c: Shade) Color {
            if (v > edge_out - 0.8) {
                if (hash(fl(t * 1.4), 23) % 4 == 0) return none;
                return if (c.lit or c.hone) s else o;
            }
            if (@abs(v) < 0.6 and (fl(t) == 1 or fl(t) == 4)) return K;
            if (v < -0.4) return w;
            return if (hash(fl(t), fl(v + 6)) % 4 == 0) o else u_;
        }

        fn rot(t: f32, v: f32, edge_out: f32, k: f32, c: Shade) Color {
            // the broken end, snapped on a slant
            if (k > 0.75 and v > (1 - k) * 10 - 1.5) return none;
            if (v > edge_out - 0.8) {
                if (@mod(t, 1.2) < 0.55) return none;
                return if (c.lit or c.hone) o else u_;
            }
            if (v < -0.4) return K;
            if (hash(fl(t * 1.3), fl(v + 2)) % 3 == 0) return gn;
            if (hash(fl(t), fl(v + 8)) % 7 == 0) return li;
            return w;
        }
    }.f;
}

// the knife's short smear, grimy: a dull rim, specks of dirty blood shaken off its tail
fn smear_grime(comptime level: u2) SmearFn {
    const rims = [levels][3]Color{ .{ W, y, w }, .{ s, o, w }, .{ o, gn, w } };
    const rim = rims[level];
    return struct {
        fn f(t: f32, d: f32, _: f32, x: i32, yy: i32) Color {
            const thick = 0.5 + 1.8 * std.math.pow(f32, t, 1.4);
            if (t < 0.45 and d > -0.5 and d < 3 and hash(x, yy) % 9 == 0) return r;
            if (d < -0.5 or d > thick) return none;
            if (t < 0.3 and hash(x, yy) % 2 != 0) return none;
            if (d < 0.5 and t > 0.6) return rim[0];
            if (d < 1.3) return rim[1];
            return rim[2];
        }
    }.f;
}

fn basalt_look(comptime level: u2) Look {
    return .{ .blade = basalt(level), .start = 5, .outline = n, .smear = smear_basalt, .band = 7 };
}

// Moon sword, dark basalt (kb/design.txt moon sword, page moon-sword take b): the moon's dark
// maria stone flecked with pale highland, a snow crescent along the edge (the lit limb); 2 px
// broader a level, level 3 a little less (wider, its up facing sweep reaches under the feet)
const basalt_half = [levels]f32{ 2.2, 3.2, 3.9 };
// the guard as level 1 drew it: a guard grown with the blade reached under the feet facing up
const basalt_guard = 2.8;

fn basalt(comptime level: u2) BladeFn {
    const half = basalt_half[level];
    return struct {
        fn f(uu: f32, v: f32, c: Shade) Color {
            if (uu < -1.5 or uu > 25) return none;
            if (uu < -0.3) return if (@abs(v) <= 1.1) W else none;
            if (uu < 4) return if (@abs(v) <= 0.8) (if (@mod(uu, 1.4) < 0.7) s else u_) else none;
            if (uu < 5) return if (@abs(v) <= basalt_guard) (if (v > 0) y else b) else none;
            const t = uu - 5;
            const len: f32 = 17.5;
            if (t > len) return none;
            const k = t / len;
            const width = if (k < 0.55) half else half * (1 - (k - 0.55) / 0.45);
            if (@abs(v) > width + 0.3) return none;
            const limb = 0.8 + 1.6 * @sin(std.math.pi * @min(1, k / 0.9));
            if (v > width + 0.3 - limb) return if (v > width - 0.7 or c.lit) W else y;
            if (v > width + 0.3 - limb - 0.9) return y;
            if (hash(fl(t * 0.7), fl(v + 9)) % 5 == 0) return n;
            if (hash(fl(t), fl(v * 2 + 9)) % 23 == 0) return W;
            return b;
        }
    }.f;
}

// Fallow (kb/design.txt Fallow): the scythe of a field left to rest that never woke up, its
// blade sweating a green sap; a dark snath with a knob, a side grip peg and wraps, a collar, a
// blade hooking out to the edge side. 1 nicked rust iron beaded with sap in twine wraps, 2 sap
// in a vein and on the edge, green cord, a drip off the collar, 3 sap green glass with a thorned
// spine, a vine grown up the snath, the knob a sap bulb. Shorter than the swing's reach would
// draw it (the user 2026-12-08: "a bit too much range"; then the snath only a little shorter)
const Reaper = struct { haft: f32, reach: f32, half: f32 };
const reapers = [levels]Reaper{
    .{ .haft = 15, .reach = 9.5, .half = 1.8 },
    .{ .haft = 15.5, .reach = 10.5, .half = 2.1 },
    .{ .haft = 16, .reach = 11.5, .half = 2.4 },
};
// the side grip (a real snath's nib) a third up the haft, out on the back side
const peg_at = 0.45;

fn fallow_look(comptime level: u2) Look {
    return .{ .blade = scythe(level), .start = 4, .smear = smear_sap(level), .band = 5 };
}

fn scythe(comptime level: u2) BladeFn {
    const r_ = reapers[level];
    return struct {
        fn f(uu: f32, v: f32, c: Shade) Color {
            if (uu < -2 or uu > r_.haft + r_.half + 2) return none;
            if (v > 0.6 and v <= r_.reach) {
                const k = v / r_.reach;
                const curl = 3.5 * k * k * k / v;
                const half = r_.half * std.math.pow(f32, 1 - k, 0.7) + 0.35;
                const off = uu - (r_.haft + 0.5 - curl * v);
                if (@abs(off) <= half) return blade_px(off, half, v, c);
                if (level == 2 and off > half and off < half + 0.9 and @mod(v, 2.6) < 0.7)
                    return n;
            }
            if (uu > r_.haft - 0.8 and uu < r_.haft + 1.2 and @abs(v) <= 1.2) return collar(uu, v);
            if (level == 1 and uu > r_.haft - 3 and uu <= r_.haft - 0.8 and v > 0.7 and v < 1.6)
                return if (uu > r_.haft - 1.6) gn else li;
            const peg = r_.haft * peg_at;
            if (uu > peg - 0.5 and uu < peg + 0.6 and v < -0.7 and v > -2.6)
                return if (v < -2) s else if (c.lit) u_ else w;
            if (uu < 0) return knob(uu, v);
            if (level == 2) if (leaf(uu, v)) |color| return color;
            if (uu > r_.haft - 0.8) return none;
            const wrap = (uu > 0.4 and uu < 2.4) or (uu > peg + 1 and uu < peg + 2.4);
            if (wrap and @abs(v) <= 1.15) return wraps(uu);
            if (@abs(v) > 0.75) return none;
            if (level == 2 and @mod(uu * 0.8 + v * 1.4, 2.4) < 0.75) return if (c.lit) li else gn;
            return if (c.lit and v < 0) u_ else w;
        }

        fn knob(uu: f32, v: f32) Color {
            const radius: f32 = if (level == 2) 1.5 else 1.15;
            if (@abs(v) > radius or uu < -0.3 - radius * 1.4) return none;
            return switch (level) {
                0 => if (v < -0.3 and uu > -1.2) W else n,
                1 => if (v < -0.3 and uu > -1.2) li else gn,
                else => if (v < -0.2 and uu > -1.6) W else li,
            };
        }

        fn collar(uu: f32, v: f32) Color {
            return switch (level) {
                0 => if (@abs(v) < 0.4 and uu > r_.haft) W else n,
                1 => if (@mod(uu, 0.9) < 0.45) s else gn,
                else => if (v < -0.4) li else gn,
            };
        }

        fn wraps(uu: f32) Color {
            return switch (level) {
                0 => if (@mod(uu, 0.8) < 0.4) s else o,
                1 => if (@mod(uu, 0.8) < 0.4) gn else li,
                else => if (@mod(uu, 0.8) < 0.4) s else gn,
            };
        }

        // level 3's vine puts out two leaves along the snath
        fn leaf(uu: f32, v: f32) ?Color {
            const spots = [_][2]f32{ .{ r_.haft * 0.25, 1 }, .{ r_.haft * 0.7, -1 } };
            for (spots) |spot| {
                const along = uu - spot[0];
                const out = v * spot[1];
                if (out > 0.7 and out < 2.3 and along > -0.3 and along < 1.1 - (out - 0.7) * 0.5)
                    return if (out > 1.6) li else gn;
            }
            return null;
        }

        fn blade_px(off: f32, half: f32, v: f32, c: Shade) Color {
            const edge = off < -half + 1;
            const spine = off > half - 0.9;
            const bead = hash(fl(v * 1.3), @as(i32, level) + 7) % 4 == 0;
            switch (level) {
                0 => {
                    if (edge) {
                        if (hash(fl(v * 1.1), 31) % 4 == 0) return u_;
                        return if (c.lit or c.hone) W else s;
                    }
                    if (spine) return w;
                    if (bead and off < 0) return li;
                    return if (hash(fl(v), fl(off + 3)) % 5 == 0) o else u_;
                },
                1 => {
                    if (edge) return if (c.lit or c.hone) li else gn;
                    if (spine) return w;
                    if (@abs(off - 0.2) < 0.45 and v < r_.reach - 1.5) return gn;
                    if (bead and off < 0.3) return li;
                    return if (hash(fl(v), fl(off + 5)) % 6 == 0) o else u_;
                },
                else => {
                    if (edge) return if (c.lit or c.hone) W else li;
                    if (spine) return n;
                    if (@abs(off - 0.3) < 0.4 and v < r_.reach - 1) return li;
                    if (hash(fl(v * 1.5), fl(off + 11)) % 9 == 0) return W;
                    return gn;
                },
            }
        }
    }.f;
}

// the Reaper's thin crescent (Chrono Trigger Macabre & Reaper studied): a pale rim on the
// tip's path thinning to nothing at the tail; the sap shows from level 2, at 3 a green wake
// breaking into drops behind the head
fn smear_sap(comptime level: u2) SmearFn {
    const rims = [levels][3]Color{ .{ W, s, u_ }, .{ W, li, gn }, .{ W, li, gn } };
    const rim = rims[level];
    return struct {
        fn f(t: f32, d: f32, _: f32, x: i32, yy: i32) Color {
            const thick = 0.6 + (2.2 + @as(f32, level) * 0.8) * std.math.pow(f32, t, 1.2);
            if (d < -0.5 or d > thick) return none;
            if (t < 0.25 and hash(x, yy) % 3 != 0) return none;
            if (d < 0.5 and t > 0.55) return rim[0];
            if (d < 1.4) return rim[1];
            if (level == 2 and d > thick - 1 and hash(@divFloor(x, 2), yy) % 3 == 0) return none;
            return rim[2];
        }
    }.f;
}

fn fl(x: f32) i32 {
    return @intFromFloat(@floor(x));
}

// Hedgecutter 1, billhook: twine grip, brass ferrule, rust body, honed edge, hooked tip, two
// notches in the spine
fn hook(uu: f32, v: f32, c: Shade) Color {
    if (uu < -1.2 or uu > 15) return none;
    if (uu < 0) return if (@abs(v) <= 1.0) (if (c.lit) o else u_) else none;
    if (uu < 3) return if (@abs(v) <= 0.7) (if (fl(uu) == 1) s else w) else none;
    if (uu < 4) return if (@abs(v) <= 1.3) (if (v < 0) o else u_) else none;
    const t = uu - 4;
    const curl: f32 = if (t > 6) 0.24 * (t - 6) * (t - 6) else 0;
    const half: f32 = if (t < 7.5) 1.6 else 1.6 - (t - 7.5) * 0.34;
    if (t > 10.6 or half < 0.3) return none;
    const dv = v - curl;
    if (@abs(dv) > half) return none;
    const spine = dv < -half + 1.0;
    if (spine and ((t >= 3 and t < 3.9) or (t >= 6 and t < 6.9))) return none;
    if (dv > half - 1.0) return if (c.lit or c.hone) W else y;
    if (spine) return w;
    if (fl(t) == 2 or fl(t) == 5) return o;
    return u_;
}

// Hedgecutter 2, wire slasher: a post handle, a barbed wire knot for a guard, a broad square
// tipped blade with fence wire coiled round its root
fn slasher(uu: f32, v: f32, c: Shade) Color {
    if (uu < -0.8 or uu > 16) return none;
    if (uu < 3.5) return if (@abs(v) <= 0.8) (if (uu < 0.6 or v < 0) s else u_) else none;
    if (uu < 4.5) return if (@abs(v) <= 2.4) (if (@abs(v) > 1.5) y else n) else none;
    const t = uu - 4.5;
    if (v < -1.6 or v > 1.9) return none;
    if (t > 10.8 - 0.9 * @max(0, -v - 0.2)) return none;
    if (t < 4.2 and @mod(t + v * 0.9, 1.5) < 0.75) return if (c.lit) W else y;
    if (v > 1.0) return if (c.lit or c.hone) W else y;
    if (v < -0.7) return w;
    if (fl(t) == 6 or fl(t) == 9) return o;
    return u_;
}

// Hedgecutter 3, saw back: a leaf shaped chopper, its back worn into teeth by wire and bramble
fn sawback(uu: f32, v: f32, c: Shade) Color {
    if (uu < -1 or uu > 17) return none;
    if (uu < 0) return if (@abs(v) <= 0.9) u_ else none;
    if (uu < 3) return if (@abs(v) <= 0.7) w else none;
    if (uu < 4) return if (@abs(v) <= 2.2) (if (v < 0) o else u_) else none;
    const t = uu - 4;
    if (t > 12) return none;
    var edge: f32 = 1.3 + 0.13 * t;
    if (t > 9) edge = (1.3 + 0.13 * 9) * (1 - ((t - 9) / 3) * ((t - 9) / 3));
    var back: f32 = -1.3;
    if (t > 10) back = -1.3 + (t - 10) * 0.9;
    if (v > edge or v < back - 1.3) return none;
    if (v < back) {
        if (t >= 1 and t < 9.5 and @mod(t, 2.2) < 1.1) return if (c.lit) W else y;
        return none;
    }
    if (v > edge - 1.0) return if (c.lit or c.hone) W else y;
    if (v < back + 0.9) return w;
    if (fl(t) == 3 or fl(t) == 7) return o;
    return u_;
}

// Bridgebreaker 1, girder: a riveted I-beam slab (the mockup's less 1 px each side, the user
// 2026-12-07), a bolted bracket guard, a cable wrapped grip, a wedge tip, rust blooms
fn girder(uu: f32, v: f32, c: Shade) Color {
    if (uu < -1.5 or uu > 26) return none;
    if (uu < 0) return if (@abs(v) <= 1.3) (if (@abs(v) < 0.5 and uu > -1) y else n) else none;
    if (uu < 4) return if (@abs(v) <= 0.9) (if (@mod(uu + v, 1.4) < 0.7) y else n) else none;
    if (uu < 5.5) {
        if (@abs(v) > 2.7) return none;
        if (@abs(@abs(v) - 1.6) < 0.5 and uu > 4.3 and uu < 5.3) return s;
        return if (v < 0) o else u_;
    }
    const t = uu - 5.5;
    if (@abs(v) > 1.9) return none;
    if (t > 17.2 + v * 0.75) return none;
    if (v > 0.95) return if (c.lit) W else y;
    if (v < -0.95) return if (c.lit) n else b;
    if (v > 0 and @mod(t, 3) < 1 and t > 0.8 and t < 15) return y;
    if ((t > 6 and t < 8.5 and v < 0) or (t > 12 and t < 13.2)) return u_;
    return b;
}

// Bridgebreaker 2, truss: a warren truss span (the mockup's less 1 px, the user 2026-12-07),
// two chords and a zigzag of struts over a dark web
fn truss(uu: f32, v: f32, c: Shade) Color {
    if (uu < -1.5 or uu > 26) return none;
    if (uu < 0) return if (@abs(v) <= 1.3) n else none;
    if (uu < 4) return if (@abs(v) <= 0.9) (if (fl(uu) == 1 or fl(uu) == 3) u_ else w) else none;
    if (uu < 5.5) return if (@abs(v) <= 3.1) (if (v < 0) o else u_) else none;
    const t = uu - 5.5;
    if (@abs(v) > 2.6 or t > 18.5) return none;
    if (t > 17.5) return if (c.lit) y else b;
    if (v > 1.5) return if (c.lit) W else y;
    if (v < -1.5) return b;
    const tri = @abs(@mod(t, 6) - 3) / 3;
    const strut = -1.5 + 3.0 * tri;
    if (@abs(v - strut) < 0.75) return if (@mod(t, 6) < 3) y else W;
    if (t < 1.0) return b;
    return n;
}

// Bridgebreaker 3, painted span: a red lead painted slab flaking to rust, a hammered bright
// edge, plate seams
fn span(uu: f32, v: f32, c: Shade) Color {
    if (uu < -1.5 or uu > 26) return none;
    if (uu < 0) return if (@abs(v) <= 1.4) u_ else none;
    if (uu < 4) return if (@abs(v) <= 1.0) (if (@mod(uu - v, 1.4) < 0.7) y else b) else none;
    if (uu < 5.2) return if (@abs(v) <= 3.4) (if (@abs(v) > 2.6) n else w) else none;
    const t = uu - 5.2;
    if (@abs(v) > 2.7) return none;
    if (t > 17.5 - @max(0, -v) * 0.8) return none;
    if (v > 1.7) return if (c.lit) W else y;
    if (v < -1.7) return w;
    if ((t > 4 and t < 5.5 and v > 0) or (t > 10 and t < 11.4 and v < 0.5)) return o;
    if (@abs(v) < 0.5 and @mod(t, 4) < 1) return w;
    return r;
}

// Wren 1 and 2, lamp: a courier Wren with a groove of light down its middle, its guard the
// hooded lamp of the post rider; level 1 in the swift's cool colors, 2 warm as drawn
const LampColors = struct {
    grip: Color,
    wrap: Color,
    hood: [2]Color,
    light: [2]Color,
    edge: Color,
    back: Color,
    rim_shadow: Color,
};
const warm_lamp: LampColors = .{
    .grip = u_,
    .wrap = w,
    .hood = .{ u_, w },
    .light = .{ W, s },
    .edge = s,
    .back = o,
    .rim_shadow = w,
};
const cool_lamp: LampColors = .{
    .grip = n,
    .wrap = n,
    .hood = .{ s, n },
    .light = .{ W, y },
    .edge = y,
    .back = b,
    .rim_shadow = n,
};

fn lamp_look(comptime colors: LampColors, rim: Color) Look {
    const shape = struct {
        fn blade(uu: f32, v: f32, c: Shade) Color {
            if (uu < -1 or uu > 4.6) return none;
            if (uu < 0) return if (@abs(v) <= 0.9) colors.grip else none;
            if (uu < 2.6) return if (@abs(v) <= 0.7) colors.wrap else none;
            const dv = @abs(v);
            if (dv > 2.4 - @abs(uu - 3.6) * 0.5) return none;
            if (dv < 0.9 and uu > 3 and uu < 4.2) return colors.light[@intFromBool(!blink(c.tick))];
            return colors.hood[@intFromBool(v >= 0)];
        }
        fn smear(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
            const thick: f32 = if (t > 0.5) 3.2 else 2.2;
            if (d < -0.5 or d > thick) return none;
            const pat = @mod(len, 12);
            const on = pat < 5 or (pat >= 7 and pat < 9.5) or len < 3;
            if (!on or t < 0.12) return none;
            if (d < 0.6) return W;
            if (d < 1.7) return colors.edge;
            return colors.back;
        }
    };
    return .{
        .blade = shape.blade,
        .start = 4.6,
        .stroke = .{
            .start = 4.6,
            .len = 13.5,
            .bend = -0.014,
            .blink = colors.edge,
            .spark = colors.edge,
            .rows = &.{
                .{ .off = 1, .color = colors.edge, .upto = 0.85 },
                .{ .off = 0, .color = colors.edge, .root = W, .root_upto = 0.6 },
                .{ .off = -1, .color = colors.back, .upto = 0.7 },
            },
        },
        .outline = rim,
        .rim_shadow = colors.rim_shadow,
        .smear = shape.smear,
        .lead = 3,
        .band = 3,
    };
}

// the frame the blade meets its target (bladespec's phases: wind up, contact, follow, ...)
const contact_frame = 1;

// dot dash dot: on 1, off 1, on 3, off 1, on 1, off 3
fn blink(tick: u32) bool {
    const pattern = [_]u1{ 1, 0, 1, 1, 1, 0, 1, 0, 0, 0 };
    return pattern[tick % pattern.len] == 1;
}

// Wren 3, fire swift: the swift's slim curved Wren redrawn in fire, far redder than the lamp
// (the user 2026-12-07); a knuckle bow of hot rust, a wine grip
fn fire_hilt(uu: f32, v: f32, _: Shade) Color {
    if (uu < -1 or uu > 4.3) return none;
    if (uu < 0) return if (@abs(v) <= 0.8) o else none;
    if (uu < 3.5) {
        if (@abs(v) <= 0.6) return w;
        if (v < -1.3 and v > -2.5 and uu > 0.3) return o;
        return none;
    }
    return if (v >= -2.5 and v <= 1.5) u_ else none;
}

// FIXME: another hand rolled hash (engine math/rng.zig FIXME: the one hash)
fn hash(x: i32, yy: i32) u32 {
    var h: u32 = @bitCast(x *% 73856093 ^ yy *% 19349663);
    h ^= h >> 13;
    h *%= 0x5bd1e995;
    h ^= h >> 15;
    return h;
}

// the dark moon passing: a basalt band, the lit limb its rim, the dark side going navy and, near
// the head, a breath of purple (it signals sleep, the user 2026-12-08)
fn smear_basalt(t: f32, d: f32, _: f32, _: i32, _: i32) Color {
    const thick = 1.5 + 6.5 * std.math.pow(f32, t, 0.7);
    if (d < -0.5 or d > thick) return none;
    const limb = 0.8 + 1.8 * t;
    if (d < limb * 0.5) return W;
    if (d < limb) return y;
    if (d > thick - 1.2) return if (t > 0.62) pu else if (t > 0.4) n else b;
    return b;
}

// a warm crescent, the honed edge its bright rim, a hooked beak at the head, the tail breaking
// into rust dust
fn smear_hook(t: f32, d: f32, len: f32, x: i32, yy: i32) Color {
    var thick = 0.8 + 4.6 * std.math.pow(f32, t, 1.3);
    if (len < 4.5) thick += 2.4 * (1 - len / 4.5);
    if (d < -0.5 or d > thick) return none;
    if (t < 0.4) {
        if (hash(@divFloor(x, 2), @divFloor(yy, 2)) % 3 != 0) return none;
        return if (d < 1.5) o else u_;
    }
    if (d < 0.6) return W;
    if (d < 1.7) return s;
    if (d < 3.0) return o;
    return u_;
}

// a bright cut line and the fence wire whipping behind it in loose coils
fn smear_slash(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
    const thick = 1.2 + 4.6 * std.math.pow(f32, t, 0.8);
    const amp = thick / 2 + 0.4;
    const wire = thick / 2 + amp * @sin(len * 0.75);
    const slope = amp * 0.75 * @cos(len * 0.75);
    const on_wire = @abs(d - wire) < 0.65 * @sqrt(1 + slope * slope);
    if (t < 0.3) return if (on_wire and t > 0.06) y else none;
    if (d < -0.5 or d > thick) return none;
    if (on_wire) return b;
    if (d < 0.6) return W;
    return y;
}

// a dark steel band with white saw teeth biting inward, a spark off every tooth
fn smear_saw(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
    const thick = 1.2 + 3.4 * std.math.pow(f32, t, 0.8);
    const phase = @mod(len, 4.0);
    const tooth: f32 = if (t > 0.2) @max(0, 3.2 - phase * 1.6) else 0;
    if (d < -0.5 or d > thick + tooth + 0.6) return none;
    if (d > thick + tooth - 0.4) return if (phase < 0.8 and t > 0.35 and tooth > 2.2) o else W;
    if (d > thick) return W;
    if (d < 0.6) return W;
    if (d < 1.6) return o;
    if (d > thick - 1.0) return w;
    return u_;
}

// a slab, the tip path faceted like girder sections, the tail cut square, a rivet trail
fn smear_girder(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
    if (t < 0.08) return none;
    const thick = 3.5 + 6.5 * std.math.pow(f32, t, 0.6);
    if (d < -0.5 or d > thick) return none;
    if (d < 0.6) return W;
    if (d < 1.7) return y;
    if (@abs(d - 3.8) < 0.6 and @mod(len, 4) < 1.1 and t > 0.2) return W;
    if (d > thick - 1.2) return n;
    return b;
}

// the truss left in the air: two solid chords and a bold zigzag of struts
fn smear_truss(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
    const thick = 2.0 + 5.5 * std.math.pow(f32, t, 0.8);
    if (d < -0.5 or d > thick) return none;
    if (d < 0.6) return W;
    if (d > thick - 1.0) return n;
    const tri = @abs(@mod(len, 6) - 3) / 3;
    const strut = 0.8 + (thick - 1.8) * tri;
    if (@abs(d - strut) < 0.8) return n;
    return if (t > 0.2) y else none;
}

// the slab's red smear and the snapped stay cable whipping a wavy bright line outside it
fn smear_span(t: f32, d: f32, len: f32, _: i32, _: i32) Color {
    const thick = 1.5 + 6.5 * std.math.pow(f32, t, 0.8);
    const cable = -3.6 - 1.4 * @sin(len * 0.32);
    if (@abs(d - cable) < 0.6 and t > 0.08 and t < 0.95) return if (t > 0.6) W else y;
    if (d < -0.5 or d > thick or t < 0.15) return none;
    if (d < 0.6) return W;
    if (d < 1.7) return e;
    if (d > thick - 1.2) return w;
    return r;
}

// the swift's wing in fire: a sickle, long and thin at the tail, broad at the head, its lead
// rim white hot, then sand, orange and red; flame teeth slant back off its trailing edge
// (wine tipped), cinders in pairs fly off the tail half
fn smear_fire(t: f32, d: f32, len: f32, x: i32, yy: i32) Color {
    const thick = 1.0 + 4.2 * std.math.pow(f32, t, 0.7);
    const phase = @mod(len + (d - thick) * 1.1, 3.0);
    const tooth: f32 = if (t > 0.2) @max(0, 2.6 - phase * 1.3) * @min(1, t * 1.5) else 0;
    if (d < -0.5) return none;
    if (d > thick + tooth) {
        const cinder = t < 0.55 and t > 0.1 and d < thick + 4.5 and
            hash(@divFloor(x, 2), yy) % 17 == 0;
        return if (cinder) (if (t > 0.3) o else r) else none;
    }
    if (d > thick) return if (d > thick + tooth - 1.0) w else r;
    if (d < 0.6) return if (t > 0.3) W else s;
    if (d < 1.6) return s;
    if (d < thick * 0.7) return o;
    return r;
}

/// where a blade is, as the spec's frame line gives it: hand and angle in grid px, the spec's
/// length over its weapon's full one (a shortened blade shortens past the guard), which side
/// its edge leads on (+1 the turning way), the frame (the hum and blink run on it), recovering
pub const Pose = struct {
    hand: [2]f64,
    deg: f64,
    scale: f32 = 1,
    edge: f32 = 1,
    frame: u32 = 0,
    hone: bool = false,
    // u the weapon shows from: a haft pointing at the viewer hides behind its hands
    from: f32 = -std.math.inf(f32),
};

/// a hand closed over a long haft: two lit px of fingers between dark creases, their shade under
pub fn fist(grid: Grid, at: [2]i32) void {
    const rows = [_][4]Color{ .{ none, o, o, none }, .{ w, o, o, w }, .{ w, u_, u_, w } };
    for (rows, 0..) |row, dy| for (row, 0..) |color, dx| {
        const px = [2]i32{ at[0] + @as(i32, @intCast(dx)) - 2, at[1] + @as(i32, @intCast(dy)) - 1 };
        if (color != none) set(grid, px, color);
    };
}

const sides = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };

fn axes(deg: f64, edge: f32) [2][2]f32 {
    const a: f32 = @floatCast(deg * std.math.pi / 180);
    const dir = [2]f32{ @cos(a), @sin(a) };
    return .{ dir, .{ -dir[1] * edge, dir[0] * edge } };
}

/// the blade drawn over the grid: shape, stroke, outline
pub fn blade(gpa: std.mem.Allocator, grid: Grid, l: *const Look, pose: Pose) !void {
    var tmp = try layer(gpa, grid);
    const ax = axes(pose.deg, pose.edge);
    const dir = ax[0];
    const side = ax[1];
    const shade: Shade = .{ .lit = side[0] + side[1] < 0, .tick = pose.frame, .hone = pose.hone };
    const hand = [2]f32{ @floatCast(pose.hand[0]), @floatCast(pose.hand[1]) };
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const dx = @as(f32, @floatFromInt(px)) - hand[0];
        const dy = @as(f32, @floatFromInt(py)) - hand[1];
        var uu = dx * dir[0] + dy * dir[1];
        const v = dx * side[0] + dy * side[1];
        if (uu < pose.from) continue;
        if (uu > l.start) uu = l.start + (uu - l.start) / pose.scale;
        if (l.stroke) |stroke| if (uu >= stroke.start) continue;
        const c = l.blade(uu, v, shade);
        if (c != none) tmp.px[py * grid.w + px] = @backingInt(c);
    };
    if (l.stroke) |stroke| paint_stroke(tmp, stroke, hand, ax, pose);
    tidy(tmp);
    const lit_side: f32 = if (shade.lit) 1 else -1;
    try outline(gpa, tmp, .{ .shadow = l.rim_shadow orelse l.outline, .lit = l.outline }, .{
        .hand = hand,
        .side = side,
        .lit_side = lit_side,
    });
    if (l.stroke) |stroke| if (stroke.spark) |arm| if (pose.frame == contact_frame) {
        sparkle(tmp, stroke_tip(stroke, hand, ax, pose.scale), arm);
    };
    over(grid, tmp);
}

fn paint_stroke(tmp: Grid, stroke: Stroke, hand: [2]f32, ax: [2][2]f32, pose: Pose) void {
    const dir = ax[0];
    const side = ax[1];
    const shift: [2]i32 = if (@abs(side[0]) >= @abs(side[1]))
        .{ if (side[0] > 0) 1 else -1, 0 }
    else
        .{ 0, if (side[1] > 0) 1 else -1 };
    const len = stroke.len * pose.scale;
    var along: f32 = 0;
    while (along <= len) : (along += 0.25) {
        const bend = stroke.bend * along * along;
        const u = stroke.start + along;
        const cx: i32 = @intFromFloat(@round(hand[0] + dir[0] * u + side[0] * bend));
        const cy: i32 = @intFromFloat(@round(hand[1] + dir[1] * u + side[1] * bend));
        const share = along / len;
        for (stroke.rows) |row| {
            if (share > row.upto) continue;
            var c = if (row.root != null and share < row.root_upto) row.root.? else row.color;
            const tick: f32 = @floatFromInt(pose.frame % 16);
            if (stroke.hum) |hum| if (row.off >= 0 and @abs(along - tick) < 0.6) {
                c = hum;
            };
            const glint = @abs(along - glint_at(len, pose.frame)) < 0.8;
            if (stroke.spark != null and row.off == 1 and glint) c = W;
            if (stroke.blink) |dim| {
                const step: u32 = @intFromFloat(along / 3);
                if (row.off == 0 and !blink(pose.frame + step)) c = dim;
            }
            set(tmp, .{ cx + shift[0] * row.off, cy + shift[1] * row.off }, c);
        }
        if (stroke.tongues) |tongue| if (along > 1.5 and along < len - 1 and
            tongue_at(along, pose.frame))
        {
            const trail: i32 = if (dir[0] > 0.3) -1 else if (dir[0] < -0.3) 1 else 0;
            const body = [2]i32{ cx, cy - 2 };
            const flick = [2]i32{ cx + trail, cy - 3 };
            if (get(tmp, body) == 0) set(tmp, body, tongue[0]);
            if (get(tmp, flick) == 0 and get(tmp, body) == @backingInt(tongue[0])) {
                set(tmp, flick, tongue[1]);
            }
        };
    }
}

// the light's glint slides down the edge as the blade turns through its frames
fn glint_at(len: f32, frame: u32) f32 {
    return len * (0.25 + 0.15 * @as(f32, @floatFromInt(frame % 5)));
}

// whether a flame tongue rises off the blade at `along`, new on every frame (fire rises: the
// tongues lick up the screen whatever the blade's angle, so none ever hangs under the feet)
fn tongue_at(along: f32, frame: u32) bool {
    const slot: i32 = @intFromFloat(@floor(along / 2.5));
    return hash(slot, @intCast(frame)) % 3 == 0;
}

// a 4 point sparkle at the blade's tip: a snow centre, arms in `arm`
fn sparkle(grid: Grid, at: [2]i32, arm: Color) void {
    set(grid, at, W);
    for (sides) |d| set(grid, .{ at[0] + d[0], at[1] + d[1] }, arm);
}

fn stroke_tip(stroke: Stroke, hand: [2]f32, ax: [2][2]f32, scale: f32) [2]i32 {
    const len = stroke.len * scale;
    const bend = stroke.bend * len * len;
    const u = stroke.start + len + 1;
    return .{
        @intFromFloat(@round(hand[0] + ax[0][0] * u + ax[1][0] * bend)),
        @intFromFloat(@round(hand[1] + ax[0][1] * u + ax[1][1] * bend)),
    };
}

/// the blade's reach from the hand at full length, px
pub fn tip(l: *const Look) f32 {
    var reach: f32 = if (l.stroke) |stroke| stroke.start + stroke.len else 0;
    var uu: f32 = 40;
    const shade: Shade = .{ .lit = true, .tick = 0, .hone = false };
    scan: while (uu > reach) : (uu -= 0.25) {
        var v: f32 = -6;
        while (v < 6) : (v += 0.25) if (l.blade(uu, v, shade) != none) {
            reach = uu;
            break :scan;
        };
    }
    return reach;
}

/// an arc smear over the grid: around `center` from the tail angle to the head, its rim on the
/// tip's path `radius` out; depths scaled by `thick` (1 the look's own)
pub const Arc = struct { center: [2]f32, tail: f32, head: f32, radius: f32, thick: f32 = 1 };

// FIXME: the blades' smear here and draw.zig smear (only px smear calls it) are two smear
// renderers: px previews a smear the bake never draws; arc_share is the third copy of the
// angle wrap (draw.zig smear and rake FIXME); outline below is draw.zig outline again
pub fn smear(gpa: std.mem.Allocator, grid: Grid, l: *const Look, arc: Arc) !void {
    var tmp = try layer(gpa, grid);
    const sweep = arc.head - arc.tail;
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const x: i32 = @intCast(px);
        const yy: i32 = @intCast(py);
        const dx = @as(f32, @floatFromInt(px)) - arc.center[0];
        const dy = @as(f32, @floatFromInt(py)) - arc.center[1];
        const t = arc_share(std.math.atan2(dy, dx) * 180 / std.math.pi, arc.tail, sweep) orelse
            continue;
        var rim = arc.radius;
        if (l.facet > 0) {
            const back = (1 - t) * @abs(sweep);
            const off = @mod(back, l.facet) - l.facet / 2;
            rim = arc.radius * @cos(rad(l.facet / 2)) / @cos(rad(off));
        }
        const d = (rim - @sqrt(dx * dx + dy * dy)) / arc.thick;
        const len = (1 - t) * @abs(sweep) * std.math.pi / 180 * arc.radius;
        const c = l.smear(t, d, len, x, yy);
        if (c != none) tmp.px[py * grid.w + px] = @backingInt(c);
    };
    tidy(tmp);
    over(grid, tmp);
}

fn rad(deg: f32) f32 {
    return deg * std.math.pi / 180;
}

// where an angle lies along a sweep from `tail`: 0 at the tail, 1 at the head, null outside
fn arc_share(deg: f32, tail: f32, sweep: f32) ?f32 {
    var angle = deg;
    var t = (angle - tail) / sweep;
    for (0..3) |_| {
        if (t >= 0 and t <= 1) return t;
        angle += if ((t < 0) == (sweep > 0)) 360 else -360;
        t = (angle - tail) / sweep;
    }
    return if (t >= 0 and t <= 1) t else null;
}

// the stab flash's length back from its point and how fast its lines open
const cone_px = 14;
const cone_spread = 0.42;

/// a stab's band: the look's smear laid straight along the blade from the hand to past the
/// point, its rim along the back; past the point a 1 px lead
pub fn thrust(gpa: std.mem.Allocator, grid: Grid, l: *const Look, pose: Pose) !void {
    var tmp = try layer(gpa, grid);
    const ax = axes(pose.deg, 1);
    const reach = (tip(l) - l.start) * pose.scale + l.start;
    const from: f32 = 3;
    const to = reach + l.lead;
    const half = l.band / 2;
    const hand = [2]f32{ @floatCast(pose.hand[0]), @floatCast(pose.hand[1]) };
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const dx = @as(f32, @floatFromInt(px)) - hand[0];
        const dy = @as(f32, @floatFromInt(py)) - hand[1];
        const uu = dx * ax[0][0] + dy * ax[0][1];
        const v = dx * ax[1][0] + dy * ax[1][1];
        if (uu < from or uu > to) continue;
        if (l.cone) |cone| {
            const back = to - uu;
            if (back < cone_px and @abs(@abs(v) - 0.8 - back * cone_spread) < 0.5) {
                tmp.px[py * grid.w + px] = @backingInt(cone[@intFromBool(back > cone_px / 2)]);
                continue;
            }
        }
        if (l.band == 0) continue;
        if (uu > reach - 1 and @abs(v) > 0.6) continue;
        const t = @min(1, (uu - from) / (to - from) * 1.15);
        if (v + half > l.band_max) continue;
        const c = l.smear(t, v + half, to - uu, @intCast(px), @intCast(py));
        if (c != none) tmp.px[py * grid.w + px] = @backingInt(c);
    };
    tidy(tmp);
    over(grid, tmp);
}

fn layer(gpa: std.mem.Allocator, grid: Grid) !Grid {
    const px = try gpa.alloc(u8, grid.w * grid.h);
    @memset(px, 0);
    return .{ .w = grid.w, .h = grid.h, .px = px };
}

// FIXME: set and get are bounds checked Grid access a fifth time (draw.zig, Grid.zig,
// cards/Canvas.zig): on Grid once
fn set(grid: Grid, at: [2]i32, c: Color) void {
    if (at[0] < 0 or at[1] < 0 or at[0] >= grid.w or at[1] >= grid.h) return;
    grid.px[@as(usize, @intCast(at[1])) * grid.w + @as(usize, @intCast(at[0]))] = @backingInt(c);
}

fn get(grid: Grid, at: [2]i32) u8 {
    if (at[0] < 0 or at[1] < 0 or at[0] >= grid.w or at[1] >= grid.h) return 0;
    return grid.px[@as(usize, @intCast(at[1])) * grid.w + @as(usize, @intCast(at[0]))];
}

fn over(grid: Grid, top: Grid) void {
    for (grid.px, top.px) |*dest, c| if (c != 0) {
        dest.* = c;
    };
}

// a px with no 4 neighbour goes (a speck); a lone dark px inside a shape (a broken groove or
// wire) takes its right neighbour's fill
fn tidy(grid: Grid) void {
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const at = [2]i32{ @intCast(px), @intCast(py) };
        if (get(grid, at) == 0) continue;
        var any = false;
        for (sides) |d| any = any or get(grid, .{ at[0] + d[0], at[1] + d[1] }) != 0;
        if (!any) grid.px[py * grid.w + px] = 0;
    };
    for (1..grid.h -| 1) |py| for (1..grid.w -| 1) |px| {
        const here = grid.px[py * grid.w + px];
        if (!dark(here)) continue;
        var alone = true;
        for ([3]usize{ py - 1, py, py + 1 }) |ny| for ([3]usize{ px - 1, px, px + 1 }) |nx| {
            if (nx == px and ny == py) continue;
            const c = grid.px[ny * grid.w + nx];
            if (c == 0 or dark(c)) alone = false;
        };
        if (alone) grid.px[py * grid.w + px] = grid.px[py * grid.w + px + 1];
    };
}

fn dark(c: u8) bool {
    return c == @backingInt(n) or c == @backingInt(w) or c == @backingInt(K);
}

const Rims = struct { shadow: Color, lit: Color };
// where the light falls: px whose offset from the hand along `side` has the sign of `lit_side`
const Light = struct { hand: [2]f32 = .{ 0, 0 }, side: [2]f32 = .{ 0, 0 }, lit_side: f32 = 0 };

fn outline(gpa: std.mem.Allocator, grid: Grid, rims: Rims, light: Light) !void {
    const before = try gpa.dupe(u8, grid.px);
    defer gpa.free(before);
    const old: Grid = .{ .w = grid.w, .h = grid.h, .px = before };
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const at = [2]i32{ @intCast(px), @intCast(py) };
        if (get(old, at) != 0) continue;
        for (sides) |d| if (get(old, .{ at[0] + d[0], at[1] + d[1] }) != 0) {
            const dx = @as(f32, @floatFromInt(px)) - light.hand[0];
            const dy = @as(f32, @floatFromInt(py)) - light.hand[1];
            const v = (dx * light.side[0] + dy * light.side[1]) * light.lit_side;
            grid.px[py * grid.w + px] = @backingInt(if (v > 1.5) rims.lit else rims.shadow);
            break;
        };
    };
}

test "every look draws a blade with its outline, longer for the great, the stroke curved" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    for (std.enums.values(Weapon)) |weapon| for (0..levels) |level| {
        const l = look(weapon, @intCast(level));
        const grid = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
        try blade(arena, grid, l, .{ .hand = .{ 6, 8 }, .deg = 0 });
        var right: usize = 0;
        var outlined: usize = 0;
        for (0..grid.h) |py| for (0..grid.w) |px| {
            const c = grid.px[py * grid.w + px];
            if (c != 0) right = @max(right, px);
            outlined += @intFromBool(c == @backingInt(l.outline));
        };
        const reach: usize = @intFromFloat(tip(l));
        try std.testing.expect(right >= 6 + reach - 1 and right <= 6 + reach + 2);
        try std.testing.expect(outlined > 10);
        if (weapon == .bridgebreaker) try std.testing.expect(tip(l) > 20);
    };
}

test "a shortened blade ends sooner, its hilt the same" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const l = look(.bridgebreaker, 0);
    const full = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
    const short = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
    try blade(arena, full, l, .{ .hand = .{ 6, 8 }, .deg = 0 });
    try blade(arena, short, l, .{ .hand = .{ 6, 8 }, .deg = 0, .scale = 0.5 });
    for (0..full.h) |py| for (0..10) |px| {
        try std.testing.expectEqual(full.px[py * 48 + px], short.px[py * 48 + px]);
    };
    var ends = [2]usize{ 0, 0 };
    for ([2]Grid{ full, short }, &ends) |g, *end| for (0..g.h) |py| for (0..g.w) |px| {
        if (g.px[py * g.w + px] != 0) end.* = @max(end.*, px);
    };
    try std.testing.expect(ends[1] + 7 < ends[0]);
}

test "a smear fills only its sweep, rim bright, none outside the tip's path" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    for (std.enums.values(Weapon)) |weapon| for (0..levels) |level| {
        const l = look(weapon, @intCast(level));
        const grid = try layer(arena, .{ .w = 64, .h = 64, .px = &.{} });
        try smear(arena, grid, l, .{ .center = .{ 32, 32 }, .tail = -90, .head = 0, .radius = 20 });
        var inked: usize = 0;
        for (0..grid.h) |py| for (0..grid.w) |px| {
            if (grid.px[py * grid.w + px] == 0) continue;
            inked += 1;
            const dx = @as(f32, @floatFromInt(px)) - 32;
            const dy = @as(f32, @floatFromInt(py)) - 32;
            try std.testing.expect(@sqrt(dx * dx + dy * dy) < 20 + 7);
            try std.testing.expect(px >= 31 and py <= 33);
        };
        try std.testing.expect(inked > 20);
    };
}

test "a thrust band lies along the blade and runs past the point" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const l = look(.wren, 2);
    const grid = try layer(arena, .{ .w = 48, .h = 16, .px = &.{} });
    try thrust(arena, grid, l, .{ .hand = .{ 4, 8 }, .deg = 0 });
    var right: usize = 0;
    for (0..grid.h) |py| for (0..grid.w) |px| {
        if (grid.px[py * grid.w + px] == 0) continue;
        right = @max(right, px);
        try std.testing.expect(py >= 5 and py <= 10);
    };
    try std.testing.expect(@as(f32, @floatFromInt(right)) >= 4 + tip(l) + l.lead - 1);
}
