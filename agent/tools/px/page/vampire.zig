const std = @import("std");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");

const ground = Canvas.ground_y;
const dummy_top = ground - 11;

fn f(value: anytype) f64 {
    return @floatFromInt(value);
}

fn in_range(value: usize, low: usize, high: usize) bool {
    return value >= low and value <= high;
}

const Cloud = struct { x: f64, w: f64, h: f64, keep: f64 };
const Step = struct { body_x: ?f64, keep: f64, cloud: ?Cloud };

pub fn mist_step(env: Env) ![]Canvas {
    const rig = try env.rig("mist", Env.vampire_spec);
    const plan = [_]Step{
        .{ .body_x = 20, .keep = 1.0, .cloud = null },
        .{ .body_x = 20, .keep = 0.65, .cloud = .{ .x = 20, .w = 7, .h = 3, .keep = 0.7 } },
        .{ .body_x = 21, .keep = 0.25, .cloud = .{ .x = 22, .w = 10, .h = 6, .keep = 0.9 } },
        .{ .body_x = null, .keep = 0, .cloud = .{ .x = 38, .w = 13, .h = 8, .keep = 1.0 } },
        .{ .body_x = null, .keep = 0, .cloud = .{ .x = 58, .w = 13, .h = 8, .keep = 1.0 } },
        .{ .body_x = 80, .keep = 0.35, .cloud = .{ .x = 78, .w = 11, .h = 7, .keep = 0.9 } },
        .{ .body_x = 82, .keep = 0.8, .cloud = .{ .x = 82, .w = 8, .h = 3, .keep = 0.7 } },
        .{ .body_x = 82, .keep = 1.0, .cloud = null },
    };
    const out = try env.arena.alloc(Canvas, plan.len);
    for (out, plan, 0..) |*c, step, i| {
        c.* = try env.canvas(7);
        try env.dummy(c.*, 50, dummy_top, .{});
        if (step.body_x) |bx| {
            if (step.keep > 0.7) c.shadow(bx, ground + 1);
            try env.put(rig, c.*, i, bx, ground, .{ .keep = step.keep });
        }
        if (step.cloud) |cloud| {
            const lift: f64 = if (cloud.w > 9) ground - 8 else ground - 3;
            c.mist(cloud.x, lift, cloud.w, cloud.h, cloud.keep, f(i));
            if (in_range(i, 3, 5)) {
                try env.dummy(c.*, 50, dummy_top, .{});
                c.mist(cloud.x, ground - 8, cloud.w, cloud.h, 0.5, f(i + 3));
            }
            if (i == 3 or i == 4) {
                for (0..5) |k| c.mist(cloud.x - 8 + f(k) * 4, ground - 1, 3, 1.6, 0.9, f(i + k));
            }
        }
    }
    return out;
}

pub fn shadow_step(env: Env) ![]Canvas {
    const right = try env.rig("shadow_r", Env.vampire_spec);
    const left = try env.rig("shadow_l", Env.vampire_spec);
    const out = try env.arena.alloc(Canvas, 8);
    const ax: f64 = 20;
    const bx: f64 = 88;
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(8);
        try env.dummy(c.*, 58, dummy_top, .{});
        switch (i) {
            0 => {
                c.shadow(ax, ground + 1);
                try env.put(right, c.*, 0, ax, ground, .{});
            },
            1 => {
                try env.put(right, c.*, 1, ax, ground, .{ .keep = 0.55 });
                c.mist(ax, ground - 4, 8, 4, 0.8, 1);
            },
            2 => c.mist(ax, ground - 3, 7, 3, 0.55, 2),
            3 => {
                c.mist(bx, ground - 3, 6, 3, 0.7, 3);
                for (0..7) |k| c.put(ax + 12 + f(k) * 6, ground - 1, 'n');
            },
            4 => {
                try env.put(left, c.*, 4, bx, ground, .{ .keep = 0.5 });
                c.mist(bx, ground - 5, 8, 5, 0.7, 4);
            },
            5 => {
                c.shadow(bx, ground + 1);
                try env.put(left, c.*, 5, bx, ground, .{ .keep = 0.85 });
                c.mist(bx, ground - 1, 7, 2, 0.6, 5);
            },
            else => {
                c.shadow(bx, ground + 1);
                try env.put(left, c.*, i, bx, ground, .{});
            },
        }
    }
    return out;
}

pub fn latch(env: Env) ![]Canvas {
    const rig = try env.rig("latch", Env.vampire_spec);
    const cxs = [_]f64{ 22, 22, 32, 32, 32, 32, 32, 32, 32, 30 };
    const pales = [_]f64{ 0, 0, 0, 0.1, 0.3, 0.5, 0.65, 0.8, 0.9 };
    const out = try env.arena.alloc(Canvas, 10);
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(9);
        const cx = cxs[i];
        const hand = rig.mark("hand", i, cx, ground);
        const neck = rig.mark("neck", i, cx, ground);
        const held = in_range(i, 3, 8);
        var dx0: f64 = undefined;
        var dy0: f64 = undefined;
        var pale: f64 = 0;
        var flash = false;
        if (held) {
            dx0 = hand.x - 1;
            dy0 = hand.y - 9;
            pale = pales[i];
            flash = i == 6;
        } else {
            dx0 = if (i < 3) 56 else 62;
            dy0 = dummy_top;
            pale = if (i == 9) 0.9 else 0;
        }
        c.shadow(cx, ground + 1);
        try env.put(rig, c.*, i, cx, ground, .{});
        try env.dummy(c.*, dx0, dy0, .{ .flash = flash, .pale = pale });
        if (i == 2) c.spark(hand.x + 3, hand.y - 2, 1);
        if (in_range(i, 4, 8)) {
            const from = [2]f64{ dx0 + 5, dy0 + 6 };
            const to = [2]f64{ neck.x + 2, neck.y + 6 };
            for (0..3) |k| {
                const t = @mod(f(i - 4) * 0.22 + f(k) * 0.33, 1.0) + 0.05;
                c.wisp(from, to, t, .{ .trail = 3, .lift = 9 });
            }
        }
        if (i == 5) {
            c.line(96, dy0 + 5, 112, dy0 + 5, "oWo");
            c.line(104, dy0 + 5, 112, dy0 + 5, "sWs");
        }
        if (i == 6) {
            c.line(dx0 + 12, dy0 + 5, dx0 + 22, dy0 + 5, "oWo");
            c.spark(dx0 + 13, dy0 + 5, 3);
        }
        if (i == 7 or i == 8) c.spark(neck.x + 2, neck.y + 4, if (i == 8) 2 else 1);
    }
    return out;
}

pub fn heal(env: Env) ![]Canvas {
    const rig = try env.rig("heal", Env.vampire_spec);
    const cxs = [_]f64{ 22, 22, 32, 35, 33, 30, 28, 28 };
    const out = try env.arena.alloc(Canvas, 8);
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(10);
        const cx = cxs[i];
        const neck = rig.mark("neck", i, cx, ground);
        c.shadow(cx, ground + 1);
        try env.put(rig, c.*, i, cx, ground, .{});
        const shifted: f64 = if (i == 3) 1 else 0;
        try env.dummy(c.*, 50 + shifted, dummy_top, .{ .flash = i == 3 });
        const center = [2]f64{ 56, ground - 6 };
        const chest = [2]f64{ neck.x + 2, neck.y + 6 };
        if (i == 3) {
            for (0..3) |k| {
                const step = f(k) * 3;
                c.line(52 + step, ground - 13 + f(k), 59 + step, ground - 2 + f(k), "rr");
            }
            c.spark(52, ground - 7, 3);
            for (0..6) |k| c.put(48 + f(k * 2 % 7), ground - 15 + f(k * 5 % 9), 'r');
        }
        if (in_range(i, 4, 6)) {
            const heads = [_]f64{ 0.12, 0.5, 0.92 };
            c.wisp(center, chest, heads[i - 4], .{ .trail = 5, .lift = 14 });
        }
        if (i == 6) {
            c.spark(chest[0], chest[1], 2);
            c.ring(chest[0], chest[1], 6, 'i', 0.7);
        }
        if (i == 7) {
            c.put(chest[0], chest[1], 'i');
            c.put(chest[0] + 3, chest[1] - 4, 'W');
        }
    }
    return out;
}
