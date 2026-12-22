//! the vampire's face as take c drew it, unlit; red_eyes: a faint glow by day, a far ring at night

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
const bite = @import("vampire/bite.zig");
const drain = @import("vampire/drain.zig");

// its share of the dynamic sprites (a test walks every frame, pulse and facing)
pub const max_sprites = 112;
// the glows sit behind the head (only what passes its outline shows), the face over it
const glow_behind: f32 = -0.01;
const face_over: f32 = 0.01;

// offset from the face's anchor (its mid rounded down)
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

// the face box take c drew (agent/workfiles/art/vampire/face_*.txt, as the sheet has it) from the
// eye, facing down the left one: all of it drawn unlit, so the night light cannot black out the
// pale face (take c drew the vampire in its own colors at any hour); none from behind or in a flash
const Box = struct { from: [2]i8, size: [2]u8 };
const face_box = std.enums.EnumArray(Anchor, Box).init(.{
    .front = .{ .from = .{ -3, -1 }, .size = .{ 10, 4 } },
    .side = .{ .from = .{ -4, -1 }, .size = .{ 6, 5 } },
});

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
// flat red one passing each cheek by a px
const faint_glow = std.enums.EnumArray(Anchor, []const Dot).init(.{
    .front = dots(.{ .center = .{ 0.5, 0 }, .squash = 2, .red = 6.6, .wine = 6.6 }),
    .side = dots(.{ .center = .{ 0, 0 }, .red = 2.5, .wine = 2.9 }),
});

// the far ring at night, as picked (page vamp-wolf-2 take c, 2026-12-04; its mockup code
// vw2.zig, `far`): a soft band 5 to 9 px out around a point 2 px behind the eye and 1 px under
// it (facing down or up under the eyes' middle), rows 1.1 times as far, red out to 7 px, wine
// past it; ordered dither from 0.5 + 0.4 * pulse at its inner edge down to none at the rim, in
// take c's phase, the pulse stepping every 100 ms
const far_ring = struct {
    const from = 5.0;
    const to = 9.0;
    const red = 7.0;
    const squash = 1.1;
    const pulse = [_]f32{ 0.3, 0.5, 0.7, 0.5 };
    const pulse_ticks = layout.ticks_per_second / 10;
    const reach: i32 = @intFromFloat(to);
    const from_eye = std.enums.EnumArray(Anchor, [2]f32).init(.{
        .front = .{ 0, 1 },
        .side = .{ -2, 1 },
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

fn anchor_of(face: art_form_vampire.Face) Anchor {
    return if (face.mid[0] == @floor(face.mid[0])) .side else .front;
}

fn glows(skilltree: *const Skilltree) bool {
    return skilltree.level(.eyes) >= 1;
}

// mirrored with the body, unlit
fn dot(
    body: layout.Sprite,
    at: [2]i32,
    color: palette.Color,
) layout.Sprite {
    const body_cell: layout.Cell = @bitCast(body.cell);
    const width: i32 = art_form_vampire.cell_px[0];
    const x: f32 = @floatFromInt(if (body_cell.flip) width - 1 - at[0] else at[0]);
    const y: f32 = @floatFromInt(at[1]);
    const sheet_cell = game_fx_particle.shape_cell(.dot, color, false);
    const origin = game_fx_particle.origin;
    const sprite =
        cell.sprite(body.x + x - origin[0], body.y + y - origin[1], sheet_cell, 1, 1);
    return cell.unlit(sprite);
}

// in unmirrored cell px
fn body_px(cell_bits: u32, at: [2]i32) ?palette.Color {
    const sheet_cell: layout.Cell = @bitCast(cell_bits);
    const size = art_form_vampire.cell_px;
    const outside = at[0] < 0 or at[1] < 0 or at[0] >= size[0] or at[1] >= size[1];
    if (outside) return null;
    const x = @as(usize, sheet_cell.tx) * layout.tile_px + @as(usize, @intCast(at[0]));
    const y = @as(usize, sheet_cell.ty) * layout.tile_px + @as(usize, @intCast(at[1]));
    const index = base_sheet.pixel(x, y);
    return if (index == 0) null else @fromBackingInt(@intCast(index));
}

// a glow behind the body would not show there
fn covered(cell_bits: u32, at: [2]i32) bool {
    return body_px(cell_bits, at) != null;
}

// one glow or face pixel in unmirrored cell px; the face draws over the body, glows behind it
// (facing up the ring over it: the head's back faces the view, the user 2026-12-07)
const Placed = struct { at: [2]i32, color: palette.Color, over: bool = false };

// the glows outside the body (with red_eyes: the faint one by day, the far ring at night), then
// the face box over it, in `out`; returns how many there are, more than `out` holds only past
// `max_sprites`
fn place(
    face: art_form_vampire.Face,
    cell_bits: u32,
    glowing: bool,
    night: bool,
    step: usize,
    out: []Placed,
) usize {
    var n: usize = 0;
    const anchor = anchor_of(face);
    if (glowing and !night) {
        const eye = [2]i32{ @intFromFloat(@floor(face.mid[0])), @intFromFloat(face.mid[1]) };
        for (faint_glow.get(anchor)) |glow_dot| {
            const at = [2]i32{ eye[0] + glow_dot.dx, eye[1] + glow_dot.dy };
            if (covered(cell_bits, at)) continue;
            n = put(out, n, .{ .at = at, .color = glow_dot.color });
        }
    }
    if (glowing and night) {
        const offset = far_ring.from_eye.get(anchor);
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
                if (covered(cell_bits, at) and !face.back) continue;
                n = put(out, n, .{ .at = at, .color = color, .over = face.back });
            }
        }
    }
    if (face.eye_count == 0) return n;
    const box = face_box.get(anchor);
    const eye = face.eyes[0];
    for (0..box.size[1]) |y| for (0..box.size[0]) |x| {
        const at = [2]i32{
            @as(i32, eye[0]) + box.from[0] + @as(i32, @intCast(x)),
            @as(i32, eye[1]) + box.from[1] + @as(i32, @intCast(y)),
        };
        const color = body_px(cell_bits, at) orelse continue;
        n = put(out, n, .{ .at = at, .color = color, .over = true });
    };
    return n;
}

fn put(out: []Placed, n: usize, placed: Placed) usize {
    if (n < out.len) out[n] = placed;
    return n + 1;
}

pub fn add(
    sorted: *Sorted,
    game: *const Game,
    _: f32,
    body: layout.Sprite,
    feet_key: f32,
) void {
    // gone into bats or the ground he wears no shield, face or glow, only what he left flies on
    if (game.player.form != .vampire) return;
    if (game.player.niche.gone) return vampire_talons.add(sorted, game, feet_key);
    blood_shield.add(sorted, &game.player, game.tick, body, feet_key);
    vampire_talons.add(sorted, game, feet_key);
    bite.add(sorted, game, body, feet_key);
    drain.add(sorted, game, body, feet_key);
    const face = art_form_vampire.face_of(body.cell) orelse return;
    const night = lighting.is_night(game.hour());
    var buf: [max_sprites]Placed = undefined;
    const n = place(face, body.cell, glows(&game.skilltree), night, pulse_step(game.tick), &buf);
    for (buf[0..@min(n, buf.len)]) |placed| {
        const key = feet_key + if (placed.over) face_over else glow_behind;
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

test "every form, node and hour: the face on any vampire, its glows with red_eyes" {
    const t = std.testing;
    var game = Game.init();
    game.player.form = .vampire;
    const body = player_look.drawn(&game.player, player_look.sprite_at(&game.player, 0));
    var buf: [max_sprites]Placed = undefined;
    const face_px = place(art_form_vampire.face_of(body.cell).?, body.cell, false, false, 0, &buf);
    for (std.enums.values(fight_form.Id)) |form| {
        for ([_]bool{ false, true }) |owned| {
            var counts: [2]usize = undefined;
            for ([_]f32{ 12, 23 }, &counts) |hour, *count| {
                game.player.form = form;
                game.skilltree.owned.setPresent(.red_eyes, owned);
                game.set_hour(hour);
                var buffers: Sorted.Buffers(max_sprites, 0) = .{};
                var sorted = buffers.sorted();
                const figure = player_look.sprite_at(&game.player, 0);
                add(&sorted, &game, 0, player_look.drawn(&game.player, figure), 0);
                count.* = count_unlit(&sorted);
            }
            if (form != .vampire) {
                try t.expectEqual([2]usize{ 0, 0 }, counts);
            } else if (!owned) {
                try t.expectEqual([2]usize{ face_px, face_px }, counts);
            } else {
                try t.expect(counts[0] > face_px + 2 and counts[1] > counts[0]);
            }
        }
    }
}

test "a face dot lands on its pixel, mirrored with the body facing left" {
    const t = std.testing;
    const face = art_form_vampire.face_of(cell.at(64, 136)).?;
    const eye = face.eyes[0];
    const right = cell.sprite(100, 200, cell.at(64, 136), 2, 3);
    var flipped: layout.Cell = @bitCast(cell.at(64, 136));
    flipped.flip = true;
    const left = cell.sprite(100, 200, @bitCast(flipped), 2, 3);
    const origin = game_fx_particle.origin;
    const at_right = dot(right, .{ eye[0], eye[1] }, .red);
    const at_left = dot(left, .{ eye[0], eye[1] }, .red);
    try t.expectEqual(right.x + @as(f32, @floatFromInt(eye[0])), at_right.x + origin[0]);
    const width: f32 = @floatFromInt(art_form_vampire.cell_px[0]);
    try t.expectEqual(left.x + width - 1 - @as(f32, @floatFromInt(eye[0])), at_left.x + origin[0]);
    try t.expectEqual(right.y + @as(f32, @floatFromInt(eye[1])), at_right.y + origin[1]);
}

test "a dot cell's pixel is its color, for every color a face or glow draws" {
    const origin = game_fx_particle.origin;
    for ([_]palette.Color{ .ink, .wine, .navy, .red, .pink, .sky, .snow }) |color| {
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

test "the anchors: half a px between the eyes facing down or up, on the eye sideways" {
    for (0..3 * 32) |tx| {
        const sheet_cell = cell.at(@intCast(tx), 136);
        const face = art_form_vampire.face_of(sheet_cell) orelse continue;
        const right = tx >= 64;
        try std.testing.expectEqual(right, anchor_of(face) == .side);
    }
}

// every look cell of the band (facing down, up and sideways; idle, walk, hurt and its flash)
fn look_cell(tx: usize, flip: bool) ?struct { bits: u32, face: art_form_vampire.Face } {
    var sheet_cell: layout.Cell = @bitCast(cell.at(@intCast(tx), 136));
    sheet_cell.flip = flip;
    const face = art_form_vampire.face_of(@bitCast(sheet_cell)) orelse return null;
    return .{ .bits = @bitCast(sheet_cell), .face = face };
}

// take c's face box (review 2026-12-04-vamp-wolf-2, eyes night c, frame 0, measured px by px),
// facing down its eye seen from the front; . is the 3d head's own pixel
const take_c = std.enums.EnumArray(Anchor, []const []const u8).init(.{
    .front = &.{ "..kk..kk..", "..ri..ir..", "..y....y..", "....ww...." },
    .side = &.{ "nnnnkr", "nnyrik", "nnyyWk", "nnyWkw", "yyWWk." },
});

fn take_c_color(glyph: u8) ?palette.Color {
    return switch (glyph) {
        'k' => .ink,
        'w' => .wine,
        'n' => .navy,
        'r' => .red,
        'i' => .pink,
        'y' => .sky,
        'W' => .snow,
        else => null,
    };
}

test "every look frame's face is take c's box, unlit, at its eye; none from behind or flashed" {
    const t = std.testing;
    var frames: usize = 0;
    var faces: usize = 0;
    for (0..3 * 32) |tx| for ([_]bool{ false, true }) |flip| for ([_]bool{ false, true }) |night| {
        const look = look_cell(tx, flip) orelse continue;
        frames += 1;
        var buf: [max_sprites]Placed = undefined;
        const n = place(look.face, look.bits, true, night, 1, &buf);
        var over: usize = 0;
        for (buf[0..n]) |placed| over += @intFromBool(placed.over);
        if (look.face.eye_count == 0) {
            const glowless = place(look.face, look.bits, false, night, 1, &buf);
            try t.expectEqual(@as(usize, 0), glowless);
            continue;
        }
        faces += 1;
        const anchor = anchor_of(look.face);
        const box = face_box.get(anchor);
        const grid = take_c.get(anchor);
        try t.expectEqual(box.size, [2]u8{ @intCast(grid[0].len), @intCast(grid.len) });
        const eye = look.face.eyes[0];
        const face = buf[n - over .. n];
        var at_box: usize = 0;
        for (grid, 0..) |row, y| for (row, 0..) |glyph, x| {
            const at = [2]i32{
                @as(i32, eye[0]) + box.from[0] + @as(i32, @intCast(x)),
                @as(i32, eye[1]) + box.from[1] + @as(i32, @intCast(y)),
            };
            const want = take_c_color(glyph) orelse body_px(look.bits, at) orelse continue;
            try t.expect(face[at_box].over);
            try t.expectEqual(at, face[at_box].at);
            try t.expectEqual(want, face[at_box].color);
            at_box += 1;
        };
        try t.expectEqual(over, at_box);
    };
    try t.expectEqual(@as(usize, 2 * 2 * 3 * 10), frames);
    try t.expectEqual(@as(usize, 2 * 2 * 2 * 9), faces);
}

// take c's far glow as its mockup drew it (vw2.zig `far`: f64 on its canvas, the eye at 33, 34,
// the dither by canvas px): the px it put at that offset from the eye, red or wine
fn take_c_ring(off: [2]i32, pulse: f64) ?palette.Color {
    const eye = [2]i32{ 33, 34 };
    const x: f64 = @floatFromInt(eye[0] + off[0]);
    const y: f64 = @floatFromInt(eye[1] + off[1]);
    const center_x: f64 = @floatFromInt(eye[0] - 2);
    const center_y: f64 = @floatFromInt(eye[1] + 1);
    const distance = std.math.hypot(x - center_x, (y - center_y) * 1.1);
    if (distance < 5 or distance > 9) return null;
    const keep = (0.5 + pulse * 0.4) * (1 - (distance - 5) / 4.0);
    const rank = dither.bayer4(@intFromFloat(@mod(x, 4)), @intFromFloat(@mod(y, 4)));
    if (@as(f64, @floatFromInt(rank)) >= keep * 16) return null;
    return if (distance > 7) .wine else .red;
}

test "the ring is take c's px for px sideways, on the head facing down or up, every frame" {
    const t = std.testing;
    const pulses = [_]f64{ 0.3, 0.5, 0.7, 0.5 };
    var frames: usize = 0;
    for (0..3 * 32) |tx| for ([_]bool{ false, true }) |flip| {
        const look = look_cell(tx, flip) orelse continue;
        frames += 1;
        const mid = look.face.mid;
        const eye = [2]i32{ @intFromFloat(@floor(mid[0])), @intFromFloat(mid[1]) };
        try t.expect(covered(look.bits, .{ eye[0], eye[1] + 1 }));
        for (pulses, 0..) |pulse, step| {
            var buf: [max_sprites]Placed = undefined;
            const n = place(look.face, look.bits, true, true, step, &buf);
            var rings: usize = 0;
            var sides = [2]bool{ false, false };
            for (buf[0..n]) |placed| if (!placed.over or look.face.back) {
                rings += 1;
                sides[@intFromBool(placed.at[0] > eye[0])] = true;
                if (anchor_of(look.face) == .front) continue;
                const off = [2]i32{ placed.at[0] - eye[0], placed.at[1] - eye[1] };
                try t.expectEqual(take_c_ring(off, pulse), placed.color);
            };
            try t.expect(sides[0] and sides[1]);
            if (anchor_of(look.face) == .front) continue;
            var want: usize = 0;
            var dy: i32 = -12;
            while (dy <= 12) : (dy += 1) {
                var dx: i32 = -12;
                while (dx <= 12) : (dx += 1) {
                    if (take_c_ring(.{ dx, dy }, pulse) == null) continue;
                    want += @intFromBool(!covered(look.bits, .{ eye[0] + dx, eye[1] + dy }));
                }
            }
            try t.expectEqual(want, rings);
        }
    };
    try t.expectEqual(@as(usize, 2 * 3 * 10), frames);
}

test "by day the faint glow alone, at night the far ring alone (take c), no px placed twice" {
    const t = std.testing;
    for (0..3 * 32) |tx| {
        const look = look_cell(tx, false) orelse continue;
        for ([_]bool{ false, true }) |night| {
            var buf: [max_sprites]Placed = undefined;
            const n = place(look.face, look.bits, true, night, 2, &buf);
            var reds: usize = 0;
            var glow_px: usize = 0;
            for (buf[0..n], 0..) |placed, index| {
                const want_over = covered(look.bits, placed.at) or (look.face.back and night);
                try t.expectEqual(placed.over, want_over);
                for (buf[0..index]) |other| {
                    try t.expect(placed.at[0] != other.at[0] or placed.at[1] != other.at[1]);
                }
                if (placed.over and !look.face.back) continue;
                glow_px += 1;
                reds += @intFromBool(placed.color == .red);
            }
            // the ring reaches 5 px out at least; the faint glow sits within 7 px of the eye
            const near = faint_glow.get(anchor_of(look.face)).len;
            if (night) try t.expect(glow_px > 0 and reds > 0) else try t.expect(glow_px <= near);
        }
    }
    try t.expect(face_over > 0 and glow_behind < 0);
}

test "the face and glow sprites on every look frame, hour, facing and pulse fit its share" {
    var most: usize = 0;
    for (0..3 * 32) |tx| for ([_]bool{ false, true }) |flip| {
        const look = look_cell(tx, flip) orelse continue;
        for ([_]bool{ false, true }) |night| for (far_ring.pulse, 0..) |_, step| {
            var buf: [max_sprites]Placed = undefined;
            most = @max(most, place(look.face, look.bits, true, night, step, &buf));
        };
    };
    try std.testing.expect(most > 0 and most <= max_sprites);
}

test "facing up the ring shows whole over the hood, at night only" {
    const t = std.testing;
    var ups: usize = 0;
    for (0..3 * 32) |tx| {
        const look = look_cell(tx, false) orelse continue;
        if (!look.face.back) continue;
        ups += 1;
        var buf: [max_sprites]Placed = undefined;
        const n = place(look.face, look.bits, true, true, 2, &buf);
        var hidden: usize = 0;
        for (buf[0..n]) |placed| hidden += @intFromBool(!placed.over);
        try t.expect(n > 0 and hidden == 0);
    }
    try t.expect(ups > 0);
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
