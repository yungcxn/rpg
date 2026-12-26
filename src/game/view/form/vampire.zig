//! red_eyes round the vampire's face: a faint glow by day, a far ring at night; his change's light

const std = @import("std");
const palette = @import("palette");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const system_form_vampire = @import("../../system/form/vampire.zig");
const cull = @import("engine:cull.zig");
const lighting = @import("../../world/lighting.zig");
const daylight = @import("engine:daylight.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const base_sheet = @import("../../art/base/sheet.zig");
const art_form_vampire = @import("../../art/form/vampire.zig");
const dither = @import("engine:shader/dither.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const fight_form = @import("../../fight/form.zig");
const player_look = @import("../../player/look.zig");
const Skilltree = @import("../../Skilltree.zig");
const blood_shield = @import("blood_shield.zig");
const vampire_talons = @import("vampire/talons.zig");
const vampire_bite = @import("vampire/bite.zig");
const drain = @import("vampire/drain.zig");

// its share of the dynamic sprites (a test walks every frame, pulse and facing)
pub const max_sprites = 112;
// the glows sit behind the head: only what passes its outline shows; facing up over its back
const glow_behind: f32 = -0.01;
const glow_over: f32 = 0.01;

// offset from the face's anchor (its middle rounded down)
const Dot = struct { dx: i8, dy: i8, color: palette.Color };

// a glow as rings around a center (offset from the anchor): red out to `red`, wine on to
// `wine`, rows `squash` times as far
const Glow = struct {
    center: [2]f32,
    squash: f32 = 1,
    red: f32,
    wine: f32,
};

// facing down or up the anchor sits half a px left of the eyes' middle, sideways on the eye
const Anchor = enum { front, side };

fn dots(comptime glow: Glow) []const Dot {
    @setEvalBranchQuota(20_000);
    const reach: i8 = @intFromFloat(@ceil(glow.wine) + 1);
    var out: []const Dot = &.{};
    var dy: i8 = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx: i8 = -reach;
        while (dx <= reach) : (dx += 1) {
            const x = @as(f32, @floatFromInt(dx)) - glow.center[0];
            const y = (@as(f32, @floatFromInt(dy)) - glow.center[1]) * glow.squash;
            const distance = @sqrt(x * x + y * y);
            if (distance >= glow.wine) continue;
            const color: palette.Color = if (distance < glow.red) .red else .wine;
            out = out ++ &[_]Dot{.{ .dx = dx, .dy = dy, .color = color }};
        }
    }
    return out;
}

// the faint glow by day (at night the far ring alone, as take c): round the eye sideways (page
// vamp-wolf-2 take a: a red px over the front of the face, a wine one below), facing down a
// flat red one passing each cheek of the count's wide head by a px; none from behind
const faint_glow = std.enums.EnumArray(Anchor, []const Dot).init(.{
    .front = dots(.{ .center = .{ 0.5, 0 }, .squash = 4, .red = 10.6, .wine = 10.6 }),
    .side = dots(.{ .center = .{ 0, 0 }, .red = 2.5, .wine = 2.9 }),
});

// the far ring at night, take c's (page vamp-wolf-2, 2026-12-04; its mockup code vw2.zig, `far`)
// moved out 4 px round the count's wider head: a soft band 9 to 13 px out around the head's
// middle, rows 1.1 times as far, red out to 11 px, wine past it; ordered dither from 0.5 + 0.4 *
// pulse at its inner edge down to none at the rim, the pulse stepping every 100 ms
const far_ring = struct {
    const from = 9.0;
    const to = 13.0;
    const red = 11.0;
    const squash = 1.1;
    const pulse = [_]f32{ 0.3, 0.5, 0.7, 0.5 };
    const pulse_ticks = layout.ticks_per_second / 10;
    const reach: i32 = @intFromFloat(to);
    const from_eye = std.enums.EnumArray(Anchor, [2]f32).init(.{
        .front = .{ 0, 0 },
        .side = .{ -4, 0 },
    });
    // take c's center px on its canvas (its eye at 33, 34): the dither's phase
    const phase = [2]i32{ 31, 35 };

    // px from the center's px; null where the dither drops it
    fn at(px: [2]i32, center_frac: [2]f32, step: usize) ?palette.Color {
        const x = @as(f32, @floatFromInt(px[0])) - center_frac[0];
        const y = (@as(f32, @floatFromInt(px[1])) - center_frac[1]) * squash;
        const distance = @sqrt(x * x + y * y);
        if (distance < from or distance > to) return null;
        const keep = (0.5 + pulse[step] * 0.4) * (1 - (distance - from) / (to - from));
        const sheet_cell = [2]i32{ @mod(px[0] + phase[0], 4), @mod(px[1] + phase[1], 4) };
        const rank = dither.bayer4(@intCast(sheet_cell[0]), @intCast(sheet_cell[1]));
        if (@as(f32, @floatFromInt(rank)) >= keep * 16) return null;
        return if (distance > red) .wine else .red;
    }
};

fn pulse_step(tick: u32) usize {
    return tick / far_ring.pulse_ticks % far_ring.pulse.len;
}

// where the glows center (px in his cell: between the eyes, sideways on the one shown, facing up
// where they would be)
const Face = struct { mid: [2]f32, anchor: Anchor, back: bool };

// his face while he stands, moves or is hurt; a move and the change wear no glow
fn face_of(player: *const Player) ?Face {
    const bare = player.grip != null or player.flinching() or switch (player.mode) {
        .idle, .walk, .run, .roll => true,
        .attack, .morph, .swap => false,
    };
    return if (bare) face_at(player_look.marks(player), player.dir) else null;
}

fn face_at(marks: *const art_form_vampire.Marks, dir: @FieldType(Player, "dir")) Face {
    const side = dir == .left or dir == .right;
    const x: f32 = @floatFromInt(marks.eyes[0]);
    const y: f32 = @floatFromInt(marks.eyes[1]);
    return .{
        .mid = .{ if (side) x else x - 0.5, y },
        .anchor = if (side) .side else .front,
        .back = dir == .up,
    };
}

fn glows(skilltree: *const Skilltree) bool {
    return skilltree.level(.eyes) >= 1;
}

// a px of his cell on the world, mirrored with the body, unlit
fn dot(body: layout.Sprite, at: [2]i32, color: palette.Color) layout.Sprite {
    const body_cell: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    const cell_px: i32 = art_form_vampire.cell_px;
    const x: f32 = @floatFromInt(if (body_cell.flip) cell_px - 1 - at[0] else at[0]);
    const y: f32 = @floatFromInt(at[1] - cell_px);
    const middle = body.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2;
    const corner = [2]f32{ middle - cell_px / 2 + x, cull.bottom(body) + y };
    const sheet_cell = game_fx_particle.shape_cell(.dot, color, false);
    const origin = game_fx_particle.origin;
    return cell.unlit(cell.sprite(corner[0] - origin[0], corner[1] - origin[1], sheet_cell, 1, 1));
}

// whether the body has art at a px of his cell (unmirrored)
fn inked(body: layout.Sprite, at: [2]i32) bool {
    const body_cell: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    const w = @as(i32, size.w) * layout.tile_px;
    const h = @as(i32, size.h) * layout.tile_px;
    const x = at[0] - @divExact(art_form_vampire.cell_px - w, 2);
    const y = at[1] - (art_form_vampire.cell_px - h);
    if (x < 0 or y < 0 or x >= w or y >= h) return false;
    const left = @as(usize, body_cell.tx) * layout.tile_px;
    const top = @as(usize, body_cell.ty) * layout.tile_px;
    return base_sheet.pixel(left + @as(usize, @intCast(x)), top + @as(usize, @intCast(y))) != 0;
}

// one glow px in his cell, unmirrored; facing up the ring lies over the body: the head's back faces
// the view (the user 2026-12-07)
const Placed = struct { at: [2]i32, color: palette.Color, over: bool = false };

// the glow outside the body, the faint one by day, the far ring at night, in `out`; returns how
// many there are, more than `out` holds only past `max_sprites`
fn place(face: Face, body: layout.Sprite, night: bool, step: usize, out: []Placed) usize {
    var n: usize = 0;
    if (!night) {
        if (face.back) return 0;
        const eye = [2]i32{ @intFromFloat(@floor(face.mid[0])), @intFromFloat(face.mid[1]) };
        for (faint_glow.get(face.anchor)) |glow_dot| {
            const at = [2]i32{ eye[0] + glow_dot.dx, eye[1] + glow_dot.dy };
            if (inked(body, at)) continue;
            n = put(out, n, .{ .at = at, .color = glow_dot.color });
        }
        return n;
    }
    const offset = far_ring.from_eye.get(face.anchor);
    const center = [2]f32{ face.mid[0] + offset[0], face.mid[1] + offset[1] };
    const whole = [2]f32{ @floor(center[0]), @floor(center[1]) };
    const head = [2]i32{ @intFromFloat(whole[0]), @intFromFloat(whole[1]) };
    const frac = [2]f32{ center[0] - whole[0], center[1] - whole[1] };
    var dy: i32 = -far_ring.reach;
    while (dy <= far_ring.reach) : (dy += 1) {
        var dx: i32 = -far_ring.reach;
        while (dx <= far_ring.reach) : (dx += 1) {
            const color = far_ring.at(.{ dx, dy }, frac, step) orelse continue;
            const at = [2]i32{ head[0] + dx, head[1] + dy };
            if (!face.back and inked(body, at)) continue;
            n = put(out, n, .{ .at = at, .color = color, .over = face.back });
        }
    }
    return n;
}

fn put(out: []Placed, n: usize, placed: Placed) usize {
    if (n < out.len) out[n] = placed;
    return n + 1;
}

/// the cuts his rakes left in the foes
pub fn add_field(sorted: *Sorted, game: *const Game) void {
    if (game.player.form == .vampire) vampire_talons.add_field(sorted, game);
}

pub fn add(
    sorted: *Sorted,
    game: *const Game,
    _: f32,
    body: layout.Sprite,
    feet_key: f32,
) void {
    // gone into bats or the ground he wears no shield or glow, only his swipe flies on
    if (game.player.form != .vampire) return;
    if (game.player.niche.gone) return vampire_talons.add(sorted, game, feet_key);
    blood_shield.add(sorted, &game.player, game.tick, body, feet_key);
    vampire_talons.add(sorted, game, feet_key);
    vampire_bite.add(sorted, game, body, feet_key);
    drain.add(sorted, game, body, feet_key);
    if (!glows(&game.skilltree)) return;
    const face = face_of(&game.player) orelse return;
    const night = lighting.is_night(game.hour());
    var buf: [max_sprites]Placed = undefined;
    const n = place(face, body, night, pulse_step(game.tick), &buf);
    for (buf[0..@min(n, buf.len)]) |placed| {
        const key = feet_key + if (placed.over) glow_over else glow_behind;
        sorted.add_keyed(dot(body, placed.at, placed.color), key);
    }
}

// the change's light on the world
const eyes_up_px = 33;
const flash_radius = 56;
const flash_color = 0xd8e4ff;
const eyes_radius = 12;
const eyes_fade_ticks = 14;
const eyes_color = 0xc01828;

fn flashing(shown: art_form_vampire.Frame) bool {
    return shown == .deep_flash or shown == .risen_flash or shown == .flare_flash;
}

// white on the flashes, the eyes' red from the flare on (into the form)
pub fn light(
    player: *const Player,
    sun: [3]f32,
    sprite: layout.Sprite,
) ?layout.Light {
    if (!system_form_vampire.own_change(player)) return null;
    const ground = @Vector(2, f32){
        sprite.x + layout.tile_px / 2,
        cull.bottom(sprite) - 1,
    };
    const shown = system_form_vampire.frame(player);
    if (flashing(shown)) return .{
        .x = ground[0],
        .y = ground[1],
        .radius = flash_radius,
        .color = flash_color,
        .height = system_form_vampire.chest_up,
    };
    const lit = shown == .flare or shown == .billow or shown == .settle or shown == .stand;
    if (!lit or player.morph_to != .vampire) return null;
    // it dies down with the change, no pop as he stands
    const left: f32 = @floatFromInt(player.morph_len() - player.mode_ticks);
    return .{
        .x = ground[0],
        .y = ground[1],
        .radius = eyes_radius * @min(1, left / eyes_fade_ticks),
        .color = daylight.by_night(eyes_color, sun),
        .height = eyes_up_px,
    };
}

fn count_unlit(sorted: *const Sorted) usize {
    var count: usize = 0;
    for (sorted.items[0..sorted.n]) |keyed| {
        const size: layout.Size = @bitCast(keyed.s.size);
        count += @intFromBool(size.unlit);
    }
    return count;
}

test "every form, node and hour: glows on the vampire alone, with red_eyes alone" {
    const t = std.testing;
    var game = Game.init();
    for (std.enums.values(fight_form.Id)) |form| {
        for ([_]bool{ false, true }) |owned| {
            var counts: [2]usize = undefined;
            for ([_]f32{ 12, 23 }, &counts) |hour, *count| {
                game.player.form = form;
                game.skilltree.owned.setPresent(.red_eyes, owned);
                game.counters.set_hour(hour);
                var buffers: Sorted.Buffers(max_sprites, 0) = .{};
                var sorted = buffers.sorted();
                const figure = player_look.sprite_at(&game.player, 0);
                add(&sorted, &game, 0, player_look.drawn(&game.player, figure), 0);
                count.* = count_unlit(&sorted);
            }
            const shows = form == .vampire and owned;
            if (!shows) {
                try t.expectEqual([2]usize{ 0, 0 }, counts);
                continue;
            }
            try t.expect(counts[0] > 2 and counts[1] > counts[0]);
        }
    }
}

test "a glow dot lands on its px of the body, mirrored with it facing left" {
    const t = std.testing;
    const origin = game_fx_particle.origin;
    const strip = art_form_vampire.look.idle.get(.down);
    const placed = art_form_vampire.on_sheet(0, strip.cell(0));
    const h = art_form_vampire.Placed.h;
    const right = cell.sprite(100, 200, placed.cell, placed.w, h);
    var flipped: layout.Cell = @bitCast(placed.cell);
    flipped.flip = true;
    const left = cell.sprite(100, 200, @bitCast(flipped), placed.w, h);
    // the body box's own top left px and its mirror
    const w = @as(i32, placed.w) * layout.tile_px;
    const from = [2]i32{
        @divExact(art_form_vampire.cell_px - w, 2),
        art_form_vampire.cell_px - h * layout.tile_px,
    };
    const at_right = dot(right, from, .red);
    try t.expectEqual([2]f32{ 100, 200 }, [2]f32{ at_right.x + origin[0], at_right.y + origin[1] });
    const at_left = dot(left, from, .red);
    try t.expectEqual(100 + @as(f32, @floatFromInt(w - 1)), at_left.x + origin[0]);
}

test "a dot cell's pixel is its color, for every color a glow draws" {
    const origin = game_fx_particle.origin;
    for ([_]palette.Color{ .wine, .red }) |color| {
        const sheet_cell: layout.Cell = @bitCast(game_fx_particle.shape_cell(
            .dot,
            color,
            false,
        ));
        const origin_x: usize = @intFromFloat(origin[0]);
        const origin_y: usize = @intFromFloat(origin[1]);
        const x = @as(usize, sheet_cell.tx) * layout.tile_px + origin_x;
        const y = @as(usize, sheet_cell.ty) * layout.tile_px + origin_y;
        try std.testing.expectEqual(@as(u8, @backingInt(color)), base_sheet.pixel(x, y));
    }
}

const Shown = struct { face: Face, body: layout.Sprite };

// every frame that wears a glow, at every level and facing
fn shown_frames(out: *[3 * 4 * 10]Shown) []const Shown {
    var n: usize = 0;
    const look = art_form_vampire.look;
    for (0..art_form_vampire.levels) |level| {
        for ([_]SheetStrip.Strips{ look.idle, look.move, look.hurt, look.hurt_flash }) |strips| {
            for (std.enums.values(SheetStrip.Dir)) |dir| for (0..strips.get(dir).frames) |frame| {
                const strip = strips.get(dir);
                const at: u32 = @intCast(frame);
                const placed = art_form_vampire.on_sheet(level, strip.cell(at));
                out[n] = .{
                    .face = face_at(art_form_vampire.marks(strip, at), dir),
                    .body = cell.sprite(0, 0, placed.cell, placed.w, art_form_vampire.Placed.h),
                };
                n += 1;
            };
        }
    }
    return out[0..n];
}

test "the glows center on his drawn eyes" {
    const t = std.testing;
    const pink = @backingInt(palette.Color.pink);
    const look = art_form_vampire.look;
    for (0..art_form_vampire.levels) |level| for ([_]SheetStrip.Dir{ .down, .right }) |dir| {
        for ([_]SheetStrip.Strips{ look.idle, look.move, look.hurt }) |strips| {
            const strip = strips.get(dir);
            for (0..strip.frames) |frame| {
                const at: u32 = @intCast(frame);
                const placed = art_form_vampire.on_sheet(level, strip.cell(at));
                const body_cell: layout.Cell = @bitCast(placed.cell);
                var sum = [2]f32{ 0, 0 };
                var count: f32 = 0;
                const w = @as(usize, placed.w) * layout.tile_px;
                for (0..art_form_vampire.Placed.h * layout.tile_px) |y| for (0..w) |x| {
                    const left = @as(usize, body_cell.tx) * layout.tile_px;
                    const top = @as(usize, body_cell.ty) * layout.tile_px;
                    if (base_sheet.pixel(left + x, top + y) != pink) continue;
                    const inset = (art_form_vampire.cell_px - w) / 2;
                    sum[0] += @floatFromInt(x + inset);
                    sum[1] += @floatFromInt(y + layout.tile_px);
                    count += 1;
                };
                const face = face_at(art_form_vampire.marks(strip, at), dir);
                try t.expectEqual(face.mid, [2]f32{ sum[0] / count, sum[1] / count });
            }
        }
    };
}

test "both glows pass his head on both sides facing down and up, sideways ahead of his face" {
    const t = std.testing;
    var all: [3 * 4 * 10]Shown = undefined;
    for (shown_frames(&all)) |shown| for ([_]bool{ false, true }) |night| {
        const face = shown.face;
        if (face.back and !night) continue;
        const middle = face.mid[0];
        var buf: [max_sprites]Placed = undefined;
        const placed = buf[0..place(face, shown.body, night, 2, &buf)];
        var sides = [2]usize{ 0, 0 };
        for (placed) |px| {
            try t.expectEqual(face.back, px.over);
            sides[@intFromBool(@as(f32, @floatFromInt(px.at[0])) > middle)] += 1;
        }
        try t.expect(sides[1] > 0);
        if (face.anchor == .front) try t.expect(sides[0] > 0);
    };
}

test "the glows of every frame fit his share, no px placed twice, none under the body" {
    const t = std.testing;
    var all: [3 * 4 * 10]Shown = undefined;
    var most: usize = 0;
    for (shown_frames(&all)) |shown| for ([_]bool{ false, true }) |night| {
        for (0..far_ring.pulse.len) |step| {
            var buf: [max_sprites]Placed = undefined;
            const n = place(shown.face, shown.body, night, step, &buf);
            most = @max(most, n);
            for (buf[0..n], 0..) |placed, i| {
                try t.expect(placed.over or !inked(shown.body, placed.at));
                for (buf[0..i]) |other| try t.expect(!std.meta.eql(placed.at, other.at));
            }
        }
    };
    errdefer std.debug.print("red eyes: most {d}\n", .{most});
    try t.expect(most > 0 and most <= max_sprites);
}

test "the pulse steps every 100 ms through its four strengths" {
    try std.testing.expectEqual(@as(usize, 0), pulse_step(0));
    try std.testing.expectEqual(
        @as(usize, 1),
        pulse_step(layout.ticks_per_second / 10),
    );
    try std.testing.expectEqual(
        @as(usize, 0),
        pulse_step(4 * layout.ticks_per_second / 10),
    );
}
