//! the cannon form's strip frames: charge, shot, hit and the open part

const std = @import("std");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const Rig = @import("Rig.zig");
const fx = @import("fx.zig");
const top_shot = @import("cannon/top_shot.zig");
const charge_part = @import("cannon/charge.zig");
const shot = @import("cannon/shot.zig");
const open_part = @import("cannon/open.zig");

pub const charge = charge_part.charge;
pub const pool = charge_part.pool;
pub const flash_of = charge_part.flash_of;

const f = fx.f;
const ground = fx.ground;

pub const frames = 156;
pub const width = 220;
pub const reach = [5]usize{ 0, 14, 34, 60, 92 };
pub const start = 4;
pub const ramps = [5][]const u8{ "useW", "nbyW", "rosW", "pbyW", "priW" };
const swaps = [5][]const u8{ "ys", "", "", "eyib", "yrnwbpeiselp" };
pub const maps = blk: {
    var out: [5][128]u8 = undefined;
    for (&out, swaps) |*m, sw| {
        for (m, 0..) |*g, i| g.* = i;
        var i = 0;
        while (i < sw.len) : (i += 2) m[sw[i]] = sw[i + 1];
    }
    break :blk out;
};
pub fn aura_of(cv: Canvas, rig: Rig, frame: usize, cx: f64, gy: f64, t: usize, stage: usize) void {
    switch (stage) {
        2 => fx.aura(cv, rig, frame, cx, gy, t, "oos", 1, 3, 0.55),
        3 => fx.aura(cv, rig, frame, cx, gy, t, "bpy", 2, 5, 0.8),
        4 => fx.aura(cv, rig, frame, cx, gy, t, if (t % 2 == 0) "rpi" else "prW", 2, 8, 0.95),
        else => {},
    }
}
pub const prism = "yWesyl";

pub const range = [5]f64{ 34, 52, 74, 100, 132 };
const flight = [5]usize{ 5, 8, 11, 15, 20 };
const heavy = [5]f64{ 1.2, 1.6, 1.9, 2.3, 2.7 };
pub const open_len = [5]usize{ 2, 2, 3, 3, 4 };

pub fn release_of(level: usize) usize {
    const hold = [5]usize{ 2, 6, 6, 6, 14 };
    return start + reach[level - 1] + hold[level - 1];
}

pub fn stage_at(c: usize) usize {
    var s: usize = 0;
    for (reach[1..], 1..) |r, i| {
        if (c >= r) s = i;
    }
    return s;
}

pub fn travel(li: usize, j: f64) f64 {
    const t = @min(1.0, j / f(flight[li]));
    return range[li] * (0.08 * t + 0.92 * std.math.pow(f64, t, heavy[li]));
}

pub fn standing(env: Env, lv: usize) ![]Canvas {
    const gun = try env.rig("cannon", Env.cyborg_spec);
    const brace = try env.rig("brace", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, frames);
    const li = lv - 1;
    const rel = release_of(lv);
    const cx: f64 = 22;
    const aim = gun.mark("fist", 2, cx, ground);
    const mx = aim.x + 3;
    const my = aim.y - 0.5;
    const after = [_]usize{ 3, 3, 4, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 7 };
    const ol = open_len[li];
    const fl = flight[li];
    const kick = [5]f64{ 0, 0, 2, 3, 7 };
    for (out, 0..) |*cv, t| {
        cv.* = try env.canvas(7);
        var body_frame: usize = 0;
        var rig = gun;
        var bx = cx;
        var tint: ?fx.Tint = null;
        var cpt: [2]f64 = .{ 0, 0 };
        const charging = t >= start and t < rel;
        const c = if (t >= start) t - start else 0;
        const stage = if (charging) stage_at(c) else 0;
        if (charging) {
            rig = brace;
            body_frame = ((t - start) / 6) % 2;
            const m = brace.mark("fist", body_frame, cx, ground);
            cpt = .{ m.x + 2.5, m.y - 1 };
            tint = flash_of(stage, t, c, cpt[0], cpt[1]);
            pool(cv.*, c, stage, cx);
        } else if (t >= rel) {
            const a = t - rel;
            body_frame = if (a < after.len) after[a] else 0;
            const back = if (a < 3) f(a + 1) / 3 else if (a < 14) 1 else @max(
                0.0,
                1 - f(a - 13) / 8,
            );
            bx = cx - @round(kick[li] * back);
            if (lv >= 4 and a < 2) tint = .{
                .ramp = ramps[li],
                .shift = 1,
                .x = mx,
                .y = my,
                .radius = 6,
            };
            if (kick[li] >= 2 and a >= 1 and a < 6) fx.ragged(
                cv.*,
                bx + 6,
                ground - 1,
                1 + f(a) * 0.4,
                0.6,
                'u',
                a,
                0.8,
            );
        }
        if ((lv == 5 and t >= rel and t < rel + 3) or (lv == 4 and t == rel)) fx.dim(cv.*);
        fx.shade(cv.*, bx, ground + 1, 7);
        const k = if (t >= rel) t - rel else 0;
        const flying = t >= rel and k >= ol and k - ol <= fl;
        const j = if (flying) f(k - ol) else 0;
        const lead = [5]f64{ 2, 5, 6, 8, 15 };
        const sx = mx + lead[li] + travel(li, j);
        const v = if (flying and j > 0) travel(li, j) - travel(li, j - 1) else 0;
        if (flying and lv >= 3) fx.oval(cv.*, sx, ground, 2 + f(lv), 1.2, 'n', 0.55);
        cv.remap = if (charging) &maps[stage] else &maps[li];
        if (charging) aura_of(cv.*, rig, body_frame, bx, ground, t, stage);
        fx.body(cv.*, rig, body_frame, bx, ground, tint);
        if (charging) charge(cv.*, t, c, stage, cpt[0], cpt[1], cx, ground);
        if (t >= rel) {
            if (k < ol) {
                if (lv == 5) top_shot.swell(
                    cv.*,
                    k,
                    mx + lead[li],
                    my,
                ) else open_part.open(cv.*, lv, k, mx, my, t);
            } else if (k - ol < fl) {
                if (lv == 5) top_shot.fly(cv.*, k, sx, my, v) else shot.fly(cv.*, lv, k, sx, my, v);
            } else {
                shot.end(cv.*, lv, k - ol - fl, mx + lead[li] + range[li], my);
            }
        }
        cv.remap = null;
    }
    return out;
}
