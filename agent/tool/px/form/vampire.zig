//! the vampire form's strip frames: shadow step, latch and heal

const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const FormStrip = @import("Strip.zig");
const form_fx = @import("fx.zig");

const dummy_top = Canvas.ground_y - 11;

fn in_range(value: usize, low: usize, high: usize) bool {
    return value >= low and value <= high;
}

pub fn shadow_step(env: Env) ![]Canvas {
    const right = try env.rig("shadow_r", Env.vampire_spec);
    const left = try env.rig("shadow_l", Env.vampire_spec);
    const out = try env.arena.alloc(Canvas, 8);
    const ax: f64 = 20;
    const bx: f64 = 88;
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(8);
        try c.dummy(env.arena, 58, dummy_top, .{});
        switch (i) {
            0 => {
                c.shadow(ax, Canvas.ground_y + 1);
                try right.put(env.arena, c.*, 0, ax, Canvas.ground_y, .{});
            },
            1 => {
                try right.put(env.arena, c.*, 1, ax, Canvas.ground_y, .{ .keep = 0.55 });
                c.mist(ax, Canvas.ground_y - 4, 8, 4, 0.8, 1);
            },
            2 => c.mist(ax, Canvas.ground_y - 3, 7, 3, 0.55, 2),
            3 => {
                c.mist(bx, Canvas.ground_y - 3, 6, 3, 0.7, 3);
                for (0..7) |k| c.put(ax + 12 + form_fx.float(k) * 6, Canvas.ground_y - 1, .navy);
            },
            4 => {
                try left.put(env.arena, c.*, 4, bx, Canvas.ground_y, .{ .keep = 0.5 });
                c.mist(bx, Canvas.ground_y - 5, 8, 5, 0.7, 4);
            },
            5 => {
                c.shadow(bx, Canvas.ground_y + 1);
                try left.put(env.arena, c.*, 5, bx, Canvas.ground_y, .{ .keep = 0.85 });
                c.mist(bx, Canvas.ground_y - 1, 7, 2, 0.6, 5);
            },
            else => {
                c.shadow(bx, Canvas.ground_y + 1);
                try left.put(env.arena, c.*, i, bx, Canvas.ground_y, .{});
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
        const hand = rig.mark("hand", i, cx, Canvas.ground_y);
        const neck = rig.mark("neck", i, cx, Canvas.ground_y);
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
        c.shadow(cx, Canvas.ground_y + 1);
        try rig.put(env.arena, c.*, i, cx, Canvas.ground_y, .{});
        try c.dummy(env.arena, dx0, dy0, .{ .flash = flash, .pale = pale });
        if (i == 2) c.spark(hand.x + 3, hand.y - 2, 1);
        if (in_range(i, 4, 8)) {
            const from = [2]f64{ dx0 + 5, dy0 + 6 };
            const to = [2]f64{ neck.x + 2, neck.y + 6 };
            for (0..3) |k| {
                const t = @mod(form_fx.float(i - 4) * 0.22 + form_fx.float(k) * 0.33, 1.0) + 0.05;
                c.wisp(from, to, t, .{ .trail = 3, .lift = 9 });
            }
        }
        if (i == 5) {
            c.line(96, dy0 + 5, 112, dy0 + 5, &.{ .orange, .snow, .orange });
            c.line(104, dy0 + 5, 112, dy0 + 5, &.{ .sand, .snow, .sand });
        }
        if (i == 6) {
            c.line(dx0 + 12, dy0 + 5, dx0 + 22, dy0 + 5, &.{ .orange, .snow, .orange });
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
        const neck = rig.mark("neck", i, cx, Canvas.ground_y);
        c.shadow(cx, Canvas.ground_y + 1);
        try rig.put(env.arena, c.*, i, cx, Canvas.ground_y, .{});
        const shifted: f64 = if (i == 3) 1 else 0;
        try c.dummy(env.arena, 50 + shifted, dummy_top, .{ .flash = i == 3 });
        const center = [2]f64{ 56, Canvas.ground_y - 6 };
        const chest = [2]f64{ neck.x + 2, neck.y + 6 };
        if (i == 3) {
            for (0..3) |k| {
                const step = form_fx.float(k) * 3;
                c.line(
                    52 + step,
                    Canvas.ground_y - 13 + form_fx.float(k),
                    59 + step,
                    Canvas.ground_y - 2 + form_fx.float(k),
                    &.{ .red, .red },
                );
            }
            c.spark(52, Canvas.ground_y - 7, 3);
            for (0..6) |k| {
                c.put(
                    48 + form_fx.float(k * 2 % 7),
                    Canvas.ground_y - 15 + form_fx.float(k * 5 % 9),
                    .red,
                );
            }
        }
        if (in_range(i, 4, 6)) {
            const heads = [_]f64{ 0.12, 0.5, 0.92 };
            c.wisp(center, chest, heads[i - 4], .{ .trail = 5, .lift = 14 });
        }
        if (i == 6) {
            c.spark(chest[0], chest[1], 2);
            c.ring(chest[0], chest[1], 6, .pink, 0.7);
        }
        if (i == 7) {
            c.put(chest[0], chest[1], .pink);
            c.put(chest[0] + 3, chest[1] - 4, .snow);
        }
    }
    return out;
}

pub const strips = [_]FormStrip{
    .{ .name = "shadow", .frames = 8, .make = shadow_step },
    .{ .name = "latch", .frames = 10, .make = latch },
    .{ .name = "heal", .frames = 10, .make = heal },
};
