//! the kite and its reel: the reel crawling, winding, hauled or stalled; the kite in its gust

const std = @import("std");
const Game = @import("../../Game.zig");
const particles = @import("../../fx/particles.zig");
const timings = @import("../timings.zig");
const Sorted = @import("../Sorted.zig");
const art_kite = @import("../../art/mobs/kite.zig");
const engine = @import("engine");
const Mobs = @import("../../entities/Mobs.zig");
const Reel = @import("../../entities/mobs/Reel.zig");

const kite_art = art_kite;

pub const wind_ticks = 6;

pub const on_feet = timings.feet_cells(
    &.{},
    &.{ kite_art.crawl, kite_art.wind, kite_art.haul, kite_art.stall },
);

pub fn sprite(game: *const Game, i: usize) engine.layout.Sprite {
    const mobs = &game.mobs;
    const dir = engine.Strip.facing(mobs.face[i]);
    const tick = game.tick;
    const anim: engine.Strip, const frame: u32 = switch (mobs.state[i]) {
        .windup, .lunge, .recover => .{ kite_art.wind.get(dir), tick / wind_ticks },
        .open, .stagger => if (mobs.reels[i].hold == .tangled)
            .{ kite_art.haul.get(dir), 0 }
        else
            .{ kite_art.stall.get(dir), 0 },
        .down => .{ kite_art.stall.get(dir), 0 },
        else => .{ kite_art.crawl.get(dir), tick / timings.walk_ticks },
    };
    const pos = mobs.pos[i];
    const x = pos[0] + mobs.row(i).size / 2 - kite_art.w * engine.layout.tile_px / 2;
    const cell = anim.cell(frame);
    return engine.cell.feet_up(
        engine.cell.sprite(x, pos[1], cell, kite_art.w, 2),
        kite_art.feet_up,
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
pub fn add_flight(sorted: *Sorted, game: *const Game, i: usize) void {
    const r = &game.mobs;
    const reel = r.reels[i];
    if (!r.alive(i) or reel.hold == .tangled) return;
    const phase, const t = Reel.phase_of(r, i);
    const from = r.middle(i);
    const fl = reel.flight(from, Reel.wire_angle(Reel.face_angle(r, i), phase, t));
    const tick: f32 = @floatFromInt(game.tick);
    const still = reel.hold == .stalled;
    const z = fl.z + if (still) 0 else @sin(tick * gust_rate) * gust_bob;
    const frame = if (still) 0 else game.tick / gust_frame_ticks;
    const cell = art_kite.gust.cell(frame);
    const top = [2]f32{ fl.shadow[0] - kite_root[0], fl.shadow[1] - z - kite_root[1] };
    const kite = engine.cell.sprite(top[0], top[1], cell, 2, 2);
    sorted.add_keyed(kite, fl.shadow[1] + z);
    const o = particles.origin;
    const shade = particles.shape_cell(.blob, .ink, false);
    sorted.add_ground(
        engine.cell.flat(engine.cell.sprite(fl.shadow[0] - o[0], fl.shadow[1] - o[1], shade, 1, 1)),
    );
    const a = [2]f32{ from[0], from[1] - reel_top };
    const b = [2]f32{ fl.shadow[0], fl.shadow[1] - z };
    const len = @sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]));
    const dots: usize = @min(@as(usize, @intFromFloat(len / wire_gap)), max_wire_dots);
    const taut = particles.shape_cell(.dot, .snow, false);
    for (1..dots) |k| {
        const f = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(dots));
        const p = [2]f32{ a[0] + (b[0] - a[0]) * f - o[0], a[1] + (b[1] - a[1]) * f - o[1] };
        sorted.add_ground(engine.cell.flat(engine.cell.sprite(p[0], p[1], taut, 1, 1)));
    }
}

comptime {
    std.debug.assert(max_wire_dots + 1 <= Sorted.ground_max);
    std.debug.assert(Reel.spread < std.math.pi);
}
