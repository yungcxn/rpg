// what the renderer sees each frame: camera and the y sorted sprite list.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Game = @import("Game.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");

const tile_px = art.tile_px;
const hearts = 3;
const hud_margin = 4;
const max_dynamic = 16;
// dialogue box in tiles, centered at the bottom of the view, narrower in narrow views (text
// rows longer than the box get cut); text inset in art px
const box_cols = 14;
const box_min_cols = 3;
const box_rows = 3;
const box_margin = 6;
const text_inset = 8;
// the "press E" bubble sits just above the princess's head
const bubble_dy = 4;
// screen sprites drawn last: hearts, the box, its text
const max_ui = hearts + box_cols * box_rows + dialogue.cols * dialogue.rows;

// extra render load for performance tests, spread over the view; not part of the world
pub const Stress = struct {
    sprites: u32 = 0,
    lights: u32 = 0,
};
const stress_spacing = 8;
const stress_light_radius = 48;
const stress_light_color = 0x604830;

// centers `target`, clamps to the map, centers the map when it is smaller than the view
pub fn camera(target: [2]f32, view: [2]f32) [2]f32 {
    const map_px = [2]f32{ world_mod.w * tile_px, world_mod.h * tile_px };
    var cam: [2]f32 = undefined;
    inline for (0..2) |i| {
        cam[i] = if (view[i] >= map_px[i])
            (map_px[i] - view[i]) / 2
        else
            std.math.clamp(target[i] - view[i] / 2, 0, map_px[i] - view[i]);
    }
    return cam;
}

pub fn focus(game: *const Game) [2]f32 {
    const p = game.player.sprite();
    return .{ p.x + tile_px / 2, p.y + tile_px };
}

fn visible(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    return overlaps(s, .{ cam[0], cam[1], cam[0] + view[0], cam[1] + view[1] });
}

// on screen or close enough to throw a sun shadow into it
fn casts_in(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    const r = art.cast_reach;
    const right = cam[0] + view[0] + r[0];
    return overlaps(s, .{ cam[0] - r[0], cam[1] - r[1], right, cam[1] + view[1] + r[1] });
}

// sprite rect against a world rect: left, top, right, bottom
fn overlaps(s: art.Sprite, r: [4]f32) bool {
    const size: art.Size = @bitCast(s.size);
    const right = s.x + @as(f32, @floatFromInt(@as(u32, size.w) * tile_px));
    return right > r[0] and world_mod.bottom(s) > r[1] and s.x < r[2] and s.y < r[3];
}

fn princess_facing(game: *const Game) art.Dir {
    const p = game.player.sprite();
    const dx = p.x - game.world.princess[0];
    const dy = p.y - game.world.princess[1];
    if (@abs(dx) > @abs(dy)) return if (dx > 0) .right else .left;
    return if (dy > 0) .down else .up;
}

// fills `out` back to front and returns the used part
pub fn sprites(
    out: []art.Sprite,
    game: *const Game,
    cam: [2]f32,
    view: [2]f32,
    stress: Stress,
) []art.Sprite {
    var dyn: [max_dynamic]art.Sprite = undefined;
    var n_dyn: usize = 0;
    dyn[n_dyn] = game.player.sprite();
    n_dyn += 1;
    const pr = game.world.princess;
    dyn[n_dyn] = art.sprite(pr[0], pr[1], art.princess.get(princess_facing(game)), 1, 2);
    n_dyn += 1;
    if (game.talk == null and game.can_talk()) {
        dyn[n_dyn] = art.sprite(pr[0], pr[1] + bubble_dy, art.talk_bubble, 1, 1);
        n_dyn += 1;
    }
    std.sort.insertion(art.Sprite, dyn[0..n_dyn], {}, by_bottom);

    const room = out.len - max_ui;
    var n: usize = 0;
    var d: usize = 0;
    for (game.world.props) |prop| {
        if (n == room) break;
        if (!casts_in(prop, cam, view)) continue;
        while (d < n_dyn and n < room and world_mod.bottom(dyn[d]) <= world_mod.bottom(prop)) {
            out[n] = dyn[d];
            n += 1;
            d += 1;
        }
        if (n == room) break;
        out[n] = prop;
        n += 1;
    }
    while (d < n_dyn and n < room) : (d += 1) {
        out[n] = dyn[d];
        n += 1;
    }
    // stress sprites on a grid over the view, on top of the world, unsorted
    const cols: u32 = @max(1, @as(u32, @intFromFloat(view[0])) / stress_spacing);
    for (0..stress.sprites) |i| {
        if (n == room) break;
        const k: u32 = @intCast(i);
        const x: f32 = @floatFromInt(k % cols * stress_spacing);
        const y: f32 = @floatFromInt(k / cols * stress_spacing);
        out[n] = art.sprite(cam[0] + x, cam[1] + @mod(y, view[1]), art.props.sunflower, 1, 2);
        n += 1;
    }
    for (0..hearts) |i| {
        const x: f32 = @floatFromInt(hud_margin + i * (tile_px + 2));
        out[n] = art.hud(x, hud_margin, art.heart_full);
        n += 1;
    }
    if (game.talk) |t| n += talk_box(out[n..], t.text(), view);
    return out[0..n];
}

// the dialogue box and one page of text as screen sprites, returns the count
fn talk_box(out: []art.Sprite, text: []const u8, view: [2]f32) usize {
    const fit: usize = @intFromFloat(@max(view[0] - 2 * box_margin, 0) / tile_px);
    const cols = std.math.clamp(fit, box_min_cols, box_cols);
    const box_w: f32 = @floatFromInt(cols * tile_px);
    const x0 = @floor((view[0] - box_w) / 2);
    const text_end = x0 + box_w - text_inset;
    const y0 = view[1] - box_rows * tile_px - box_margin;
    var n: usize = 0;
    for (0..box_rows) |r| for (0..cols) |c| {
        const row: usize = if (r == 0) 0 else if (r == box_rows - 1) 2 else 1;
        const col: usize = if (c == 0) 0 else if (c == cols - 1) 2 else 1;
        const x = x0 + @as(f32, @floatFromInt(c * tile_px));
        const y = y0 + @as(f32, @floatFromInt(r * tile_px));
        out[n] = art.hud(x, y, art.box[row][col]);
        n += 1;
    };
    var rows = std.mem.splitScalar(u8, text, '\n');
    var r: usize = 0;
    while (rows.next()) |line| : (r += 1) for (line, 0..) |ch, c| {
        const g = art.glyph(ch) orelse continue;
        const x = x0 + text_inset + @as(f32, @floatFromInt(c * art.font.advance));
        if (x + art.font.advance > text_end) break;
        const y = y0 + text_inset + @as(f32, @floatFromInt(r * art.font.line));
        out[n] = art.hud(x, y, g);
        n += 1;
    };
    return n;
}

// the player's lantern first, then glows of visible sunflowers, up to `out.len`
pub fn lights(
    out: []art.Light,
    game: *const Game,
    cam: [2]f32,
    view: [2]f32,
    stress: Stress,
) []art.Light {
    if (out.len == 0) return out[0..0];
    const f = focus(game);
    out[0] = .{
        .x = f[0],
        .y = f[1],
        .radius = lighting.lantern.radius,
        .color = lighting.lantern.color_at(game.hour()),
    };
    var n: usize = 1;
    for (game.world.props) |prop| {
        if (n == out.len) break;
        if (prop.cell != art.props.sunflower or !visible(prop, cam, view)) continue;
        out[n] = .{
            .x = prop.x + tile_px / 2,
            .y = prop.y + tile_px / 2,
            .radius = lighting.sunflower_glow.radius,
            .color = lighting.sunflower_glow.color,
        };
        n += 1;
    }
    // stress lights on a coprime walk over the view
    for (0..stress.lights) |i| {
        if (n == out.len) break;
        const fi: f32 = @floatFromInt(i);
        out[n] = .{
            .x = cam[0] + @mod(fi * 97, view[0]),
            .y = cam[1] + @mod(fi * 61, view[1]),
            .radius = stress_light_radius,
            .color = stress_light_color,
        };
        n += 1;
    }
    return out[0..n];
}

fn by_bottom(_: void, a: art.Sprite, b: art.Sprite) bool {
    return world_mod.bottom(a) < world_mod.bottom(b);
}

test "lights: lantern first, only visible sunflowers" {
    const g = Game.init(&world_mod.overworld);
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    const ls = lights(&buf, &g, cam, view, .{});
    try std.testing.expectEqual(@as(f32, lighting.lantern.radius), ls[0].radius);
    // the sunflowers at tiles 36..38, 26..27 are near the spawn
    try std.testing.expect(ls.len >= 4);
    for (ls[1..]) |l| {
        const on_screen = l.x > cam[0] - tile_px and l.x < cam[0] + view[0] + tile_px;
        try std.testing.expect(on_screen);
    }
}

test "stress adds sprites before the hud and lights up to the cap" {
    const g = Game.init(&world_mod.overworld);
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    var sbuf: [256]art.Sprite = undefined;
    const plain = sprites(&sbuf, &g, cam, view, .{}).len;
    const loaded = sprites(&sbuf, &g, cam, view, .{ .sprites = 100 });
    try std.testing.expectEqual(plain + 100, loaded.len);
    const last: art.Size = @bitCast(loaded[loaded.len - 1].size);
    try std.testing.expect(last.screen);
    var lbuf: [art.max_lights]art.Light = undefined;
    const many = lights(&lbuf, &g, cam, view, .{ .lights = 99 });
    try std.testing.expectEqual(art.max_lights, many.len);
}

test "talking shows a box with the page's glyphs after the hearts" {
    var g = Game.init(&world_mod.overworld);
    g.talk = .{ .pages = &dialogue.princess };
    var buf: [256]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, camera(focus(&g), view), view, .{});
    var glyphs: usize = 0;
    for (dialogue.princess[0]) |ch| glyphs += @intFromBool(art.glyph(ch) != null);
    const ui = hearts + box_cols * box_rows + glyphs;
    for (list[list.len - ui ..]) |s| try std.testing.expect(@as(art.Size, @bitCast(s.size)).screen);
    try std.testing.expectEqual(art.box[0][0], list[list.len - ui + hearts].cell);
    // a narrow view: the box shrinks to fit and stays on screen
    var small: [256]art.Sprite = undefined;
    const narrow = [2]f32{ 160, 180 };
    for (sprites(&small, &g, camera(focus(&g), narrow), narrow, .{})) |s| {
        const size: art.Size = @bitCast(s.size);
        if (size.screen) try std.testing.expect(s.x >= 0 and s.x + tile_px <= narrow[0]);
    }
}

test "props just outside the view stay in the list for their sun shadows" {
    var g = Game.init(&world_mod.overworld);
    g.teleport(56, 24);
    var buf: [512]art.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = camera(focus(&g), view);
    var off_screen: usize = 0;
    for (sprites(&buf, &g, cam, view, .{})) |s| {
        if (@as(art.Size, @bitCast(s.size)).screen) continue;
        try std.testing.expect(casts_in(s, cam, view));
        off_screen += @intFromBool(!visible(s, cam, view));
    }
    // the tree at tile 44,22 stands just left of this view
    try std.testing.expect(off_screen > 0);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: f32 = world_mod.w * tile_px;
    try t.expectEqual([2]f32{ 0, 0 }, camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ map_w - 320, 0 }, camera(.{ map_w, 0 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ 500.5 - 160, 400 - 90 }, camera(.{ 500.5, 400 }, .{ 320, 180 }));
    try t.expectEqual((map_w - 4000) / 2, camera(.{ 0, 0 }, .{ 4000, 180 })[0]);
}

test "sprites are back to front with the hud last" {
    const g = Game.init(&world_mod.overworld);
    var buf: [256]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, camera(focus(&g), view), view, .{});
    var world_part: usize = 0;
    for (list) |s| {
        const size: art.Size = @bitCast(s.size);
        if (size.screen) break;
        world_part += 1;
    }
    try std.testing.expectEqual(list.len - hearts, world_part);
    for (1..world_part) |i|
        try std.testing.expect(world_mod.bottom(list[i - 1]) <= world_mod.bottom(list[i]));
}
