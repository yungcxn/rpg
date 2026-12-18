//! the hands scroll's glove drawn: on its path, its reach ring, smears, stars, puffs, claps, print

// the round 10 mockup's effects (agent/scratch/glove/mock10.py, two ticks a mockup frame) keyed
// on the path's phases (system/weapon/Glove/path.zig); px offsets below are the mockup's
const std = @import("std");
const palette = @import("palette");
const EngineSorted = @import("engine:Sorted.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const art_glove = @import("../../art/glove.zig");
const fx_particle = @import("../../fx/particle.zig");
const entity_mob = @import("../../entity/mob.zig");
const SystemWeaponGlove = @import("../../system/weapon/Glove.zig");
const system_weapon_glove_path = @import("../../system/weapon/Glove/path.zig");
const Seen = @import("Seen.zig");
const thunder = @import("thunder.zig");
const zap = @import("zap.zig");

const tile_px = engine_shader_layout.tile_px;
// the reach ring: px between its dots, sky at rest; denser and snow while the count runs
const ring_gap = 4;
const ring_gap_counting = 3;
const ring_dots_most = 128;
// the glove sorts over what stands on its ground spot (the palm on the mob's front)
const over_px = 1;
// the stomp's print: its cracks faded green late, blinking out at the end
const print_faded_ticks = 64;
const print_blink_ticks = 52;
// the puffs' frames (12, 10, 8, 6 and 4 px across the middle) and ticks a frame
const puff_frame_ticks = 2;
const stomp_puff_first = [4]u8{ 2, 1, 0, 0 };
const stomp_puff_up = [4]f32{ 26, 30, 34, 40 };
// the full count's forming cloud: it grows from its smallest frame to its biggest a frame each
// `puff_frame_ticks`, the hand shows from its peak on, then it parts; its middle this far over
// the hand's palm
const form_hand_ticks = (art_glove.puff.frames - 1) * puff_frame_ticks;
const form_cloud_up = 18;
// the glove, the double claps' two gloves, two puffs and a star each, a star and a puff, the
// smears' and rays' dots (zap's line caps them)
pub const max_sprites = 1 + 5 * entity_mob.max + 2 + zap.most_dots;
pub const max_ground = ring_dots_most + 1;
// the full count's cut in (mock10.py banner_post, two ticks a mockup frame; lengthened and
// centred after the in game page, the user 2026-12-17): the band's height a frame, in the
// screen's middle; the hand falls from the screen's top edge over ten frames (faster each),
// lands on frame 12 (held 4 more) and stays to frame 30, rays round it to frame 18
const band_px = [_]u8{ 14, 36 } ++ @as([29]u8, @splat(60)) ++ [_]u8{ 36, 14 };
const fall_first = 2;
const fall_frames = 10;
const landed_first = fall_first + fall_frames;
const landed_last = 30;
const landing_held = 4;
const rays_last = landed_first + 6;
// the streaks trail the hand up to the screen's top: a cell's lines are this long, and end
// this far above the hand's ink
const streak_px = 22;
const streak_gap = 3;
// the floor line's px in from the band's sides
const floor_inset = 4;
comptime {
    std.debug.assert(2 * (band_px.len + landing_held) == SystemWeaponGlove.cut_in_ticks);
}
// the band's rows (top, bottom, three between, the floor's line), the hand, its rays and the
// streak cells up the screen
pub const cut_in_most = 6 * (engine_shader_layout.max_view[0] / tile_px + 1) + 2 +
    engine_shader_layout.max_view[1] / streak_px + 1;

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    const glove = &seen.runs.glove;
    const around: SystemWeaponGlove.Around = .{
        .player = seen.player,
        .mobs = seen.mobs,
        .statuses = seen.statuses,
        .tick = seen.tick,
    };
    if (glove.print) |print| add_print(sorted, print);
    if (seen.player.fighter() == .glove) add_ring(sorted, seen, glove);
    var dots: usize = 0;
    for (glove.claps, 0..) |clapping, i| {
        if (clapping == 0 or i >= seen.mobs.n) continue;
        const body = SystemWeaponGlove.body_of(seen.mobs, seen.player, .{ .mob = @intCast(i) });
        add_claps(sorted, seen, body, clapping - 1);
    }
    if (seen.player.fighter() != .glove and glove.act == .home) return;
    // FIXME perf: tick only state rebuilt every frame: place is not inlined and runs 3 sinf, 2
    //   fmodf, atan2 and a Status find; add_ring below calls Glove.nearest (a hypot per mob before
    //   the ring test: FIXME at entity/Mobs.zig nearest)
    //   fix: the step keeps the tick's Place for the view
    //   gain: ~0.1-0.2 us a frame while the glove is out (guess)
    const place = glove.place(around);
    const body = SystemWeaponGlove.body_of(seen.mobs, seen.player, glove.target);
    add_effects(sorted, place, body, glove.count, &dots);
    const forming = place.phase == .form and place.into < form_hand_ticks;
    const unseen = place.phase == .gone or place.phase == .hidden or forming;
    if (!unseen) add_glove(sorted, seen, place);
}

pub fn hand(_: *EngineSorted, _: Seen, _: engine_shader_layout.Sprite, _: f32) bool {
    return false;
}

/// the full count's cut in over the dimmed world: the low banner, the 4.5 hand's long fall
/// into it, its landing (`hit_stop` counts the cut in down)
pub fn add_cut_in(
    out: []engine_shader_layout.Sprite,
    glove: *const SystemWeaponGlove,
    hit_stop: u8,
    view: [2]f32,
) usize {
    if (!glove.cut_in) return 0;
    const frame = cut_in_frame((SystemWeaponGlove.cut_in_ticks - 1) -| hit_stop);
    const band: f32 = @floatFromInt(band_px[frame]);
    const top = @round((view[1] - band) / 2);
    const bottom = top + band;
    const floor = bottom - 2;
    const middle = @floor(view[0] / 2);
    const width: u32 = @intFromFloat(view[0]);
    const half_tile = tile_px / 2;
    var n: usize = 0;

    // the ink between the lines' half tiles, the last row pulled up to end there
    const between_last = bottom - half_tile;
    var y = top + half_tile;
    while (y <= between_last) : (y += tile_px) {
        const row_y = @min(y, between_last - (tile_px - 1));
        n += engine_sheet_cell.hud_row(out[n..], 0, row_y, width, art_glove.band.middle.cell(0));
    }
    n += engine_sheet_cell.hud_row(out[n..], 0, top, width, art_glove.band.top.cell(0));
    const bottom_y = bottom - (tile_px - 1);
    n += engine_sheet_cell.hud_row(out[n..], 0, bottom_y, width, art_glove.band.bottom.cell(0));
    if (frame < fall_first or frame > landed_last) return n;

    // the hand's bottom edge: from the screen's top edge, faster each frame, onto the floor
    const landed = frame >= landed_first;
    const fallen: f32 = @floatFromInt(frame - fall_first + 1);
    const eased = fallen * fallen / (fall_frames * fall_frames);
    const edge = if (landed) floor + 1 else @round(floor * eased);
    const hand_x = middle - @as(f32, @floatFromInt(@as(u32, art_glove.banner.w) * tile_px / 2));
    const hand_y = edge - (art_glove.banner_ink_bottom + 1);
    if (!landed) {
        // the streaks' cells end above the hand's ink and climb past the screen's top
        var streak_end = hand_y + art_glove.banner_ink_top - streak_gap;
        while (streak_end > 0) : (streak_end -= streak_px) {
            out[n] = on_screen(art_glove.streaks, hand_x, streak_end - streak_px);
            n += 1;
        }
    }
    out[n] = on_screen(art_glove.banner, hand_x, hand_y);
    n += 1;
    if (!landed or frame > rays_last) return n;
    const rays_half: f32 = @floatFromInt(@as(u32, art_glove.rays.w) * tile_px / 2);
    out[n] = on_screen(art_glove.rays, middle - rays_half, floor - (tile_px - 1));
    n += 1;
    const floor_width = width - 2 * floor_inset;
    const floor_cell = art_glove.band.floor.cell(0);
    return n + engine_sheet_cell.hud_row(out[n..], floor_inset, bottom_y, floor_width, floor_cell);
}

// the mockup's frame at `elapsed` ticks: two ticks a frame, the landing held
fn cut_in_frame(elapsed: u32) usize {
    const frame = elapsed / 2;
    if (frame <= landed_first) return frame;
    if (frame <= landed_first + landing_held) return landed_first;
    return frame - landing_held;
}

fn on_screen(look: EngineSheetStrip, x: f32, y: f32) engine_shader_layout.Sprite {
    return engine_sheet_cell.screen(engine_sheet_cell.sprite(x, y, look.cell(0), look.w, look.h));
}

// a cell of `look` at frame `frame` with its middle on `at` (x, y on the screen's ground plane)
fn centred(look: EngineSheetStrip, frame: u32, at: [2]f32, flip: bool) engine_shader_layout.Sprite {
    var cell: engine_shader_layout.Cell = @bitCast(look.cell(frame));
    cell.flip = flip;
    const half = [2]f32{
        @floatFromInt(@as(u32, look.w) * tile_px / 2),
        @floatFromInt(@as(u32, look.h) * tile_px / 2),
    };
    const x = @round(at[0] - half[0]);
    const y = @round(at[1] - half[1]);
    return engine_sheet_cell.sprite(x, y, @bitCast(cell), look.w, look.h);
}

fn add_glove(sorted: *EngineSorted, seen: Seen, place: system_weapon_glove_path.Place) void {
    const palm = [2]f32{ place.at[0], place.at[1] - place.at[2] };
    const sprite = centred(place.look, place.frame, palm, place.flip);
    // its shadow and depth from the ground spot under it, not the cell's bottom
    const half: f32 = @floatFromInt(@as(u32, place.look.h) * tile_px / 2);
    const lift = std.math.clamp(@round(half - place.at[2]), -32, 31);
    const standing = engine_sheet_cell.feet_up(sprite, @intFromFloat(lift));
    if (engine_cull.casts_in(standing, seen.cam, seen.view)) {
        sorted.add_keyed(standing, place.at[1] + over_px);
    }
}

fn add_claps(
    sorted: *EngineSorted,
    seen: Seen,
    body: system_weapon_glove_path.Body,
    ticks: u16,
) void {
    const frame = ticks / 2;
    const key = body.feet[1] + over_px;
    const face_y = body.feet[1] - body.face;
    for ([_]bool{ true, false }) |left| {
        const side: f32 = if (left) -1 else 1;
        const clapping = system_weapon_glove_path.clapping(body, ticks, left);
        if (clapping) |place| add_glove(sorted, seen, place);
        // popped in from a puff, parted in one
        const puff: ?[2]f32 = switch (frame) {
            0 => .{ body.feet[0] + side * (body.half + 10), face_y + 4 },
            10 => .{ body.feet[0] + side * (body.half - 2), face_y + 2 },
            else => null,
        };
        if (puff) |at| sorted.add_keyed(centred(art_glove.puff, 1, at, false), key);
    }
    if (frame == 6) add_star(sorted, .{ body.feet[0], face_y - 5 }, true, key);
}

fn add_star(sorted: *EngineSorted, at: [2]f32, big: bool, key: f32) void {
    sorted.add_keyed(centred(art_glove.star, @intFromBool(big), at, false), key);
}

// the phase's own marks round the glove: the swing's smears, the stars of a contact, the
// flick's speed lines, the stomp's puff, the count's pops
fn add_effects(
    sorted: *EngineSorted,
    place: system_weapon_glove_path.Place,
    body: system_weapon_glove_path.Body,
    count: u2,
    dots: *usize,
) void {
    const s: f32 = if (place.flip) -1 else 1;
    const palm = [2]f32{ place.at[0], place.at[1] - place.at[2] };
    const key = place.at[1] + over_px;
    const face_y = body.feet[1] - body.face;
    const snow = fx_particle.shape_cell(.dot, .snow, false);
    const sky = fx_particle.shape_cell(.dot, .sky, false);
    switch (place.phase) {
        .swing => {
            // the fingertips' arc from the cock, the wrist's lower one
            const y = palm[1] - 14;
            const cock = palm[0] + s * 14;
            const tips = [_][2]f32{
                .{ cock, y + 2 },
                .{ palm[0] + s * 6, y - 1 },
                .{ palm[0] - s * 2, y },
            };
            smear(sorted, &tips, snow, key, dots);
            const wrist = [_][2]f32{ .{ cock, y + 12 }, .{ palm[0] + s * 8, y + 11 } };
            smear(sorted, &wrist, sky, key, dots);
        },
        .push => {
            const y = palm[1] - 12;
            smear(sorted, &.{ .{ palm[0] + s * 15, y + 1 }, .{ palm[0], y } }, snow, key, dots);
        },
        .contact => add_star(sorted, .{ palm[0] - s * 7, face_y - 3 }, true, key),
        .knock => {
            const flank = body.feet[0] + s * (body.half - 2);
            if (place.into < 2) add_star(sorted, .{ flank - s * 2, face_y - 1 }, true, key);
            if (place.into >= 8) return;
            for (0..3) |i| {
                const y = face_y - 5 + 4 * @as(f32, @floatFromInt(i));
                const long: f32 = if (i % 2 == 1) 13 else 10;
                zap.line(sorted, .{ flank, y }, .{ flank + s * long, y }, snow, key, dots);
            }
        },
        .landed => if (place.into < 2) {
            add_star(sorted, .{ body.feet[0], face_y - 7 }, count > 0, key);
        },
        .gone => {
            const frame = stomp_puff_first[count] + place.into / puff_frame_ticks;
            if (frame >= art_glove.puff.frames) return;
            const at = [2]f32{ body.feet[0], body.feet[1] - stomp_puff_up[count] };
            sorted.add_keyed(centred(art_glove.puff, frame, at, false), key);
        },
        .count => if (count > 0 and place.into < 4) {
            const middle = [2]f32{ palm[0] + 1, palm[1] - 14 };
            const r: f32 = 3 + @as(f32, @floatFromInt(count));
            for (0..8) |i| {
                const angle = std.math.degreesToRadians(22.5 + 45 * @as(f32, @floatFromInt(i)));
                const way = [2]f32{ @cos(angle), @sin(angle) };
                const from = [2]f32{ middle[0] + way[0] * r, middle[1] + way[1] * r };
                const to = [2]f32{ middle[0] + way[0] * (r + 3), middle[1] + way[1] * (r + 3) };
                const color: palette.Color = if (i % 2 == 1) .snow else .sand;
                zap.line(sorted, from, to, fx_particle.shape_cell(.dot, color, false), key, dots);
            }
        },
        .form => {
            // grows to its peak, then parts round the formed hand
            const last = art_glove.puff.frames - 1;
            const step: u32 = place.into / puff_frame_ticks;
            const frame = if (step <= last) last - step else step - last;
            if (frame > last) return;
            const at = [2]f32{ palm[0], palm[1] - form_cloud_up };
            sorted.add_keyed(centred(art_glove.puff, frame, at, false), key);
        },
        .hover, .fly, .turn, .cock, .through, .follow, .load, .flicked, .rise, .drop, .lift => {},
        .hidden => {},
    }
}

// a smear two px thick along `points`
fn smear(
    sorted: *EngineSorted,
    points: []const [2]f32,
    cell: u32,
    key: f32,
    dots: *usize,
) void {
    for (points[0 .. points.len - 1], points[1..]) |from, to| {
        for ([_]f32{ 0, 1 }) |down| {
            const start = [2]f32{ from[0], from[1] + down };
            zap.line(sorted, start, .{ to[0], to[1] + down }, cell, key, dots);
        }
    }
}

// the reach round the mob next to the player; lit while the count holds it
fn add_ring(sorted: *EngineSorted, seen: Seen, glove: *const SystemWeaponGlove) void {
    const counting = glove.act == .count;
    const near = SystemWeaponGlove.nearest(seen.player, seen.mobs);
    const target = if (counting) glove.target else near;
    const aimed = target orelse return;
    const body = SystemWeaponGlove.body_of(seen.mobs, seen.player, aimed);
    const radii = [2]f32{ SystemWeaponGlove.reach_x, SystemWeaponGlove.reach_y };
    const gap: f32 = if (counting) ring_gap_counting else ring_gap;
    const dots: usize = @intFromFloat(@round(thunder.perimeter(radii) / gap));
    const color: palette.Color = if (counting) .snow else .sky;
    thunder.dotted(sorted, body.feet, radii, @min(dots, ring_dots_most), color);
}

// the stomp's hand pressed in the ground (the impact frames flash its landing), its cracks
// faded late, blinking out
fn add_print(sorted: *EngineSorted, print: SystemWeaponGlove.Print) void {
    if (print.age >= print_blink_ticks and print.age / 2 % 2 == 1) return;
    const look = switch (print.count) {
        0 => art_glove.prints.none,
        1 => art_glove.prints.one,
        2, 3 => art_glove.prints.two,
    };
    const at = [2]f32{ print.at[0], print.at[1] + 1 };
    const sprite = engine_sheet_cell.flat(centred(look, 0, at, false));
    const faded = print.age >= print_faded_ticks;
    const green = @backingInt(palette.Color.green);
    sorted.add_ground(if (faded) engine_sheet_cell.tinted(sprite, green) else sprite);
}

test "glove cut in: fits its budget each tick; the hand enters at the top, lands mid screen" {
    const glove: SystemWeaponGlove = .{ .cut_in = true };
    const widest = [2]f32{
        @floatFromInt(engine_shader_layout.max_view[0]),
        @floatFromInt(engine_shader_layout.max_view[1]),
    };
    const hand_cell = art_glove.banner.cell(0);
    const streak_cell = art_glove.streaks.cell(0);
    const floor = @round((widest[1] - 60) / 2) + 60 - 2;
    var buf: [cut_in_most]engine_shader_layout.Sprite = undefined;
    var enters: u32 = 0;
    var lands: u32 = 0;
    var hit_stop: u8 = 0;
    while (hit_stop < SystemWeaponGlove.cut_in_ticks) : (hit_stop += 1) {
        const n = add_cut_in(&buf, &glove, hit_stop, widest);
        var falling: ?engine_shader_layout.Sprite = null;
        var streak_top: f32 = widest[1];
        for (buf[0..n]) |sprite| {
            if (sprite.cell == hand_cell) falling = sprite;
            if (sprite.cell == streak_cell) streak_top = @min(streak_top, sprite.y);
        }
        const drawn = falling orelse continue;
        const ink_bottom = drawn.y + art_glove.banner_ink_bottom;
        const first = cut_in_frame((SystemWeaponGlove.cut_in_ticks - 1) - hit_stop) == fall_first;
        if (first) enters += @intFromBool(ink_bottom >= 0 and ink_bottom < tile_px);
        lands += @intFromBool(ink_bottom == floor);
        // streaks run from above the hand's ink past the screen's top
        const ink_top = drawn.y + art_glove.banner_ink_top;
        if (ink_bottom < floor and ink_top > streak_gap) try std.testing.expect(streak_top <= 0);
    }
    try std.testing.expectEqual(2, enters);
    try std.testing.expectEqual(2 * (landed_last - landed_first + 1 + landing_held), lands);
}
