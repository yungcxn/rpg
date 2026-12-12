//! the werewolf form's strip frames

const std = @import("std");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const fx = @import("fx.zig");
const Rig = @import("Rig.zig");

pub const width = 80;
pub const height = 56;
pub const frames = 8;

const spec: Rig.Spec = .{ .frame_w = 32, .center = 16, .ground = 47, .mark_dx = 16, .mark_dy = 8 };
const ground: f64 = 52;
const body_x: f64 = 24;
const dummy_x: f64 = 41;
const cut: f64 = 16;

const Look = struct {
    lanes: []const u8,
    slash: u8,
    glow: u8 = '.',
    core: u8 = '.',
    wisp: []const u8 = "",
};

const looks = [3]Look{
    .{ .lanes = "oWo", .slash = 'o' },
    .{ .lanes = "pWuw", .slash = 'r' },
    .{ .lanes = "kpWuk", .slash = 'r', .glow = 'r', .core = 'W', .wisp = "kwk" },
};

const Beat = struct { claw: bool, frame: usize };
const beats = [frames]Beat{
    .{ .claw = false, .frame = 0 }, .{ .claw = false, .frame = 1 },
    .{ .claw = false, .frame = 0 }, .{ .claw = true, .frame = 0 },
    .{ .claw = true, .frame = 1 },  .{ .claw = true, .frame = 2 },
    .{ .claw = true, .frame = 3 },  .{ .claw = false, .frame = 0 },
};

fn eye_of(rig: Rig, frame: usize) [2]f64 {
    const m = rig.mark("face", frame, body_x, ground);
    return .{ m.x - cut + 2, m.y - 3 };
}

fn shoulder_of(rig: Rig, frame: usize) Rig.Mark {
    var m = rig.mark("shoulder", frame, body_x, ground);
    m.x -= cut;
    return m;
}

pub fn level(env: Env, lv: usize) ![]Canvas {
    const look = looks[lv - 1];
    const idle = try env.rig(try std.fmt.allocPrint(env.arena, "werewolf_{d}_idle", .{lv}), spec);
    const claws = try env.rig(try std.fmt.allocPrint(env.arena, "werewolf_{d}_claws", .{lv}), spec);
    const out = try env.arena.alloc(Canvas, frames);
    for (out, beats, 0..) |*c, beat, i| {
        c.* = try env.canvas(15);
        const hit = beat.claw and beat.frame == 2;
        const stagger: f64 = if (beat.claw and beat.frame == 3) 2 else 0;
        c.shadow(body_x + 2, ground + 1);
        try c.dummy(env.arena, dummy_x + stagger, ground - 11, .{ .flash = hit });
        const rig = if (beat.claw) claws else idle;
        const eye = eye_of(rig, beat.frame);
        const flicker = 0.1 * fx.float(i % 3);
        if (look.glow != '.') c.disc(eye[0] - 1, eye[1], 2.6, look.glow, 0.25 + flicker);
        if (look.wisp.len > 0) wisps(c.*, shoulder_of(rig, beat.frame), i, look.wisp);
        try rig.put(env.arena, c.*, beat.frame, body_x, ground, .{});
        if (look.core != '.') c.put(eye[0], eye[1], look.core);
        if (beat.claw and (beat.frame == 1 or beat.frame == 2)) {
            const now = rig.mark("paw", beat.frame, body_x, ground);
            const before = rig.mark("paw", beat.frame - 1, body_x, ground);
            c.line(before.x - cut, before.y, now.x - cut + 3, now.y - 1, look.lanes);
            if (hit) {
                c.spark(dummy_x + 6, ground - 6, 2);
                c.line(dummy_x + 2, ground - 12, dummy_x + 12, ground - 3, &[_]u8{look.slash});
            }
        }
    }
    return out;
}

fn wisps(c: Canvas, at: Rig.Mark, i: usize, glyphs: []const u8) void {
    for (0..5) |w| {
        const phase = fx.float((i + w * 3) % 8) / 8.0;
        const x = at.x + 1 - fx.float(w) * 1.4 - phase * 3;
        const y = at.y - 9 - phase * 8 + fx.float(w % 2);
        const len: usize = if (phase < 0.6) 3 else 2;
        for (0..len) |j| {
            const glyph = glyphs[@min(glyphs.len - 1, j)];
            const gx = x - fx.float(j) * 0.5;
            const gy = y + fx.float(j);
            if (Canvas.keep_at(gx, gy, 0.9 - phase * 0.5)) c.put(gx, gy, glyph);
        }
    }
}
