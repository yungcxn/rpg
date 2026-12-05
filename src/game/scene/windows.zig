// the windows: the bag, the dialogue box and the controls menu
const std = @import("std");
const art = @import("../art.zig");
const tile_px = art.tile_px;
const world_mod = @import("../world.zig");
const Game = @import("../Game.zig");
const View = @import("View.zig");
const dialogue = @import("../dialogue.zig");
const text = @import("../text.zig");
const fit = @import("../fit.zig");
const ui = @import("../ui.zig");
const items = @import("../items.zig");
const input = @import("../input.zig");
const ink = @import("ink.zig");
const plate = @import("plate.zig");
const keycaps = @import("keycaps.zig");
const hud = @import("hud.zig");
const scene = @import("../scene.zig");
const inset = plate.inset;
const rule_inset = plate.rule_inset;

const arrow_blink_ticks = 20;
const footer_label_gap = 3;
const footer_item_gap = 10;
const arrow_dx = 6;

const bag_heading_dy = 5;
const bag_line_dy = 4;
const cursor_gap = 2;

const talk_text_dy = inset + 1;

pub const talk_w = 316;
const talk_edge = 2;
const max_view_w = 420;
const min_view_h = @import("engine").Renderer.min_view_h;
const tab_overhang = art.plate.tab_h;

pub const talk_size: ui.Size = .{ .w = talk_w, .h = plate.even(talk_text_dy + (dialogue.rows - 1) *
    art.font.line + art.font.cap + art.font.descender + 10) };

pub fn talk_size_in(view_w: u32) ui.Size {
    return .{ .w = @min(talk_w, view_w - 2 * talk_edge), .h = talk_size.h };
}
pub const bag_pitch = ui.bag_pitch;
const bag_heads = [_][]const u8{ "Kept", "Food" };
const bag_heading_w = 30;
const bag_slot_gap = 6;
const bag_grid_w: u32 = bag_heading_w + ui.bag_cols * bag_pitch[0] - bag_slot_gap;
const bag_name_gap = 2;
const bag_count_room = 4;

const bag_line_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: u32 = 0;
    for (items.info.values) |i| {
        w = @max(w, text.bold_px(i.name) + text.space + bag_name_gap + text.line_px(i.about));
    }

    break :blk w;
};

pub const bag_size: ui.Size = .{
    .w = plate.even(2 * inset + @as(u32, @max(bag_grid_w + bag_count_room, bag_line_w))),
    .h = inset + ui.bag_rows * bag_pitch[1] + 4 + art.font.line + inset - 1,
};

const bag_grid_dx = (bag_size.w - 2 * inset - bag_grid_w) / 2;
const menu_row = art.plate.key_h + 2;
const menu_col_gap = 10;

const menu_label_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: u16 = 0;
    for (input.menu_groups) |g| for (g.entries) |e| {
        w = @max(w, text.line_px(e.label));
    };

    break :blk w + 5;
};

const menu_col_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: [input.menu_groups.len]u16 = @splat(0);
    for (input.menu_groups, &w) |g, *cw| for (g.entries) |e| {
        const keys = @max(keycaps.caps_px(e, .world, false), keycaps.caps_px(e, .world, true));
        cw.* = @max(cw.*, menu_label_w + keys);
    };

    break :blk w;
};

const menu_entries: u32 = @max(
    input.menu_groups[0].entries.len,
    input.menu_groups[1].entries.len,
);
const menu_head_dy = inset + 3;
const menu_rows_dy = menu_head_dy + art.font.line + 3;
const menu_rule_dy = menu_rows_dy + (menu_entries - 1) * menu_row + art.plate.key_h + 2;
const menu_footer_dy = menu_rule_dy + 4;
pub const menu_size: ui.Size = .{
    .w = plate.even(2 * inset + menu_col_w[0] + menu_col_gap + menu_col_w[1]),
    .h = plate.even(menu_footer_dy + art.plate.key_h + inset - 2),
};

pub fn draw(out: []art.Sprite, game: *const Game, look: View, view: [2]f32) usize {
    var n: usize = 0;
    if (game.ui.bag.shape(bag_size) != null) n += bag(out[n..], game, view);

    const talk_here = talk_size_in(@intFromFloat(view[0]));
    if (game.ui.talk.shape(talk_here) != null) n += talk_box(out[n..], game, view);

    if (game.ui.menu.shape(menu_size) != null) n += controls(out[n..], game, look, view);
    return n;
}

fn controls(out: []art.Sprite, game: *const Game, look: View, view: [2]f32) usize {
    const w = &game.ui.menu;
    const at = plate.window(out, w.*, menu_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!w.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, "Controls", false);
    var col_x = at.x + inset;
    for (input.menu_groups, menu_col_w) |g, cw| {
        n += ink.text_at(out[n..], g.title, col_x, at.y + menu_head_dy, .{ .plain = .gild });
        for (g.entries, 0..) |e, r| {
            const y = at.y + menu_rows_dy + @as(f32, @floatFromInt(r * menu_row));
            n += ink.text_at(out[n..], e.label, col_x, y + 1, .{});
            n += keycaps.caps(out[n..], e, .world, look.pad_glyphs, col_x + menu_label_w, y);
        }
        col_x += @floatFromInt(cw + menu_col_gap);
    }

    const rule_w = menu_size.w - 2 * rule_inset;
    n += plate.rule(out[n..], at.x + rule_inset, at.y + menu_rule_dy, rule_w);
    var x = at.x + inset;
    const y = at.y + menu_footer_dy;
    for (input.menu_footer) |e| {
        n += keycaps.caps(out[n..], e, .menu, look.pad_glyphs, x, y);
        const caps_w = keycaps.caps_px(e, .menu, look.pad_glyphs);
        x += @floatFromInt(caps_w + footer_label_gap);
        n += ink.text_at(out[n..], e.label, x, y + 1, .{});
        x += @floatFromInt(text.line_px(e.label) + footer_item_gap);
    }

    return n;
}

fn bag(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.bag;
    const at = plate.window(out, w.*, bag_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!w.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, "Bag", false);
    const grid_x = at.x + inset + bag_heading_w + bag_grid_dx;
    const grid_y = at.y + inset;
    for (bag_heads, 0..) |heading, r| {
        const y = grid_y + @as(f32, @floatFromInt(r * bag_pitch[1])) + bag_heading_dy;
        n += ink.text_at(out[n..], heading, at.x + inset, y, .{ .plain = .gild });
    }

    const cursor = &game.ui.cursor;
    const inv = &game.inventory;
    for (0..ui.bag_slots) |index| {
        const sx = grid_x + @as(f32, @floatFromInt(index % ui.bag_cols * bag_pitch[0]));
        const sy = grid_y + @as(f32, @floatFromInt(index / ui.bag_cols * bag_pitch[1]));
        out[n] = art.hud(sx, sy, art.items.slot);
        n += 1;
        const it = Game.Reach.bag_item(game, @intCast(index)) orelse continue;
        const count: u8 = if (index >= ui.bag_cols) inv.count[index - ui.bag_cols] else 0;
        const hopping = index == cursor.slot and cursor.used < ui.hop_ticks;
        const hop: f32 = @floatFromInt(@intFromBool(hopping));
        n += hud.stack(out[n..], sx, sy, it, count, hop);
    }

    const cursor_slot = cursor.slot;
    const cursor_col: f32 = @floatFromInt(cursor_slot % ui.bag_cols * bag_pitch[0] + cursor.dx);
    const cursor_x = grid_x + cursor_col;
    const cursor_row: f32 = @floatFromInt(cursor_slot / ui.bag_cols * bag_pitch[1] + cursor.dy);
    const cursor_y = grid_y + cursor_row;
    const breathe: f32 = @floatFromInt(game.tick / ui.breathe_ticks % 2);
    const lo = -2 - breathe;
    const hi = tile_px + cursor_gap - art.cursor_px + breathe;
    const corners = [4][2]f32{ .{ lo, lo }, .{ hi, lo }, .{ lo, hi }, .{ hi, hi } };
    for (art.cursor, corners) |cell, o| {
        out[n] = art.hud(cursor_x + o[0], cursor_y + o[1], cell);
        n += 1;
    }

    const line_y = grid_y + ui.bag_rows * bag_pitch[1] + 1;
    n += plate.rule(out[n..], at.x + rule_inset, line_y, bag_size.w - 2 * rule_inset);

    if (Game.Reach.bag_item(game, cursor_slot)) |it| {
        const info = items.info.get(it);
        const text_y = line_y + bag_line_dy;
        n += ink.text_at(out[n..], info.name, at.x + inset, text_y, .{ .plain = .gild });
        const name_w: f32 = @floatFromInt(text.bold_px(info.name) + text.space + bag_name_gap);
        n += ink.text_at(out[n..], info.about, at.x + inset + name_w, text_y, .{});
    }

    return n;
}

fn talk_box(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.talk;
    const size = talk_size_in(@intFromFloat(view[0]));
    const mid = view[1] - talk_edge - @as(f32, @floatFromInt(size.h / 2));
    const at = plate.window(out, w.*, size, view, mid);
    var n = at.n;
    const talk = game.talk orelse return n;
    if (!w.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, talk.speech.who, talk.speech.voice == .person);
    const text_x = at.x + inset;
    const text_y = at.y + talk_text_dy;
    if (talk.turning()) |turn_tick| {
        const old = talk.speech.pages[talk.page - 1];
        const scroll: u8 = if (turn_tick < ui.dip_ticks)
            0
        else
            (turn_tick - ui.dip_ticks + 1) * ui.scroll_px;
        n += ink.text_at(out[n..], old, text_x, text_y, .{ .tick = game.tick, .scroll = scroll });
        n += arrow(out[n..], at, size.w, @intFromBool(turn_tick < ui.dip_ticks));
        return n;
    }

    const page = talk.speech.pages[talk.page];
    const typing: ink.Typing = .{
        .ticks = talk.ticks,
        .voice = talk.speech.voice,
        .pace = talk.speech.pace(),
    };

    n += ink.text_at(out[n..], page, text_x, text_y, .{ .tick = game.tick, .typing = typing });

    if (talk.done() and !talk.last_page() and game.tick / arrow_blink_ticks % 2 == 0) {
        n += arrow(out[n..], at, size.w, 0);
    }

    return n;
}

fn arrow(out: []art.Sprite, at: plate.Placed, width: u32, dip: u1) usize {
    const x = at.x + @as(f32, @floatFromInt(width)) - inset - arrow_dx;
    const y = at.y + @as(f32, talk_size.h) - inset + @as(f32, @floatFromInt(dip));
    out[0] = art.hud(x, y, art.next_arrow);
    return 1;
}

test "talking: every glyph of the page and the label inside the 320 view" {
    var g = Game.init(&world_mod.overworld);
    g.talk = .{ .speech = &dialogue.princess, .ticks = 10_000, .wait = 0 };
    g.ui.talk = .{ .open = true };
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ talk_w + 2 * talk_edge, scene.view_h };
    const cam = scene.camera(scene.focus(&g, .{}), view);
    const list = scene.sprites(&buf, &g, .{}, cam, view, &.{}, .{});
    var want: usize = 0;
    for (dialogue.princess.pages[0] ++ dialogue.princess.who) |ch| {
        want += @intFromBool(art.glyph_index(ch) != null);
    }
    var glyphs: usize = 0;
    for (list) |s| {
        if (!@as(art.Size, @bitCast(s.size)).screen or !art.is_glyph(s.cell)) continue;
        try std.testing.expect(s.x >= 0 and s.x + 8 <= view[0]);
        try std.testing.expect(s.y >= 0 and s.y + art.font.line <= view[1]);
        glyphs += 1;
    }
    try std.testing.expectEqual(want, glyphs);
}

test "windows: all open at once stay under scene.max_ui, inside the narrowest view" {
    for ([_]bool{ false, true }) |glyphs| try all_windows(glyphs);
}

fn all_windows(glyphs: bool) !void {
    var g = Game.init(&world_mod.overworld);
    const look: View = .{ .pad_glyphs = glyphs };
    _ = g.inventory.add(.lantern, 1);
    for (0..items.bag_slots) |_| _ = g.inventory.add(.apple, 9);
    const all = dialogue.signs ++ [_]dialogue.Speech{ dialogue.princess, dialogue.vending_empty };
    var most: usize = 0;
    for (all, 0..) |sp, i| for (sp.pages, 0..) |page, k| if (page.len > most) {
        most = page.len;
        g.talk = .{ .speech = &all[i], .page = @intCast(k), .ticks = 10_000, .wait = 0 };
    };
    g.ui = .{ .talk = .{ .open = true }, .bag = .{ .open = true }, .menu = .{ .open = true } };
    g.ui.hud.toast_t = ui.toast_in;
    var buf: [scene.max_ui]art.Sprite = undefined;
    const view = [2]f32{ talk_w + 2 * talk_edge, scene.view_h };
    const h = hud.draw(&buf, &g);
    const w = draw(buf[h..], &g, look, view);
    try std.testing.expect(h + w <= scene.max_ui);
    for (buf[h..][0..w]) |s| {
        try std.testing.expect(s.x >= 0 and s.y >= 0 and s.x < view[0] and s.y < view[1]);
        if (art.is_glyph(s.cell)) try std.testing.expect(s.x + 8 <= view[0]);
    }
}

test "windows: every glyph inside its plate, tab or keycap, typing, waving, by the arrow" {
    var inks: Inks = .{};
    defer inks.map.deinit(std.testing.allocator);
    var buf: [scene.max_ui]art.Sprite = undefined;
    var look: View = .{};
    const view = [2]f32{ talk_w + 2 * talk_edge, scene.view_h };
    var g = Game.init(&world_mod.overworld);
    const tall = comptime blk: {
        const y_advance = art.font.upright[art.glyph_index('y').?] + text.gap;
        const row: [@as(u16, dialogue.width) / y_advance]u8 =
            @splat('y');
        break :blk row ++ "\n" ++ row ++ "\n" ++ row;
    };
    const sign = dialogue.signs[0];
    const full: dialogue.Speech = .{
        .who = "Sign",
        .voice = .machine,
        .speaker = sign.speaker,
        .pages = &.{ tall, "y" },
    };
    const all = dialogue.signs ++ [_]dialogue.Speech{
        dialogue.princess, dialogue.vending_empty, full,
    };
    g.ui.talk = .{ .open = true };
    for (&all) |*sp| for (sp.pages, 0..) |page, k| {
        for (0..dialogue.type_ticks(page, sp.pace()) + ink.wave_every * ink.wave_step) |t| {
            g.talk = .{ .speech = sp, .page = @intCast(k), .ticks = @intCast(t), .wait = 0 };
            g.tick = @intCast(t);
            try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
        }
    };
    g.ui.talk = .{};
    _ = g.inventory.add(.lantern, 1);
    while (g.inventory.add(.apple, 9) and g.inventory.add(.soda, 9)) {}
    g.ui.bag = .{ .open = true };
    for (0..ui.bag_slots) |s| {
        g.ui.cursor.slot = @intCast(s);
        try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
    }
    g.ui.bag = .{};
    g.ui.menu = .{ .open = true };
    for ([_]bool{ false, true }) |glyphs| {
        look = .{ .pad_glyphs = glyphs };
        try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
    }
    g.ui.hud.toast_t = ui.toast_in;
    g.ui.hud.toast_n = 9;
    for (std.enums.values(items.Item)) |it| {
        g.ui.hud.toast_item = @backingInt(it);
        try text_inside(buf[0..hud.toast(&buf, &g)], &inks);
    }
}

fn text_inside(list: []const art.Sprite, inks: *Inks) !void {
    const P = art.plate;
    const faces = [_]struct { cells: [3]u32, h: f32, rim: f32 }{
        .{ .cells = P.tab, .h = P.tab_h - 5, .rim = 2 },
        .{ .cells = P.tab_red, .h = P.tab_h - 5, .rim = 2 },
        .{ .cells = P.key, .h = P.key_h - 1, .rim = 1 },
    };
    var boxes: [32][4]f32 = undefined;
    var after: [32]usize = undefined;
    var n: usize = 0;
    var arrow_ink: ?[4]f32 = null;
    for (list, 0..) |s, i| {
        const rest = list[i + 1 ..];
        if (s.cell == art.next_arrow) arrow_ink = try inks.at(s);
        if (s.cell == P.top[0] or s.cell == P.glint[0]) {
            const end = try next_piece(rest, P.bottom[2]);
            const rim = plate.rim;
            boxes[n] = .{
                s.x + rim.left,
                s.y + rim.top,
                end.x + P.right_in - rim.right,
                end.y + tile_px - 2 - rim.bottom,
            };
            after[n] = i;
            n += 1;
        }
        for (faces) |f| if (s.cell == f.cells[0]) {
            const end = try next_piece(rest, f.cells[2]);
            boxes[n] = .{ s.x + f.rim, s.y + f.rim, end.x + P.end_px - f.rim, s.y + f.rim + f.h };
            after[n] = i;
            n += 1;
        };
    }
    for (list, 0..) |s, i| {
        const static = std.mem.indexOfScalar(u32, &art.static, s.cell) != null;
        if (!art.is_glyph(s.cell) and !static) continue;
        const drawn = try inks.at(s);
        var k = n;
        const box = while (k > 0) {
            k -= 1;
            if (after[k] < i and drawn[0] >= boxes[k][0] and drawn[1] >= boxes[k][1] and
                drawn[0] < boxes[k][2] and drawn[1] < boxes[k][3]) break boxes[k];
        } else return error.TextOutsideItsWindow;
        try std.testing.expect(drawn[2] <= box[2] and drawn[3] <= box[3]);
        const a = arrow_ink orelse continue;
        try std.testing.expect(drawn[2] <= a[0] or a[2] <= drawn[0] or drawn[3] <= a[1] or
            a[3] <= drawn[1]);
    }
}

fn next_piece(list: []const art.Sprite, c: u32) !art.Sprite {
    for (list) |s| if (s.cell == c) return s;
    return error.NoPiece;
}

const Inks = struct {
    map: std.AutoHashMapUnmanaged(u32, [4]f32) = .empty,

    fn at(self: *Inks, s: art.Sprite) ![4]f32 {
        const got = try self.map.getOrPut(std.testing.allocator, s.cell);
        if (!got.found_existing) {
            const c: art.Cell = @bitCast(s.cell);
            const left = @as(usize, c.tx) * tile_px;
            const top = @as(usize, c.ty) * tile_px;
            var b = [4]f32{ tile_px, tile_px, 0, 0 };
            for (0..tile_px) |y| for (0..tile_px) |x| {
                if (art.pixel(left + x, top + y) == 0) continue;
                const fx: f32 = @floatFromInt(x);
                const fy: f32 = @floatFromInt(y);
                b = .{ @min(b[0], fx), @min(b[1], fy), @max(b[2], fx + 1), @max(b[3], fy + 1) };
            };
            got.value_ptr.* = b;
        }
        const b = got.value_ptr.*;
        return .{ s.x + b[0], s.y + b[1], s.x + b[2], s.y + b[3] };
    }
};

fn tab_names(comptime speeches: anytype) [speeches.len][]const u8 {
    var out: [speeches.len][]const u8 = undefined;
    for (speeches, &out) |speech, *name| name.* = speech.who;
    return out;
}

comptime {
    @setEvalBranchQuota(10_000_000);
    if (talk_w + 2 * talk_edge > 320) @compileError("the talk window wider than the 320 view");
    for ([_]ui.Size{ bag_size, menu_size }) |sz| {
        if (sz.w + 2 > scene.min_view_w or sz.h + tab_overhang + 2 > min_view_h) {
            @compileError("a window bigger than the smallest view");
        }
    }

    for (scene.min_view_w..max_view_w + 1) |view_w| {
        const size = talk_size_in(view_w);
        const left = (view_w - size.w) / 2;
        const right = view_w - left - size.w;
        if (left < talk_edge or right < talk_edge) @compileError("the talk window off its edges");
        if (view_w >= talk_w + 2 * talk_edge and size.w != talk_w) {
            @compileError("the talk window not 316 wide on a 320 view or wider");
        }
        if (view_w >= talk_w + 2 * talk_edge and size.w - 2 * inset < dialogue.width) {
            @compileError("a talk row wider than the window");
        }
    }
    if (talk_size.h + tab_overhang + 2 > min_view_h) @compileError("the talk window too high");

    const talk_space = plate.inner(talk_size);
    const talk_at = plate.in_inner(inset, talk_text_dy);
    const speeches = dialogue.signs ++
        [_]dialogue.Speech{ dialogue.princess, dialogue.vending_empty };
    const talk_look: fit.Look = .{ .drop = true };
    for (speeches) |speech| for (speech.pages) |page| {
        talk_space.require_at(talk_at[0], talk_at[1], page, talk_look, "talk page");
    };

    const tab_face_h = art.plate.tab_h - 5;
    const labels = [_][]const u8{ "Bag", "Controls" };
    for (labels ++ tab_names(speeches)) |label| {
        const face_w = text.bold_px(label) + 2 * plate.tab_pad - 4;
        const face: fit.Space = .{ .w = face_w, .h = tab_face_h, .edge = 0 };
        face.require_at(plate.tab_pad - 2, 0, label, .{ .plain = .gild }, "tab label");
        const narrowest: u32 = @min(scene.min_view_w - 2 * talk_edge, talk_w);
        if (plate.tab_dx + face_w + 4 > narrowest) {
            @compileError("a tab wider than its window: " ++ label);
        }
    }

    const bag_space = plate.inner(bag_size);
    const bag_pen = plate.in_inner(inset, 0);
    for (bag_heads, 0..) |heading, r| {
        const y = plate.in_inner(0, inset + r * bag_pitch[1] + bag_heading_dy)[1];
        bag_space.require_at(bag_pen[0], y, heading, .{ .plain = .gild }, "bag heading");
        if (text.bold_px(heading) + 3 > bag_heading_w) {
            @compileError("a bag heading over its slots");
        }
    }
    const bag_line_at = plate.in_inner(inset, inset + ui.bag_rows * bag_pitch[1] + 1 + bag_line_dy);
    for (items.info.values) |it| {
        const about_x = bag_line_at[0] + text.bold_px(it.name) + text.space + bag_name_gap;
        const gild: fit.Look = .{ .plain = .gild };
        bag_space.require_at(bag_line_at[0], bag_line_at[1], it.name, gild, "item name");
        bag_space.require_at(about_x, bag_line_at[1], it.about, .{}, "item about");
    }

    const menu_space = plate.inner(menu_size);
    var col_x: i32 = plate.in_inner(inset, 0)[0];
    for (input.menu_groups, menu_col_w) |g, cw| {
        const head_y = plate.in_inner(0, menu_head_dy)[1];
        menu_space.require_at(col_x, head_y, g.title, .{ .plain = .gild }, "menu title");
        for (g.entries, 0..) |e, r| {
            const y = plate.in_inner(0, menu_rows_dy + r * menu_row + 1)[1];
            menu_space.require_at(col_x, y, e.label, .{}, "menu label");
        }
        col_x += cw + menu_col_gap;
    }

    for ([_]bool{ false, true }) |glyphs| {
        var x: i32 = plate.in_inner(inset, 0)[0];
        const y = plate.in_inner(0, menu_footer_dy + 1)[1];
        for (input.menu_footer) |e| {
            x += keycaps.caps_px(e, .menu, glyphs) + footer_label_gap;
            menu_space.require_at(x, y, e.label, .{}, "menu footer");
            x += text.line_px(e.label) + footer_item_gap;
        }
    }
}
