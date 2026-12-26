//! the wolf form's strip frames

const std = @import("std");
const palette = @import("palette");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const FormStrip = @import("Strip.zig");
const form_fx = @import("fx.zig");
const FormRig = @import("Rig.zig");

pub const width = 80;
pub const height = 56;
pub const frames = 8;

const spec: FormRig.Spec = .{
    .frame_w = 32,
    .center = 16,
    .ground = 47,
    .mark_dx = 16,
    .mark_dy = 8,
};
const ground: f64 = 52;
const body_x: f64 = 24;
const dummy_x: f64 = 41;
const cut: f64 = 16;

const Look = struct {
    lanes: []const palette.Color,
    slash: palette.Color,
    glow: ?palette.Color = null,
    core: ?palette.Color = null,
    wisp: []const palette.Color = &.{},
};

const looks = [3]Look{
    .{ .lanes = &.{ .orange, .snow, .orange }, .slash = .orange },
    .{ .lanes = &.{ .purple, .snow, .rust, .wine }, .slash = .red },
    .{
        .lanes = &.{ .ink, .purple, .snow, .rust, .ink },
        .slash = .red,
        .glow = .red,
        .core = .snow,
        .wisp = &.{ .ink, .wine, .ink },
    },
};

const Beat = struct { claw: bool, frame: usize };
const beats = [frames]Beat{
    .{ .claw = false, .frame = 0 }, .{ .claw = false, .frame = 1 },
    .{ .claw = false, .frame = 0 }, .{ .claw = true, .frame = 0 },
    .{ .claw = true, .frame = 1 },  .{ .claw = true, .frame = 2 },
    .{ .claw = true, .frame = 3 },  .{ .claw = false, .frame = 0 },
};

fn eye_of(rig: FormRig, frame: usize) [2]f64 {
    const m = rig.mark("face", frame, body_x, ground);
    return .{ m.x - cut + 2, m.y - 3 };
}

fn shoulder_of(rig: FormRig, frame: usize) FormRig.Mark {
    var m = rig.mark("shoulder", frame, body_x, ground);
    m.x -= cut;
    return m;
}

pub fn level_frames(env: Env, level: usize) ![]Canvas {
    const look = looks[level - 1];
    const idle = try env.rig(try std.fmt.allocPrint(env.arena, "wolf_{d}_idle", .{level}), spec);
    const claws = try env.rig(try std.fmt.allocPrint(env.arena, "wolf_{d}_claws", .{level}), spec);
    const out = try env.arena.alloc(Canvas, frames);
    for (out, beats, 0..) |*c, beat, i| {
        c.* = try env.canvas(15);
        const hit = beat.claw and beat.frame == 2;
        const stagger: f64 = if (beat.claw and beat.frame == 3) 2 else 0;
        c.shadow(body_x + 2, ground + 1);
        try c.dummy(env.arena, dummy_x + stagger, ground - 11, .{ .flash = hit });
        const rig = if (beat.claw) claws else idle;
        const eye = eye_of(rig, beat.frame);
        const flicker = 0.1 * form_fx.float(i % 3);
        if (look.glow) |glow| c.disc(eye[0] - 1, eye[1], 2.6, glow, 0.25 + flicker);
        if (look.wisp.len > 0) wisps(c.*, shoulder_of(rig, beat.frame), i, look.wisp);
        try rig.put(env.arena, c.*, beat.frame, body_x, ground, .{});
        if (look.core) |core| c.put(eye[0], eye[1], core);
        if (beat.claw and (beat.frame == 1 or beat.frame == 2)) {
            const now = rig.mark("paw", beat.frame, body_x, ground);
            const before = rig.mark("paw", beat.frame - 1, body_x, ground);
            c.line(before.x - cut, before.y, now.x - cut + 3, now.y - 1, look.lanes);
            if (hit) {
                c.spark(dummy_x + 6, ground - 6, 2);
                c.line(dummy_x + 2, ground - 12, dummy_x + 12, ground - 3, &.{look.slash});
            }
        }
    }
    return out;
}

fn wisps(c: Canvas, at: FormRig.Mark, i: usize, colors: []const palette.Color) void {
    for (0..5) |w| {
        const phase = form_fx.float((i + w * 3) % 8) / 8.0;
        const x = at.x + 1 - form_fx.float(w) * 1.4 - phase * 3;
        const y = at.y - 9 - phase * 8 + form_fx.float(w % 2);
        const len: usize = if (phase < 0.6) 3 else 2;
        for (0..len) |j| {
            const color = colors[@min(colors.len - 1, j)];
            const gx = x - form_fx.float(j) * 0.5;
            const gy = y + form_fx.float(j);
            if (Canvas.keep_at(gx, gy, 0.9 - phase * 0.5)) c.put(gx, gy, color);
        }
    }
}

fn strip(comptime level: usize) FormStrip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return level_frames(env, level);
        }
    }.make;
    const name = std.fmt.comptimePrint("wolf_{d}", .{level});
    return .{ .name = name, .frames = frames, .make = make, .w = width, .h = height };
}

pub const strips = [_]FormStrip{ strip(1), strip(2), strip(3) };
