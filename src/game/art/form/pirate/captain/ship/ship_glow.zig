//! what a shot of hers lights for a few frames: cloud and hull round the port, the cloth over it

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../../base/number.zig");
const soft = @import("../../gun/piece/soft.zig");
const Color = palette.Color;

// over it, on her masts, it is her cloth that shines
const rail = -19;
// a row of a light's px, its middle at `half`: two of the biggest reach no farther
const half = 32;

const Light = struct {
    at: [2]f64,
    radius: f64,
    age: u32 = 0,

    // by its age, from 1 on: a shot is a step old as it is first seen
    const grows = [6]f64{ 1, 1.15, 1, 0.8, 0.6, 0.4 };

    fn shine(light: *const Light, canvas: anytype, low: Lit, high: Lit) void {
        const radius = light.radius * grows[light.age];
        const inside = 0.75 * 0.75 * radius * radius;
        const outside = 1.25 * 1.25 * radius * radius;
        const x0: i32 = @intFromFloat(number.half_even(light.at[0]));
        const y0: i32 = @intFromFloat(number.half_even(light.at[1]));
        const wide: i32 = @intFromFloat(number.half_even(radius));
        std.debug.assert(wide < half);
        const tall: i32 = @intFromFloat(number.half_even(radius * 2.2));
        var b = -tall;
        while (b <= wide) : (b += 1) {
            const y = y0 + b;
            const pairs = if (y > rail) low else high;
            if (pairs.len == 0) continue;
            const down = @as(f64, @floatFromInt(b)) * @as(f64, if (b < 0) 0.5 else 1);
            const room = @min(@as(f64, @floatFromInt(wide * wide)), outside - down * down);
            if (room < 0) continue;
            const row = canvas.window(x0 - half, y);
            const own: @Vector(2 * half, u8) = row.px.*;
            var shown = own;
            var turned: u64 = 0;
            for (pairs) |pair| {
                const is = own == @as(@Vector(2 * half, u8), @splat(@backingInt(pair[0])));
                const lit: @Vector(2 * half, u8) = @splat(@backingInt(pair[1]));
                shown = @select(u8, is, lit, shown);
                turned |= @bitCast(is);
            }
            turned &= row.filled & within(room);
            // only its rim is torn
            var noise: soft.Row = .init(@floatFromInt(y), 6);
            var rim = turned & ~within(inside - down * down);
            while (rim != 0) : (rim &= rim - 1) {
                const across = @as(f64, @floatFromInt(@ctz(rim))) - half;
                const far = across * across + down * down;
                const x = @as(f64, @floatFromInt(x0)) + across;
                const reach = radius * (0.75 + 0.5 * noise.at(x));
                if (far >= outside or far >= reach * reach)
                    turned &= ~(rim & -%rim);
            }
            const is_turned: @Vector(2 * half, bool) = @bitCast(turned);
            row.px.* = @select(u8, is_turned, shown, own);
        }
    }

    // the px of a row no farther from its middle than the root of `square`
    fn within(square: f64) u64 {
        if (square < 0) return 0;
        const far: i32 = @intFromFloat(@sqrt(square));
        const all = ~@as(u64, 0);
        return all << @intCast(half - far) & all >> @intCast(half - 1 - far);
    }
};

pub const Lights = struct {
    own: [most]Light = undefined,
    count: usize = 0,

    // two salvos' guns
    const most = 14;

    pub fn add(lights: *Lights, at: [2]f64, radius: f64) void {
        if (lights.count == most) return;
        lights.own[lights.count] = .{ .at = at, .radius = radius };
        lights.count += 1;
    }

    pub fn step(lights: *Lights) void {
        var kept: usize = 0;
        for (lights.own[0..lights.count]) |light| {
            if (light.age + 1 == Light.grows.len) continue;
            lights.own[kept] = light;
            lights.own[kept].age += 1;
            kept += 1;
        }
        lights.count = kept;
    }

    pub fn draw(lights: *const Lights, canvas: anytype, level: u2, in_cloud: bool) void {
        for (lights.own[0..lights.count]) |light| {
            const age = light.age;
            const cloud = on_cloud[@min(2, age / 2)];
            const cloth: Lit = if (age < 3) on_cloth[level - 1] else &.{};
            if (in_cloud)
                light.shine(canvas, cloud, cloud)
            else
                light.shine(canvas, cloud, cloth);
        }
    }
};

// what turns into what in the light
const Lit = []const [2]Color;
const on_cloud = [3]Lit{
    &.{ .{ .snow, .sand }, .{ .sky, .sand }, .{ .blue, .orange }, .{ .navy, .red } },
    &.{ .{ .sky, .sand }, .{ .blue, .red }, .{ .navy, .wine } },
    &.{.{ .blue, .wine }},
};
const on_cloth = [3]Lit{
    &.{ .{ .navy, .blue }, .{ .blue, .sky }, .{ .sky, .sand } },
    &.{ .{ .ink, .navy }, .{ .navy, .blue }, .{ .blue, .orange } },
    &.{ .{ .wine, .red }, .{ .red, .orange }, .{ .orange, .sand } },
};
