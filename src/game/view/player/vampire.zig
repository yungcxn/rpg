//! the vampire's face as take c drew it, unlit; red_eyes: a faint glow by day, a far ring at night

const std = @import("std");
const palette = @import("palette");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const overworld = @import("../../world/overworld.zig");
const lighting = @import("../../world/lighting.zig");
const particles = @import("../../fx/particles.zig");
const Sorted = @import("../Sorted.zig");
const art_sheet = @import("../../art/base/sheet.zig");
const art_vampire = @import("../../art/forms/vampire.zig");
const engine = @import("engine");
const Form = @import("../../player/Form.zig");
const player_look = @import("../../player/look.zig");

// its share of the dynamic sprites (a test walks every frame, pulse and facing)
pub const max_sprites = 112;
// the glows sit behind the head (only what passes its outline shows), the face over it
const glow_behind: f32 = -0.01;
const face_over: f32 = 0.01;

// one glow pixel: its offset from the face's anchor (its mid rounded down) and its color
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
const Kind = enum { front, side };

// the face box take c drew (agent/workfiles/art/vampire/face_*.txt, as the sheet has it) from the
// eye,
// facing down the left one: all of it drawn unlit, so the night light cannot black out the pale
// face (take c drew the vampire in its own colors at any hour); none from behind or in a flash
const Box = struct { from: [2]i8, size: [2]u8 };
const face_box = std.enums.EnumArray(Kind, Box).init(.{
    .front = .{ .from = .{ -3, -1 }, .size = .{ 10, 4 } },
    .side = .{ .from = .{ -4, -1 }, .size = .{ 6, 5 } },
});

fn dots(comptime g: Glow) []const Dot {
    @setEvalBranchQuota(20_000);
    const reach: i8 = @intFromFloat(@ceil(g.wine) + 1);
    var out: []const Dot = &.{};
    var dy: i8 = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx: i8 = -reach;
        while (dx <= reach) : (dx += 1) {
            const x = @as(f32, @floatFromInt(dx)) - g.center[0];
            const y = (@as(f32, @floatFromInt(dy)) - g.center[1]) * g.squash;
            const d = @sqrt(x * x + y * y);
            if (d >= g.wine) continue;
            const color: palette.Color = if (d < g.red) .red else .wine;
            out = out ++ &[_]Dot{.{ .dx = dx, .dy = dy, .color = color }};
        }
    }
    return out;
}

// the faint glow by day (at night the far ring alone, as take c): round the eye sideways (page
// vamp-wolf-2 take a: a red px over the front of the face, a wine one below), facing down a
// flat red one passing each cheek by a px
const faint = std.enums.EnumArray(Kind, []const Dot).init(.{
    .front = dots(.{ .center = .{ 0.5, 0 }, .squash = 2, .red = 6.6, .wine = 6.6 }),
    .side = dots(.{ .center = .{ 0, 0 }, .red = 2.5, .wine = 2.9 }),
});

// the far ring at night, as picked (page vamp-wolf-2 take c, 2026-12-04; its mockup code
// vw2.zig, `far`): a soft band 5 to 9 px out around a point 2 px behind the eye and 1 px under
// it (facing down or up under the eyes' middle), rows 1.1 times as far, red out to 7 px, wine
// past it; ordered dither from 0.5 + 0.4 * pulse at its inner edge down to none at the rim, in
// take c's phase, the pulse stepping every 100 ms
const ring = struct {
    const from = 5.0;
    const to = 9.0;
    const red = 7.0;
    const squash = 1.1;
    const pulse = [_]f32{ 0.3, 0.5, 0.7, 0.5 };
    const pulse_ticks = engine.layout.ticks_per_second / 10;
    const bayer = [4][4]u8{
        .{ 0, 8, 2, 10 },
        .{ 12, 4, 14, 6 },
        .{ 3, 11, 1, 9 },
        .{ 15, 7, 13, 5 },
    };
    const reach: i32 = @intFromFloat(to);
    const from_eye = std.enums.EnumArray(Kind, [2]f32).init(.{
        .front = .{ 0, 1 },
        .side = .{ -2, 1 },
    });
    // take c's center px on its canvas (its eye at 33, 34): the dither's phase
    const phase = [2]i32{ 31, 35 };

    // the ring's pixel at that offset from its center's px, if the dither keeps it
    fn at(px: [2]i32, center_frac: [2]f32, step: usize) ?palette.Color {
        const x = @as(f32, @floatFromInt(px[0])) - center_frac[0];
        const y = (@as(f32, @floatFromInt(px[1])) - center_frac[1]) * squash;
        const d = @sqrt(x * x + y * y);
        if (d < from or d > to) return null;
        const keep = (0.5 + pulse[step] * 0.4) * (1 - (d - from) / (to - from));
        const cell = [2]i32{ @mod(px[0] + phase[0], 4), @mod(px[1] + phase[1], 4) };
        const rank = bayer[@intCast(cell[1])][@intCast(cell[0])];
        if (@as(f32, @floatFromInt(rank)) >= keep * 16) return null;
        return if (d > red) .wine else .red;
    }
};

fn pulse_step(tick: u32) usize {
    return tick / ring.pulse_ticks % ring.pulse.len;
}

fn kind_of(face: art_vampire.Face) Kind {
    return if (face.mid[0] == @floor(face.mid[0])) .side else .front;
}

fn glows(game: *const Game) bool {
    return game.skilltree.level(.eyes) >= 1;
}

// a 1 px dot at a px of the body's cell (mirrored with the body), unlit
fn dot(body: engine.layout.Sprite, at: [2]i32, color: palette.Color) engine.layout.Sprite {
    const c: engine.layout.Cell = @bitCast(body.cell);
    const w: i32 = art_vampire.cell_px[0];
    const x: f32 = @floatFromInt(if (c.flip) w - 1 - at[0] else at[0]);
    const y: f32 = @floatFromInt(at[1]);
    const cell = particles.shape_cell(.dot, color, false);
    const o = particles.origin;
    return engine.cell.unlit(engine.cell.sprite(body.x + x - o[0], body.y + y - o[1], cell, 1, 1));
}

// the body's own pixel there in unmirrored cell px; null where it has none
fn body_px(cell_bits: u32, at: [2]i32) ?palette.Color {
    const c: engine.layout.Cell = @bitCast(cell_bits);
    const size = art_vampire.cell_px;
    if (at[0] < 0 or at[1] < 0 or at[0] >= size[0] or at[1] >= size[1]) return null;
    const x = @as(usize, c.tx) * engine.layout.tile_px + @as(usize, @intCast(at[0]));
    const y = @as(usize, c.ty) * engine.layout.tile_px + @as(usize, @intCast(at[1]));
    const index = art_sheet.pixel(x, y);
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
    face: art_vampire.Face,
    cell_bits: u32,
    glowing: bool,
    night: bool,
    step: usize,
    out: []Placed,
) usize {
    var n: usize = 0;
    const kind = kind_of(face);
    if (glowing and !night) {
        const eye = [2]i32{ @intFromFloat(@floor(face.mid[0])), @intFromFloat(face.mid[1]) };
        for (faint.get(kind)) |d| {
            const at = [2]i32{ eye[0] + d.dx, eye[1] + d.dy };
            if (covered(cell_bits, at)) continue;
            n = put(out, n, .{ .at = at, .color = d.color });
        }
    }
    if (glowing and night) {
        const off = ring.from_eye.get(kind);
        const center = [2]f32{ face.mid[0] + off[0], face.mid[1] + off[1] };
        const whole = [2]f32{ @floor(center[0]), @floor(center[1]) };
        const head = [2]i32{ @intFromFloat(whole[0]), @intFromFloat(whole[1]) };
        const frac = [2]f32{ center[0] - whole[0], center[1] - whole[1] };
        var dy: i32 = -ring.reach;
        while (dy <= ring.reach) : (dy += 1) {
            var dx: i32 = -ring.reach;
            while (dx <= ring.reach) : (dx += 1) {
                const color = ring.at(.{ dx, dy }, frac, step) orelse continue;
                const at = [2]i32{ head[0] + dx, head[1] + dy };
                if (covered(cell_bits, at) and !face.back) continue;
                n = put(out, n, .{ .at = at, .color = color, .over = face.back });
            }
        }
    }
    if (face.eye_count == 0) return n;
    const box = face_box.get(kind);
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

fn put(out: []Placed, n: usize, p: Placed) usize {
    if (n < out.len) out[n] = p;
    return n + 1;
}

pub fn add(sorted: *Sorted, game: *const Game, body: engine.layout.Sprite, feet_key: f32) void {
    if (game.player.form != .vampire) return;
    const face = art_vampire.face_of(body.cell) orelse return;
    const night = lighting.is_night(game.hour());
    var buf: [max_sprites]Placed = undefined;
    const n = place(face, body.cell, glows(game), night, pulse_step(game.tick), &buf);
    for (buf[0..@min(n, buf.len)]) |p| {
        const key = feet_key + if (p.over) face_over else glow_behind;
        sorted.add_keyed(dot(body, p.at, p.color), key);
    }
}

fn count_unlit(sorted: *const Sorted) usize {
    var n: usize = 0;
    for (sorted.items[0..sorted.n]) |k| n += @intFromBool(
        @as(engine.layout.Size, @bitCast(k.s.size)).unlit,
    );
    return n;
}

test "every form, node and hour: the face on any vampire, its glows with red_eyes" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    g.player.form = .vampire;
    const body = player_look.drawn(&g.player, player_look.sprite_at(&g.player, 0));
    var buf: [max_sprites]Placed = undefined;
    const face_px = place(art_vampire.face_of(body.cell).?, body.cell, false, false, 0, &buf);
    for (std.enums.values(Form.FormId)) |form| {
        for ([_]bool{ false, true }) |owned| {
            var counts: [2]usize = undefined;
            for ([_]f32{ 12, 23 }, &counts) |hour, *n| {
                g.player.form = form;
                g.skilltree.owned.setPresent(.red_eyes, owned);
                g.set_hour(hour);
                var sorted: Sorted = .{};
                add(
                    &sorted,
                    &g,
                    player_look.drawn(&g.player, player_look.sprite_at(&g.player, 0)),
                    0,
                );
                n.* = count_unlit(&sorted);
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
    const face = art_vampire.face_of(engine.cell.at(64, 136)).?;
    const e = face.eyes[0];
    const right = engine.cell.sprite(100, 200, engine.cell.at(64, 136), 2, 3);
    var flipped: engine.layout.Cell = @bitCast(engine.cell.at(64, 136));
    flipped.flip = true;
    const left = engine.cell.sprite(100, 200, @bitCast(flipped), 2, 3);
    const o = particles.origin;
    const at_right = dot(right, .{ e[0], e[1] }, .red);
    const at_left = dot(left, .{ e[0], e[1] }, .red);
    try t.expectEqual(right.x + @as(f32, @floatFromInt(e[0])), at_right.x + o[0]);
    const w: f32 = @floatFromInt(art_vampire.cell_px[0]);
    try t.expectEqual(left.x + w - 1 - @as(f32, @floatFromInt(e[0])), at_left.x + o[0]);
    try t.expectEqual(right.y + @as(f32, @floatFromInt(e[1])), at_right.y + o[1]);
}

test "a dot cell's pixel is its color, for every color a face or glow draws" {
    const o = particles.origin;
    for ([_]palette.Color{ .ink, .wine, .navy, .red, .pink, .sky, .snow }) |color| {
        const c: engine.layout.Cell = @bitCast(particles.shape_cell(.dot, color, false));
        const x = @as(usize, c.tx) * engine.layout.tile_px + @as(usize, @intFromFloat(o[0]));
        const y = @as(usize, c.ty) * engine.layout.tile_px + @as(usize, @intFromFloat(o[1]));
        try std.testing.expectEqual(@as(u8, @backingInt(color)), art_sheet.pixel(x, y));
    }
}

test "the anchors: half a px between the eyes facing down or up, on the eye sideways" {
    for (0..3 * 32) |tx| {
        const cell = engine.cell.at(@intCast(tx), 136);
        const face = art_vampire.face_of(cell) orelse continue;
        const right = tx >= 64;
        try std.testing.expectEqual(right, kind_of(face) == .side);
    }
}

// every look cell of the band (facing down, up and sideways; idle, walk, hurt and its flash)
fn look_cell(tx: usize, flip: bool) ?struct { bits: u32, face: art_vampire.Face } {
    var c: engine.layout.Cell = @bitCast(engine.cell.at(@intCast(tx), 136));
    c.flip = flip;
    const face = art_vampire.face_of(@bitCast(c)) orelse return null;
    return .{ .bits = @bitCast(c), .face = face };
}

// take c's face box (review 2026-12-04-vamp-wolf-2, eyes night c, frame 0, measured px by px),
// facing down its eye seen from the front; . is the 3d head's own pixel
const take_c = std.enums.EnumArray(Kind, []const []const u8).init(.{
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
        for (buf[0..n]) |p| over += @intFromBool(p.over);
        if (look.face.eye_count == 0) {
            const glowless = place(look.face, look.bits, false, night, 1, &buf);
            try t.expectEqual(@as(usize, 0), glowless);
            continue;
        }
        faces += 1;
        const kind = kind_of(look.face);
        const box = face_box.get(kind);
        const grid = take_c.get(kind);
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
    const bayer = [4][4]u8{
        .{ 0, 8, 2, 10 },
        .{ 12, 4, 14, 6 },
        .{ 3, 11, 1, 9 },
        .{ 15, 7, 13, 5 },
    };
    const eye = [2]i32{ 33, 34 };
    const x: f64 = @floatFromInt(eye[0] + off[0]);
    const y: f64 = @floatFromInt(eye[1] + off[1]);
    const hx: f64 = @floatFromInt(eye[0] - 2);
    const hy: f64 = @floatFromInt(eye[1] + 1);
    const d = std.math.hypot(x - hx, (y - hy) * 1.1);
    if (d < 5 or d > 9) return null;
    const k = (0.5 + pulse * 0.4) * (1 - (d - 5) / 4.0);
    const rank = bayer[@intFromFloat(@mod(y, 4))][@intFromFloat(@mod(x, 4))];
    if (@as(f64, @floatFromInt(rank)) >= k * 16) return null;
    return if (d > 7) .wine else .red;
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
            for (buf[0..n]) |p| if (!p.over or look.face.back) {
                rings += 1;
                sides[@intFromBool(p.at[0] > eye[0])] = true;
                if (kind_of(look.face) == .front) continue;
                const off = [2]i32{ p.at[0] - eye[0], p.at[1] - eye[1] };
                try t.expectEqual(take_c_ring(off, pulse), p.color);
            };
            try t.expect(sides[0] and sides[1]);
            if (kind_of(look.face) == .front) continue;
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
            for (buf[0..n], 0..) |p, i| {
                try t.expectEqual(p.over, covered(look.bits, p.at) or (look.face.back and night));
                for (buf[0..i]) |q| try t.expect(p.at[0] != q.at[0] or p.at[1] != q.at[1]);
                if (p.over and !look.face.back) continue;
                glow_px += 1;
                reds += @intFromBool(p.color == .red);
            }
            // the ring reaches 5 px out at least; the faint glow sits within 7 px of the eye
            const near = faint.get(kind_of(look.face)).len;
            if (night) try t.expect(glow_px > 0 and reds > 0) else try t.expect(glow_px <= near);
        }
    }
    try t.expect(face_over > 0 and glow_behind < 0);
}

test "the face and glow sprites on every look frame, hour, facing and pulse fit its share" {
    var most: usize = 0;
    for (0..3 * 32) |tx| for ([_]bool{ false, true }) |flip| {
        const look = look_cell(tx, flip) orelse continue;
        for ([_]bool{ false, true }) |night| for (ring.pulse, 0..) |_, step| {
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
        for (buf[0..n]) |p| hidden += @intFromBool(!p.over);
        try t.expect(n > 0 and hidden == 0);
    }
    try t.expect(ups > 0);
}

test "the pulse steps every 100 ms through its four strengths" {
    try std.testing.expectEqual(@as(usize, 0), pulse_step(0));
    try std.testing.expectEqual(@as(usize, 1), pulse_step(engine.layout.ticks_per_second / 10));
    try std.testing.expectEqual(@as(usize, 0), pulse_step(4 * engine.layout.ticks_per_second / 10));
}
