//! the survey tripod drawn: legs, head, lens, the beam in chunks, the edge marker and lights

const std = @import("std");
const palette = @import("palette");
const fx_particle = @import("../../fx/particle.zig");
const fx_particle_kind = @import("../../fx/particle/kind.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const overworld = @import("../../overworld.zig");
const entity_mob_tripod = @import("../../entity/mob/tripod.zig");
const world_lighting = @import("../../world/lighting.zig");
const timing = @import("../timing.zig");
const art_base_chunk = @import("../../art/base/chunk.zig");
const art_mob_tripod = @import("../../art/mob/tripod.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const Seen = @import("Seen.zig");

pub const eye = [3]f32{ 24, 42, 33 };
pub const tiles = [2]usize{ art_mob_tripod.w, 3 };
pub const on_feet = timing.feet_cells(&.{}, &.{art_mob_tripod.head});

const pan_ticks = 90;
const kick_ticks = 8;
const head_hub = [2]f32{ 24, 17 };
const walk_hub = [3][2]f32{ .{ 24, 17.52 }, .{ 22.7, 16.84 }, .{ 25.3, 16.76 } };
const kick_hub = std.EnumArray(EngineSheetStrip.Dir, [2][2]f32).init(.{
    .down = .{ .{ 24, 15.96 }, .{ 24, 18.72 } },
    .up = .{ .{ 24, 17.16 }, .{ 24, 17 } },
    .right = .{ .{ 22.4, 16.6 }, .{ 26, 17.8 } },
    .left = .{ .{ 25.6, 16.6 }, .{ 22, 17.8 } },
});
const plant_dip = 1;

fn seat(hub: [2]f32) [2]f32 {
    return .{ @round(hub[0] - head_hub[0]), @round(hub[1] - head_hub[1]) };
}
const chest = 12;
const march_ticks = 10;
const beam_most_px: usize =
    @intFromFloat(entity_mob_tripod.beam.length + entity_mob_tripod.beam.lens);
pub const max_sprites = 4 * (2 + beam_most_px / art_base_chunk.len);

pub const Drawn = struct {
    legs: engine_shader_layout.Sprite,
    head: ?engine_shader_layout.Sprite,
    lens: ?engine_shader_layout.Sprite,
};

pub fn sprite(seen: Seen, i: usize) engine_shader_layout.Sprite {
    return drawn(seen.mobs, seen.tick, i).legs;
}

pub fn drawn(mobs: *const EntityMobs, tick: u32, i: usize) Drawn {
    const dir = EngineSheetStrip.facing(mobs.face[i]);
    var nod = [2]f32{ 0, 0 };
    var head: ?art_mob_tripod.Head = .idle;
    var turn = dir;
    const legs: EngineSheetStrip, const legs_frame: u32 = switch (mobs.state[i]) {
        .patrol, .chase => if (mobs.walked[i]) blk: {
            const chase = mobs.state[i] == .chase;
            const swing: u32 =
                if (chase) entity_mob_tripod.seek_swing else entity_mob_tripod.wander_swing;
            const step = tick / swing % 3;
            nod = seat(walk_hub[step]);
            if (tick % swing < 2) nod[1] += plant_dip;
            break :blk .{ art_mob_tripod.walk, step };
        } else blk: {
            if (mobs.state[i] == .patrol) turn = pan(tick, i);
            break :blk .{ art_mob_tripod.plant, 0 };
        },
        .alert, .count, .burst => blk: {
            if (entity_mob_tripod.phase(mobs, i) == .blink) nod[1] = -1;
            break :blk .{ art_mob_tripod.plant, 0 };
        },
        .plant => blk: {
            if (mobs.timer[i] > entity_mob_tripod.beam.plant / 2) nod[1] = plant_dip;
            break :blk .{ art_mob_tripod.plant, 0 };
        },
        .cool => blk: {
            head = .droop;
            break :blk .{ art_mob_tripod.plant, 0 };
        },
        .windup, .lunge => blk: {
            const kick: art_mob_tripod.Kick = if (mobs.state[i] == .windup) .lift else .stab;
            nod = seat(kick_hub.get(dir)[@backingInt(kick)]);
            break :blk .{ art_mob_tripod.kick.get(dir), @backingInt(kick) };
        },
        .recover => .{ art_mob_tripod.plant, 0 },
        .stagger, .open => blk: {
            head = .hurt;
            break :blk .{ art_mob_tripod.plant, 0 };
        },
        .flipped => blk: {
            head = null;
            const topple = EngineSheetStrip.mirrored(art_mob_tripod.topple, dir);
            break :blk .{ topple, tick / kick_ticks };
        },
        .down => blk: {
            head = null;
            break :blk .{
                EngineSheetStrip.mirrored(art_mob_tripod.death, dir),
                EngineSheetStrip.countdown_frame(entity_mob_tripod.row.death, mobs.timer[i], 3),
            };
        },
        .fold => blk: {
            head = null;
            break :blk .{ art_mob_tripod.fold, 0 };
        },
        .gap, .again, .guard, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .blind, .roll, .fetch, .file => unreachable,
    };
    const pos = mobs.pos[i];
    const legs_sprite = cell_at(pos, legs.cell(legs_frame));
    const head_frame = head orelse return .{ .legs = legs_sprite, .head = null, .lens = null };
    const at = [2]f32{ pos[0] + nod[0], pos[1] + nod[1] };
    const head_sprite = cell_at(at, art_mob_tripod.head.get(turn).cell(@backingInt(head_frame)));
    const core = entity_mob_tripod.lens_px.get(turn)[@backingInt(head_frame)] orelse
        return .{ .legs = legs_sprite, .head = head_sprite, .lens = null };
    const color = lens_color(mobs, i);
    const shape: fx_particle_kind.Shape = if (color == .snow) .plus else .dot;
    const origin = fx_particle.origin;
    const dot = fx_particle.shape_cell(shape, color, color != .navy);
    const lens_sprite = engine_sheet_cell.flat(
        engine_sheet_cell.sprite(
            at[0] + core[0] - origin[0],
            at[1] + core[1] - origin[1],
            dot,
            1,
            1,
        ),
    );
    return .{ .legs = legs_sprite, .head = head_sprite, .lens = lens_sprite };
}

fn cell_at(at: [2]f32, cell: u32) engine_shader_layout.Sprite {
    const placed = engine_sheet_cell.sprite(at[0], at[1], cell, art_mob_tripod.w, 3);
    return engine_sheet_cell.feet_up(placed, art_mob_tripod.feet_up);
}

fn lens_color(mobs: *const EntityMobs, i: usize) palette.Color {
    if (mobs.state[i] == .cool) return .navy;
    const phase = entity_mob_tripod.phase(
        mobs,
        i,
    ) orelse return if (mobs.state[i] == .count) .red else .sand;
    return switch (phase) {
        .sight, .focus => .red,
        .snow, .burst => .snow,
        .blink => .navy,
    };
}

fn pan(tick: u32, i: usize) EngineSheetStrip.Dir {
    return @fromBackingInt(@as(u2, @truncate(tick / pan_ticks + i)));
}

const Beamed = struct { usize, f32 };
/// the beam from the lens, `sag` px lower while the head limps
pub fn beam_sprites(
    out: []engine_shader_layout.Sprite,
    mobs: *const EntityMobs,
    i: usize,
    tick: u32,
    sag: f32,
) Beamed {
    const phase = entity_mob_tripod.phase(mobs, i) orelse return .{ 0, 0 };
    const flickered_off = mobs.tripods.of(i).lost > 0 and tick % 2 == 1;
    if (phase == .blink or flickered_off) return .{ 0, 0 };
    const line = mobs.beam_line(i, &overworld.baked.cover);
    const feet = line[0];
    const lens = entity_mob_tripod.lens_at(mobs, i) + @Vector(2, f32){ 0, sag };
    const lift = feet[1] - lens[1];
    const reach = engine_vecmath.distance(feet, mobs.tripods.of(i).beam);
    const far = engine_vecmath.distance(feet, line[1]);
    const end_h = if (reach < 1) chest else lift + (chest - lift) * far / reach;
    const on_end = [2]f32{ mobs.tripods.of(i).beam[0], mobs.tripods.of(i).beam[1] - chest };
    const lands = if (end_h < 0) lift * reach / (lift - chest) / far else 1;
    const past = [2]f32{
        feet[0] + (line[1][0] - feet[0]) * lands,
        feet[1] + (line[1][1] - feet[1]) * lands - @max(0, end_h),
    };
    var chunk_index: u32 = 0;
    const count = mobs.tripods.of(i).count;
    var n = run(out, lens, on_end, phase, count, tick, &chunk_index);
    if (phase == .burst) n += run(out[n..], on_end, past, phase, count, tick, &chunk_index);
    return .{ n, @max(feet[1], mobs.tripods.of(i).beam[1]) + 1 };
}

const Layer = struct { color: usize, at: i32 };
const red = 0;
const wine = 1;
const snow = 2;
const ink = 3;
fn layers(phase: entity_mob_tripod.Phase) []const Layer {
    return switch (phase) {
        .sight, .focus => &.{ .{ .color = red, .at = 0 }, .{ .color = ink, .at = 1 } },
        .snow => &.{
            .{ .color = red, .at = -1 },
            .{ .color = red, .at = 0 },
            .{ .color = wine, .at = 1 },
            .{ .color = ink, .at = 2 },
        },
        .burst, .blink => &.{
            .{ .color = snow, .at = -1 },
            .{ .color = snow, .at = 0 },
            .{ .color = snow, .at = 1 },
            .{ .color = ink, .at = 2 },
        },
    };
}

// FIXME perf: 2-3 runtime divides per beam chunk (up to ~12 a run), and the swing picks above
//   divide by one of 2 constants (`tick / swing % 3`, `tick % swing`)
//   fix: shift once per run, a running chunk_index % period counter, branches to comptime divisors
//   gain: ~0.05-0.1 us per tripod in view
fn lit(phase: entity_mob_tripod.Phase, count: u8, tick: u32, chunk_index: u32) bool {
    if (phase != .sight) return true;
    const third = entity_mob_tripod.beam.focus / 3;
    if (count >= 2 * third) return true;
    const period: u32 = if (count < third) 2 else 3;
    const shift = tick / march_ticks % period;
    return (chunk_index % period + period - shift) % period < period - 1;
}

fn run(
    out: []engine_shader_layout.Sprite,
    start: [2]f32,
    end: [2]f32,
    phase: entity_mob_tripod.Phase,
    count: u8,
    tick: u32,
    chunk_index: *u32,
) usize {
    const delta = [2]f32{ end[0] - start[0], end[1] - start[1] };
    const steep = @abs(delta[1]) > @abs(delta[0]);
    const major: usize = if (steep) 1 else 0;
    const minor = 1 - major;
    const from, const to = if (delta[major] >= 0) .{ start, end } else .{ end, start };
    const span = to[major] - from[major];
    if (span < 1) return 0;
    const slope = (to[minor] - from[minor]) / span;
    const chunks: u32 = @intFromFloat(@ceil(span / art_base_chunk.len));
    var n: usize = 0;
    for (0..chunks) |chunk| {
        defer chunk_index.* += 1;
        if (!lit(phase, count, tick, chunk_index.*)) continue;
        const chunk_start: f32 = @floatFromInt(chunk * art_base_chunk.len);
        const along = @min(chunk_start, span - art_base_chunk.len + 1);
        const side_start = @round(from[minor] + slope * @max(along, 0));
        const side_end = @round(from[minor] + slope * (@max(along, 0) + art_base_chunk.len));
        const rise: i32 = @intFromFloat(side_end - side_start);
        const rise_px: u32 = @min(@abs(rise), art_base_chunk.len);
        const flip = rise < 0;
        const back: f32 = if (flip)
            @floatFromInt(art_base_chunk.offset(art_base_chunk.len - 1, rise_px))
        else
            0;
        for (layers(phase)) |layer| {
            if (n == out.len) return n;
            var at: [2]f32 = undefined;
            at[major] = @round(from[major] + @max(along, 0));
            at[minor] = side_start + @as(f32, @floatFromInt(layer.at));
            if (flip and !steep) at[minor] -= back;
            if (flip and steep) at[minor] -= art_base_chunk.len - 1;
            const cell = art_mob_tripod.chunk_cell(layer.color, rise_px, steep, flip);
            out[n] = engine_sheet_cell.flat(engine_sheet_cell.sprite(at[0], at[1], cell, 1, 1));
            n += 1;
        }
    }
    return n;
}

pub fn marker(
    mobs: *const EntityMobs,
    i: usize,
    cam: [2]f32,
    view: [2]f32,
    tick: u32,
) ?engine_shader_layout.Sprite {
    const phase = entity_mob_tripod.phase(mobs, i) orelse return null;
    if (phase == .blink) return null;
    const lens = entity_mob_tripod.lens_at(mobs, i);
    const on_screen = [2]f32{ lens[0] - cam[0], lens[1] - cam[1] };
    const inside_x = on_screen[0] >= 0 and on_screen[0] < view[0];
    const inside_y = on_screen[1] >= 0 and on_screen[1] < view[1];
    if (inside_x and inside_y) return null;
    const every: u32 = if (phase == .sight) 16 else 8;
    if (tick / every % 2 == 1 and phase != .burst) return null;
    const edge = 4;
    const x = std.math.clamp(on_screen[0], edge, view[0] - edge);
    const y = std.math.clamp(on_screen[1], edge, view[1] - edge);
    const color: palette.Color = switch (phase) {
        .sight, .focus => .red,
        .snow, .blink, .burst => .snow,
    };
    const origin = fx_particle.origin;
    return engine_sheet_cell.hud(
        @round(x - origin[0]),
        @round(y - origin[1]),
        fx_particle.shape_cell(.plus, color, true),
    );
}

const lens_glow = 0xff3828;
const snow_glow = 0xd8ecff;
const flash_glow = 0xf0f8ff;
const lens_radius = 14;
const snow_radius = 20;
const flash_radius = 32;
pub fn lights(
    out: []engine_shader_layout.Light,
    mobs: *const EntityMobs,
    i: usize,
    hour: f32,
) usize {
    const phase = entity_mob_tripod.phase(mobs, i) orelse return 0;
    if (phase == .blink) return 0;
    const lens = entity_mob_tripod.lens_at(mobs, i);
    const feet = mobs.feet(i);
    const glow: u32 = switch (phase) {
        .sight, .focus => lens_glow,
        .snow => snow_glow,
        .blink, .burst => flash_glow,
    };
    const color = world_lighting.by_night(glow, hour);
    if (color == 0 or out.len == 0) return 0;
    const radius: f32 = switch (phase) {
        .sight, .focus => lens_radius,
        .snow => snow_radius,
        .blink, .burst => flash_radius,
    };
    out[0] = .{
        .x = feet[0],
        .y = feet[1],
        .radius = radius,
        .color = color,
        .height = feet[1] - lens[1],
    };
    if (phase != .burst or out.len < 2) return 1;
    const end = mobs.beam_line(i, &overworld.baked.cover)[1];
    out[1] = .{ .x = end[0], .y = end[1], .radius = flash_radius, .color = color, .height = chest };
    return 2;
}
