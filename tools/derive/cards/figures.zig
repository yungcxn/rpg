//! small posed figures for the card art

const std = @import("std");
const art = @import("art");
const palette = @import("palette");

pub const V = [2]f32;

pub const Pose = struct {
    head: V,
    shoulder: V,
    hip: V,
    elbow_a: V,
    hand_a: V,
    elbow_b: V,
    hand_b: V,
    knee_a: V,
    foot_a: V,
    knee_b: V,
    foot_b: V,
};

pub const head_r = 2.5;
pub const torso_r = 2.3;
pub const arm_r = 1.35;
pub const leg_r = 1.7;

pub fn stand(cx: f32) Pose {
    return .{
        .head = .{ cx, 5.5 },
        .shoulder = .{ cx, 9 },
        .hip = .{ cx, 15 },
        .elbow_a = .{ cx - 3.5, 11.5 },
        .hand_a = .{ cx - 4, 14.5 },
        .elbow_b = .{ cx + 3.5, 11.5 },
        .hand_b = .{ cx + 4, 14.5 },
        .knee_a = .{ cx - 2, 19 },
        .foot_a = .{ cx - 3, 23 },
        .knee_b = .{ cx + 2, 19 },
        .foot_b = .{ cx + 3, 23 },
    };
}

pub fn run(cx: f32) Pose {
    return .{
        .head = .{ cx + 3, 5.5 },
        .shoulder = .{ cx + 1.5, 9 },
        .hip = .{ cx - 1, 15 },
        .elbow_a = .{ cx + 5, 11.5 },
        .hand_a = .{ cx + 7.5, 9 },
        .elbow_b = .{ cx - 3, 11.5 },
        .hand_b = .{ cx - 6.5, 13 },
        .knee_a = .{ cx + 3.5, 18 },
        .foot_a = .{ cx + 6, 21 },
        .knee_b = .{ cx - 3.5, 19.5 },
        .foot_b = .{ cx - 8, 22.5 },
    };
}

pub fn lunge(cx: f32) Pose {
    return .{
        .head = .{ cx + 3, 6 },
        .shoulder = .{ cx + 1.5, 9.5 },
        .hip = .{ cx - 1, 15.5 },
        .elbow_a = .{ cx + 5, 10.5 },
        .hand_a = .{ cx + 9, 9 },
        .elbow_b = .{ cx - 2.5, 10.5 },
        .hand_b = .{ cx - 5.5, 9.5 },
        .knee_a = .{ cx + 5, 18.5 },
        .foot_a = .{ cx + 6, 23 },
        .knee_b = .{ cx - 4, 19.5 },
        .foot_b = .{ cx - 8.5, 23 },
    };
}

pub fn crouch(cx: f32) Pose {
    return .{
        .head = .{ cx + 1.5, 9.5 },
        .shoulder = .{ cx + 0.5, 12.5 },
        .hip = .{ cx - 2, 17 },
        .elbow_a = .{ cx + 3, 15 },
        .hand_a = .{ cx + 6, 17 },
        .elbow_b = .{ cx - 1, 15.5 },
        .hand_b = .{ cx + 2.5, 19 },
        .knee_a = .{ cx + 2, 19.5 },
        .foot_a = .{ cx + 1, 23 },
        .knee_b = .{ cx - 4.5, 20 },
        .foot_b = .{ cx - 6.5, 23 },
    };
}

pub fn throw(cx: f32) Pose {
    return .{
        .head = .{ cx + 1, 5.5 },
        .shoulder = .{ cx, 9 },
        .hip = .{ cx - 1.5, 15 },
        .elbow_a = .{ cx + 4.5, 7.5 },
        .hand_a = .{ cx + 8.5, 4 },
        .elbow_b = .{ cx - 4, 7 },
        .hand_b = .{ cx - 7.5, 4.5 },
        .knee_a = .{ cx + 3, 18.5 },
        .foot_a = .{ cx + 4.5, 23 },
        .knee_b = .{ cx - 4, 19.5 },
        .foot_b = .{ cx - 7, 23 },
    };
}

pub fn leap(cx: f32) Pose {
    return .{
        .head = .{ cx, 4 },
        .shoulder = .{ cx, 7.5 },
        .hip = .{ cx, 13 },
        .elbow_a = .{ cx - 4.5, 6 },
        .hand_a = .{ cx - 8, 3.5 },
        .elbow_b = .{ cx + 4.5, 6 },
        .hand_b = .{ cx + 8, 3.5 },
        .knee_a = .{ cx - 3, 16.5 },
        .foot_a = .{ cx - 4, 20 },
        .knee_b = .{ cx + 3, 16.5 },
        .foot_b = .{ cx + 4, 20 },
    };
}

pub fn look_back(cx: f32) Pose {
    var p = stand(cx);
    p.head = .{ cx - 1, 5.5 };
    p.shoulder = .{ cx + 0.5, 9 };
    p.elbow_a = .{ cx - 3, 11.5 };
    p.hand_a = .{ cx - 2.5, 14.5 };
    p.knee_a = .{ cx - 2.5, 19 };
    p.foot_a = .{ cx - 5, 23 };
    p.knee_b = .{ cx + 3, 18.5 };
    p.foot_b = .{ cx + 4.5, 23 };
    return p;
}

pub fn kick(cx: f32) Pose {
    return .{
        .head = .{ cx - 2, 5.5 },
        .shoulder = .{ cx - 2.5, 9 },
        .hip = .{ cx - 2, 14.5 },
        .elbow_a = .{ cx - 6, 10 },
        .hand_a = .{ cx - 9, 8 },
        .elbow_b = .{ cx + 1.5, 10 },
        .hand_b = .{ cx + 4, 7.5 },
        .knee_a = .{ cx + 3, 14 },
        .foot_a = .{ cx + 8.5, 13 },
        .knee_b = .{ cx - 3, 19 },
        .foot_b = .{ cx - 3.5, 23 },
    };
}

pub fn parry(cx: f32) Pose {
    return .{
        .head = .{ cx + 1, 6 },
        .shoulder = .{ cx, 9.5 },
        .hip = .{ cx - 1, 15.5 },
        .elbow_a = .{ cx + 4, 8 },
        .hand_a = .{ cx + 6.5, 3.5 },
        .elbow_b = .{ cx - 3, 11 },
        .hand_b = .{ cx - 1.5, 7 },
        .knee_a = .{ cx + 3, 19 },
        .foot_a = .{ cx + 4.5, 23 },
        .knee_b = .{ cx - 3.5, 19.5 },
        .foot_b = .{ cx - 6.5, 23 },
    };
}

pub fn draw(c: art.Grid, p: Pose, color: palette.Color) void {
    c.capsule(p.shoulder, p.hip, torso_r, color);
    c.disc(p.head[0], p.head[1], head_r, color);
    c.capsule(p.hip, p.knee_a, leg_r, color);
    c.capsule(p.knee_a, p.foot_a, leg_r - 0.2, color);
    c.capsule(p.hip, p.knee_b, leg_r, color);
    c.capsule(p.knee_b, p.foot_b, leg_r - 0.2, color);
    c.capsule(p.shoulder, p.elbow_a, arm_r, color);
    c.capsule(p.elbow_a, p.hand_a, arm_r, color);
    c.capsule(p.shoulder, p.elbow_b, arm_r, color);
    c.capsule(p.elbow_b, p.hand_b, arm_r, color);
    c.rect(@intFromFloat(p.foot_a[0] - 1), @intFromFloat(p.foot_a[1] - 0.5), 3, 1, color);
    c.rect(@intFromFloat(p.foot_b[0] - 1), @intFromFloat(p.foot_b[1] - 0.5), 3, 1, color);
}

pub fn hollow(arena: std.mem.Allocator, c: art.Grid, p: Pose, color: palette.Color) !void {
    const mask = try art.Grid.init(arena, c.w, c.h);
    draw(mask, p, .ink);
    for (0..c.h) |j| for (0..c.w) |i| {
        const x: i32 = @intCast(i);
        const y: i32 = @intCast(j);
        if (mask.get(x, y) == 0) continue;
        const inside = mask.get(x - 1, y) != 0 and mask.get(x + 1, y) != 0 and
            mask.get(x, y - 1) != 0 and mask.get(x, y + 1) != 0;
        if (!inside) c.put(x, y, color);
    };
}

pub fn wolf(c: art.Grid, cx: f32, color: palette.Color) void {
    c.capsule(.{ cx - 7, 14.5 }, .{ cx + 2, 14 }, 3.1, color);
    c.disc(cx + 3, 13.5, 3.4, color);
    c.capsule(.{ cx + 5, 10.5 }, .{ cx + 9.5, 12.5 }, 2.1, color);
    c.rect(@intFromFloat(cx + 3), 6, 2, 3, color);
    c.rect(@intFromFloat(cx + 6), 7, 2, 3, color);
    c.capsule(.{ cx - 8, 13 }, .{ cx - 13, 9 }, 1.2, color);
    c.capsule(.{ cx - 6, 16 }, .{ cx - 7, 22.5 }, 1.2, color);
    c.capsule(.{ cx - 3, 16.5 }, .{ cx - 3.5, 22.5 }, 1.2, color);
    c.capsule(.{ cx + 2, 16.5 }, .{ cx + 3.5, 22.5 }, 1.3, color);
    c.capsule(.{ cx + 4, 16 }, .{ cx + 7, 21.5 }, 1.3, color);
}

pub fn cape(c: art.Grid, p: Pose, color: palette.Color) void {
    const s = p.shoulder;
    c.capsule(.{ s[0] - 1, s[1] }, .{ s[0] - 7, p.foot_b[1] - 1 }, 2.4, color);
    c.capsule(.{ s[0] - 3, p.hip[1] }, .{ s[0] - 9, p.foot_b[1] - 1 }, 1.6, color);
}
