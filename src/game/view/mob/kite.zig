//! the kite and its reel: the reel crawling, winding, hauled or stalled; the kite in its gust

const engine_fixed = @import("engine:fixed.zig");
const std = @import("std");
const fx_particle = @import("../../fx/particle.zig");
const timing = @import("../timing.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_mob_kite = @import("../../art/mob/kite.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const EntityMobReel = @import("../../entity/mob/Reel.zig");
const Seen = @import("Seen.zig");
const EntityMobs = @import("../../entity/Mobs.zig");

pub const eye = [3]f32{ 16, 16, 9 };
pub const tiles = [2]usize{ art_mob_kite.w, 2 };

pub const wind_ticks = 6;

pub const on_feet = timing.feet_cells(
    &.{},
    &.{ art_mob_kite.crawl, art_mob_kite.wind, art_mob_kite.haul, art_mob_kite.stall },
);

pub fn sprite(seen: Seen, i: usize) engine_shader_layout.Sprite {
    const mobs = seen.mobs;
    const tick = seen.tick;
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    const anim: EngineSheetStrip, const frame: u32 = switch (mobs.state[i]) {
        .windup, .lunge, .recover => .{ art_mob_kite.wind.get(dir), tick / wind_ticks },
        .open, .stagger => if (mobs.reels[i].hold == .tangled)
            .{ art_mob_kite.haul.get(dir), 0 }
        else
            .{ art_mob_kite.stall.get(dir), 0 },
        .down => .{ art_mob_kite.stall.get(dir), 0 },
        else => .{ art_mob_kite.crawl.get(dir), tick / timing.walk_ticks },
    };
    const pos = mobs.drawn_at(i);
    const x = pos[0] + mobs.size_px(i) / 2 - art_mob_kite.w * engine_shader_layout.tile_px / 2;
    const cell = anim.cell(frame);
    return engine_sheet_cell.feet_up(
        engine_sheet_cell.sprite(x, pos[1], cell, art_mob_kite.w, 2),
        art_mob_kite.feet_up,
    );
}

const gust_frame_ticks = 5;
const gust_bob = 2.0;
const gust_rate = 0.13;
const kite_root = [2]f32{ 16, 27 };
const reel_top = 8;
const wire_gap = 3;
pub const max_wire_dots = 48;

/// the flying kite (the gust pose only), its shadow under it and the taut wire to the reel;
/// tangled on the drum or wrecked it is the reel's own frame
pub fn add_flight(sorted: *EngineSorted, mobs: *const EntityMobs, tick: u32, i: usize) void {
    const reel = mobs.reels[i];
    if (!mobs.alive(i) or reel.hold == .tangled) return;
    const phase, const progress = EntityMobReel.phase_of(mobs, i);
    const from = engine_fixed.to_float(mobs.middle(i));
    const flight = reel.flight(
        from,
        EntityMobReel.wire_angle(EntityMobReel.face_angle(mobs, i), phase, progress),
    );
    const time: f32 = @floatFromInt(tick);
    const still = reel.hold == .stalled;
    const height = flight.z + if (still) 0 else @sin(time * gust_rate) * gust_bob;
    const frame = if (still) 0 else tick / gust_frame_ticks;
    const cell = art_mob_kite.gust.cell(frame);
    const shadow = flight.shadow;
    const top = [2]f32{ shadow[0] - kite_root[0], shadow[1] - height - kite_root[1] };
    const kite = engine_sheet_cell.sprite(top[0], top[1], cell, 2, 2);
    sorted.add_keyed(kite, shadow[1] + height);

    const origin = fx_particle.origin;
    const shade = fx_particle.shape_cell(.blob, .ink, false);
    const on_ground =
        engine_sheet_cell.sprite(shadow[0] - origin[0], shadow[1] - origin[1], shade, 1, 1);
    sorted.add_ground(engine_sheet_cell.flat(on_ground));

    const wire_from = [2]f32{ from[0], from[1] - reel_top };
    const wire = [2]f32{ shadow[0] - wire_from[0], shadow[1] - height - wire_from[1] };
    const len = @sqrt(wire[0] * wire[0] + wire[1] * wire[1]);
    const dots: usize = @min(@as(usize, @intFromFloat(len / wire_gap)), max_wire_dots);
    const taut = fx_particle.shape_cell(.dot, .snow, false);
    for (1..dots) |dot| {
        const share = @as(f32, @floatFromInt(dot)) / @as(f32, @floatFromInt(dots));
        const x = wire_from[0] + wire[0] * share - origin[0];
        const y = wire_from[1] + wire[1] * share - origin[1];
        sorted.add_ground(engine_sheet_cell.flat(engine_sheet_cell.sprite(x, y, taut, 1, 1)));
    }
}

comptime {
    std.debug.assert(EntityMobReel.spread < std.math.pi);
}
