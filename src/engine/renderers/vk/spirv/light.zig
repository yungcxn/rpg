// shading at screen resolution: ambient plus point lights, water shimmer, palette snap
const std = @import("std");
const L = @import("layout.zig");
const pc = @import("push.zig").pc;

const Rgb = @Vector(3, f32);

const lights = @extern(*addrspace(.uniform) L.Lights, .{
    .name = "lights",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_lights } },
});

pub fn unpack(c: u32) Rgb {
    return .{
        @as(f32, @floatFromInt(c >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(c >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(c & 255)) / 255.0,
    };
}

// light reaching a world point, per channel, capped at 1
pub fn at(p: @Vector(2, f32)) Rgb {
    var sum: Rgb = .{ pc.ambient[0], pc.ambient[1], pc.ambient[2] };
    var i: u32 = 0;
    while (i < pc.light_count) : (i += 1) {
        const l = lights.items[i];
        const dx = p[0] - l.x;
        const dy = p[1] - l.y;
        const d2 = (dx * dx + dy * dy) / (l.radius * l.radius);
        if (d2 < 1.0) {
            const k = (1.0 - d2) * (1.0 - d2);
            sum += unpack(l.color) * @as(Rgb, @splat(k));
        }
    }
    return @min(sum, @as(Rgb, @splat(1.0)));
}

// thin moving glints finer than the art pixels, 0..1
pub fn shimmer(p: @Vector(2, f32), seconds: f32) f32 {
    const a = @sin(p[0] * 0.9 + p[1] * 0.35 + seconds * 2.0);
    const b = @sin(p[1] * 1.3 - seconds * 1.5 + @sin(p[0] * 0.21) * 2.0);
    const v = a * b;
    return std.math.clamp((v - 0.9) * 10.0, 0.0, 1.0);
}

// nearest palette color, weighted for perceived brightness; index 0 (clear) is skipped
pub fn snap(c: Rgb) Rgb {
    const weight: Rgb = .{ 0.3, 0.59, 0.11 };
    var best = unpack(pc.palette[1]);
    var best_d: f32 = 1e9;
    var i: u32 = 1;
    while (i < 16) : (i += 1) {
        const p = unpack(pc.palette[i]);
        const d = (p - c) * (p - c) * weight;
        const dist = d[0] + d[1] + d[2];
        if (dist < best_d) {
            best_d = dist;
            best = p;
        }
    }
    return best;
}
