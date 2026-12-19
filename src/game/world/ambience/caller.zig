//! the callers: which live calls sing where and when, and their answers

const std = @import("std");
const ambience_call = @import("call.zig");
const Rng = @import("engine:Rng.zig");
const maker_call = @import("engine:audio/maker/call.zig");
const panning = @import("engine:audio/panning.zig");
const layout = @import("engine:shader/layout.zig");
const world_ground = @import("../ground.zig");
const Heard = @import("Heard.zig");
const Where = @import("Where.zig");
const hour = @import("hour.zig");

const forest_callers_heard = 16;
const pond_callers_heard = 14;

pub fn chorus(day_hour: f32) f32 {
    const knots = [_]f32{
        0,   0.15, 0.8, 1.9, 2.4, 2.4, 2.0, 1.6, 1.3, 1.1, 1.0, 1.0, 0.9, 0.7, 0.55, 0.5, 0.5,
        0.5, 0.5,  0.5, 0.6, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.3, 1.3, 1.1, 0.7, 0.3,  0.1, 0,
    };
    const at = (day_hour - hour.chorus_from) * 2;
    if (at < 0 or at >= knots.len - 1) return 0;
    const i: usize = @intFromFloat(at);
    const t = at - @as(f32, @floatFromInt(i));
    return knots[i] + (knots[i + 1] - knots[i]) * t;
}

const Habitat = enum { field, forest, pond, any };

const Caller = struct {
    call: *const maker_call.Call,
    habitat: Habitat,
    per_minute: f32,
    far: [2]u8,
    answered: u8 = 0,
    answers: u8 = 1,
    steady: bool = false,
};
const steady_slot = 30 * layout.ticks_per_second;

pub const day_callers = [_]Caller{
    .{
        .call = &ambience_call.lark,
        .habitat = .field,
        .per_minute = 1.8,
        .far = .{ 110, 200 },
        .steady = true,
    },
    .{
        .call = &ambience_call.yellowhammer,
        .habitat = .field,
        .per_minute = 1.6,
        .far = .{ 80, 190 },
        .steady = true,
    },
    .{ .call = &ambience_call.pipit, .habitat = .field, .per_minute = 1.2, .far = .{ 80, 200 } },
    .{ .call = &ambience_call.quail, .habitat = .field, .per_minute = 0.8, .far = .{ 70, 190 } },
    .{
        .call = &ambience_call.wren,
        .habitat = .forest,
        .per_minute = 2.4,
        .far = .{ 70, 180 },
        .answered = 45,
    },
    .{
        .call = &ambience_call.chaffinch,
        .habitat = .forest,
        .per_minute = 2.0,
        .far = .{ 70, 200 },
    },
    .{
        .call = &ambience_call.great_tit,
        .habitat = .forest,
        .per_minute = 1.8,
        .far = .{ 70, 200 },
        .answered = 30,
    },
    .{
        .call = &ambience_call.blackbird,
        .habitat = .forest,
        .per_minute = 1.4,
        .far = .{ 60, 200 },
    },
    .{ .call = &ambience_call.pigeon, .habitat = .forest, .per_minute = 1.2, .far = .{ 60, 200 } },
    .{
        .call = &ambience_call.reed_warbler,
        .habitat = .pond,
        .per_minute = 2.6,
        .far = .{ 70, 170 },
        .steady = true,
    },
    .{
        .call = &ambience_call.coot,
        .habitat = .pond,
        .per_minute = 1.6,
        .far = .{ 70, 180 },
        .answered = 35,
    },
    .{
        .call = &ambience_call.crow,
        .habitat = .any,
        .per_minute = 1.0,
        .far = .{ 90, 230 },
        .answered = 50,
        .answers = 2,
    },
};

pub const night_callers = [_]Caller{
    .{
        .call = &ambience_call.owl,
        .habitat = .forest,
        .per_minute = 0.9,
        .far = .{ 70, 190 },
        .answered = 40,
    },
    .{
        .call = &ambience_call.ke_wick,
        .habitat = .forest,
        .per_minute = 0.7,
        .far = .{ 80, 200 },
        .answered = 85,
        .answers = 3,
    },
    .{
        .call = &ambience_call.fox,
        .habitat = .any,
        .per_minute = 0.3,
        .far = .{ 170, 240 },
        .answered = 25,
    },
    .{
        .call = &ambience_call.nightjar,
        .habitat = .field,
        .per_minute = 1.0,
        .far = .{ 110, 200 },
    },
    .{ .call = &ambience_call.steps, .habitat = .forest, .per_minute = 1.0, .far = .{ 90, 170 } },
    .{ .call = &ambience_call.quail, .habitat = .field, .per_minute = 0.6, .far = .{ 90, 200 } },
    .{
        .call = &ambience_call.reed_warbler,
        .habitat = .pond,
        .per_minute = 0.8,
        .far = .{ 60, 170 },
    },
    .{ .call = &ambience_call.coot, .habitat = .pond, .per_minute = 0.5, .far = .{ 60, 180 } },
};

fn habitats(where: Where) std.enums.EnumArray(Habitat, f32) {
    const forest = Heard.closeness(
        where.near[@backingInt(world_ground.Place.forest)],
        forest_callers_heard,
    );
    const pond = Heard.closeness(
        where.near[@backingInt(world_ground.Place.water)],
        pond_callers_heard,
    );
    return .init(.{ .field = 1 - @max(forest, pond), .forest = forest, .pond = pond, .any = 1 });
}

pub fn side_of(habitat: Habitat, where: Where, bits: u32) i8 {
    if (habitat != .forest or where.forest_pan == 0) return Heard.scatter(bits);
    const pan_off: i32 = @as(i32, @intCast(bits % 41)) - 20;
    return @intCast(
        std.math.clamp(
            @as(i32, where.forest_pan) + pan_off,
            -panning.side,
            panning.side,
        ),
    );
}

pub fn callers(
    out: *Heard,
    where: Where,
    list: []const Caller,
    rate: f32,
    salt: u32,
) void {
    const around = habitats(where);
    const here = Rng.hash(@bitCast(where.near), salt);
    for (list, 0..) |c, i| {
        const slot_salt: u32 = here +% @as(u32, @intCast(i));
        const busy = if (c.steady and rate > 0) @max(rate, 1) else rate;
        const per_minute = c.per_minute * busy * around.get(c.habitat);
        const slots_a_minute =
            60.0 * layout.ticks_per_second / @as(f32, steady_slot);
        const percent: u32 = @intFromFloat(@min(100, per_minute / slots_a_minute * 100));
        const starts = if (c.steady)
            Rng.since_slotted(where.tick, slot_salt, steady_slot, percent) == 0
        else
            Rng.poisson(where.tick, slot_salt, per_minute);
        if (!starts) continue;
        const bits = Rng.hash(where.tick, slot_salt +% 1000);
        const away: u8 = @intCast(c.far[0] + (bits >> 8) % (@as(u32, c.far[1] - c.far[0]) + 1));
        const more: u8 = @intCast((bits >> 20) % c.answers);
        const answers: u8 = if (bits % 100 < c.answered) 1 + more else 0;
        const side = side_of(c.habitat, where, bits >> 4);
        out.call_from(c.call, Rng.hash(where.tick, slot_salt +% 2000), side, away, answers);
    }
}
