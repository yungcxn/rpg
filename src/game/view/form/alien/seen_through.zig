//! the Lure alone is seen through what stands before him: it goes dark there, his line and eyes lit

const std = @import("std");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fixed = @import("engine:fixed.zig");
const body_runs = @import("engine:sheet/body_runs.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const base_sheet = @import("../../../art/base/sheet.zig");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const Mask = @import("../../../art/form/alien/Mask.zig");
const lighting = @import("../../../world/lighting.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const player_look = @import("../../../player/look.zig");
const view_form_alien_lure = @import("lure.zig");
const blink = @import("../../blink.zig");

/// runs of the line and the dark in it, past them it ends
pub const max_sprites = 800;
/// px off a foe's feet its own sprite stands at most, across and down
const foe_px = [2]f32{ 18, 6 };
/// px of him under something before it counts: a tuft at his feet hides nothing
const least_hidden = 40;

/// over the world's `n` sprites in `out` what of him they hide; gives how many it added
pub fn add(
    out: []layout.Sprite,
    n: usize,
    game: *const Game,
    look: GameView,
    cam: [2]f32,
) usize {
    const player = &game.player;
    if (player.drawn_id() != .alien or player.alien.held.set != .lure) return 0;
    if (player_form_alien_change.hidden(player) or blink.off(game)) return 0;
    const figure = player_look.sprite_at(player, look.draw_t);
    const body = layout.body_of(player_look.drawn(player, figure)) orelse return 0;
    const own = last_of(out[0..n], body) orelse return 0;
    const shown = player_form_alien.shown(player);
    const frame = shown.frame();
    const at = stored.stand(figure);
    const place: Place = .{
        .foot = .{
            @intFromFloat(@round(at[0])),
            @as(i32, @intFromFloat(@round(at[1]))) - frame.lift,
        },
        .flip = player.dir == .left,
    };
    // both set in place: their rows are clean before a px is asked
    var him: Mask = undefined;
    him.begin();
    view_form_alien_lure.take_him(&him, &game.runs.lure, shown);
    var over: Over = undefined;
    over.begin(place, &him, &game.mobs, cull.bottom(out[own]));
    for (out[own + 1 .. n]) |sprite| if (!is_lid(sprite, shown)) over.take(sprite);
    if (!over.any) return 0;
    const top: usize = @intCast(him.box[1]);
    const rows = over.rows[top..@intCast(him.box[3])];
    var hidden: u32 = 0;
    for (rows) |*row| hidden += @popCount(row.his & row.covered);
    if (hidden < least_hidden) return 0;

    const line: palette.Color = if (lighting.night_share(game.hour()) > 0.5) .sky else .snow;
    var layer: Layer = undefined;
    layer.begin(cam);
    const pen: Lines = .{ .pen = layer.pen(), .place = place };
    for (rows, top..) |*row, y| {
        const edge = Mask.edge(&him.his, y) & row.covered;
        const dark = row.his & row.dark & ~edge;
        pen.row(dark & ~row.light, y, .ink);
        pen.row(dark & row.light, y, .navy);
        pen.row(edge, y, line);
    }
    for (eyes(shown)) |eye| if (eye) |spot| {
        const slit = Mask.bit(@intCast(spot[0])) | Mask.bit(@intCast(spot[0] + 1));
        pen.row(slit & over.rows[spot[1]].covered, spot[1], line);
    };
    var items: [max_sprites]Sorted.Keyed = undefined;
    var ground: [0]layout.Sprite = .{};
    var sorted: Sorted = .{ .items = &items, .ground = &ground };
    layer.put(&sorted, 0);
    const room = @min(sorted.n, out.len - n);
    for (out[n..][0..room], items[0..room]) |*to, *item| to.* = item.s;
    return room;
}

fn last_of(sprites: []const layout.Sprite, body: layout.BodyId) ?usize {
    var i = sprites.len;
    while (i > 0) {
        i -= 1;
        if (layout.body_of(sprites[i])) |other| if (other == body) return i;
    }
    return null;
}

// a shut lid lies on him, not before him
fn is_lid(sprite: layout.Sprite, shown: player_form_alien.Shown) bool {
    const body = layout.body_of(sprite) orelse return false;
    for (0..shown.level) |j| {
        const lid = view_form_alien_lure.lid(j, shown) orelse continue;
        for (alien_pack.Tables.pieces(lid)) |piece| if (piece.body == body) return true;
    }
    return false;
}

/// his feet on the land, and whether he is turned over
const Place = struct {
    foot: [2]i32,
    flip: bool,

    /// a px of the land among the mask's columns, and back
    fn column(place: Place, x: i32) i32 {
        const off = if (place.flip) place.foot[0] - 1 - x else x - place.foot[0];
        return off + Mask.feet[0];
    }
    fn across(place: Place, at: i32) i32 {
        const off = at - Mask.feet[0];
        return if (place.flip) place.foot[0] - 1 - off else place.foot[0] + off;
    }
    fn down(place: Place, y: i32) i32 {
        return y - Mask.feet[1] + place.foot[1];
    }
};

const Lines = struct {
    pen: Layer.Pen,
    place: Place,

    fn row(lines: Lines, px: u256, y: usize, color: palette.Color) void {
        const down: f64 = @floatFromInt(lines.place.down(@intCast(y)));
        var left = px;
        while (left != 0) : (left &= left - 1) {
            const across = lines.place.across(@ctz(left));
            lines.pen.put(@floatFromInt(across), down, color);
        }
    }
};

/// which px round him what is drawn after him covers
const Over = struct {
    place: Place,
    box: [4]i32,
    mobs: *const Mobs,
    his_bottom: f32,
    any: bool,
    /// only those of the box are told
    rows: [Mask.rows]Row,

    const Row = struct {
        his: u256,
        covered: u256,
        /// those covered by a light color
        light: u256,
        /// those that go dark: not a foe's, his face and his blow are still read
        dark: u256,
    };

    fn begin(over: *Over, place: Place, him: *const Mask, mobs: *const Mobs, bottom: f32) void {
        over.place = place;
        over.box = him.box;
        over.mobs = mobs;
        over.his_bottom = bottom;
        over.any = false;
        for (@intCast(him.box[1])..@intCast(him.box[3])) |y| {
            over.rows[y] = .{ .his = him.his[y], .covered = 0, .light = 0, .dark = 0 };
        }
    }

    fn take(over: *Over, sprite: layout.Sprite) void {
        const size: layout.Size = @bitCast(sprite.size);
        // light hides nothing, nor what lies on the ground or is in the air as sparks are
        if (size.screen or size.block or size.flat or size.unlit or size.tint != 0) return;
        const cell: layout.Cell = @bitCast(sprite.cell);
        if (!cell.present) return;
        const wide = @as(i32, size.w) * layout.tile_px;
        const high = @as(i32, size.h) * layout.tile_px;
        const left: i32 = @intFromFloat(@round(sprite.x));
        const top: i32 = @intFromFloat(@round(sprite.y));
        const from = @max(over.place.down(over.box[1]), top);
        const to = @min(over.place.down(over.box[3]), top + high);
        const one = over.place.across(over.box[0]);
        const other = over.place.across(over.box[2] - 1);
        const first = @max(@min(one, other), left);
        const last = @min(@max(one, other) + 1, left + wide);
        if (from >= to or first >= last) return;
        const px: Window = .{
            .rows = .{ from, to },
            .columns = .{ first, last },
            .corner = .{ left, top },
            .turn = if (cell.flip) wide - 1 else null,
            .foe = over.is_foe(sprite),
        };
        if (layout.body_of(sprite)) |body| {
            over.any = true;
            return over.take_body(body, size.w, px);
        }
        // what of the sheet stands no further before him than he does is his own
        if (cull.bottom(sprite) <= over.his_bottom + 1) return;
        over.any = true;
        const page = layout.page_origin(layout.Size, "second_page", sprite.size) >> 16;
        const sheet = [2]u32{
            @as(u32, cell.tx) * layout.tile_px,
            @as(u32, cell.ty) * layout.tile_px + page,
        };
        var y = from;
        while (y < to) : (y += 1) {
            var x = first;
            while (x < last) : (x += 1) {
                const own = px.of(x, y);
                over.cover(px, x, y, base_sheet.color(sheet[0] + own[0], sheet[1] + own[1]));
            }
        }
    }

    fn take_body(over: *Over, body: layout.BodyId, tiles_wide: usize, px: Window) void {
        var buffer: body_runs.Rows = undefined;
        const rows = base_sheet.bodies.rows(body, &buffer);
        var y = px.rows[0];
        while (y < px.rows[1]) : (y += 1) {
            var x = px.columns[0];
            while (x < px.columns[1]) : (x += 1) {
                const own = px.of(x, y);
                const row = rows[own[1] * tiles_wide + own[0] / layout.tile_px];
                const at: u6 = @intCast(own[0] % layout.tile_px * layout.color_bits);
                over.cover(px, x, y, @fromBackingInt(@as(u4, @truncate(row >> at))));
            }
        }
    }

    fn is_foe(over: *const Over, sprite: layout.Sprite) bool {
        const size: layout.Size = @bitCast(sprite.size);
        const middle = sprite.x + @as(f32, @floatFromInt(@as(u32, size.w) * layout.tile_px)) / 2;
        const bottom = cull.bottom(sprite);
        for (0..over.mobs.n) |i| {
            const feet = fixed.to_float(over.mobs.feet(i));
            const off = [2]f32{ @abs(feet[0] - middle), @abs(feet[1] - bottom) };
            if (off[0] < foe_px[0] and off[1] < foe_px[1]) return true;
        }
        return false;
    }

    fn cover(over: *Over, px: Window, x: i32, y: i32, color: palette.Color) void {
        if (color == .clear) return;
        const row = &over.rows[@intCast(y - over.place.foot[1] + Mask.feet[1])];
        const own = Mask.bit(over.place.column(x));
        row.covered |= own;
        // what is drawn later lies over what was before
        if (light_colors.contains(color)) row.light |= own else row.light &= ~own;
        if (px.foe) row.dark &= ~own else row.dark |= own;
    }
};

const light_colors: std.EnumSet(palette.Color) = .initMany(&.{ .snow, .sky, .sand, .orange });

/// the px of the land a sprite is asked for, and which of its own each is
const Window = struct {
    rows: [2]i32,
    columns: [2]i32,
    corner: [2]i32,
    /// its last column, if it is turned over
    turn: ?i32,
    foe: bool,

    fn of(window: Window, x: i32, y: i32) [2]u32 {
        const across = x - window.corner[0];
        return .{
            @intCast(if (window.turn) |last| last - across else across),
            @intCast(y - window.corner[1]),
        };
    }
};

/// where his eyes are in the mask: the light px under his brow, two from the front, one from the
/// side, none from behind
fn eyes(shown: player_form_alien.Shown) [2]?[2]usize {
    var out: [2]?[2]usize = .{ null, null };
    if (shown.facing == .up) return out;
    const brow = view_form_alien_lure.brow(shown) orelse return out;
    const piece = alien_pack.Tables.pieces(shown.frame())[0];
    var px: stored.Px = undefined;
    px.read(@intCast(piece.body), piece.foot);
    const window: [2]i32 = if (shown.facing == .down) .{ -7, 8 } else .{ 1, 14 };
    for ([_]palette.Color{ .snow, .sky }) |color| {
        var y = brow[1] + under_brow[0];
        while (y < brow[1] + under_brow[1]) : (y += 1) {
            var n: usize = 0;
            var last: i32 = std.math.minInt(i32) / 2;
            var x = brow[0] + window[0];
            while (x < brow[0] + window[1] and n < 2) : (x += 1) {
                if (px.at(x, y) != color or x - last < 4) continue;
                last = x;
                out[n] = .{ @intCast(x + Mask.feet[0]), @intCast(y + Mask.feet[1]) };
                n += 1;
            }
            const all: usize = if (shown.facing == .down) 2 else 1;
            if (n >= all) {
                if (all == 1) out[1] = null;
                return out;
            }
        }
    }
    return .{ null, null };
}
/// px under the middle of his lamps' seats his eyes are
const under_brow = [2]i32{ 4, 16 };
