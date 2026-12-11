//! the windows: the bag, the dialogue box and the controls menu
// FIXME: three windows in one 648 line file (the bag, the talk box, the controls menu) while the
// tree and the binder have a file each: bag.zig, talk.zig and controls.zig beside them

const std = @import("std");
const art = @import("../../art/art.zig");
const tile_px = art.tile_px;
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const View = @import("../View.zig");
const dialogue = @import("../../ui/dialogue.zig");
const text = @import("../../ui/text.zig");
const fit = @import("../../ui/text/fit.zig");
const motion = @import("../../ui/motion.zig");
const Bag = @import("../../ui/Bag.zig");
const combat = @import("../../fight/combat.zig");
const items = @import("../../player/items.zig");
const controls = @import("../../input/controls.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const keycaps = @import("keycaps.zig");
const pad = @import("../../input/pad.zig");
const hud = @import("hud.zig");
const scene = @import("../scene.zig");
const inset = plate.inset;
const rule_inset = plate.rule_inset;

const arrow_blink_ticks = 20;
const footer_label_gap = 3;
const footer_item_gap = 10;
const arrow_dx = 6;

const cursor_gap = 2;

const talk_text_dy = inset + 1;

pub const talk_w = 316;
const talk_edge = 2;
const min_view_h = @import("engine").frame.min_view_h;
const tab_overhang = art.plate.tab_h;

const talk_text_h = (dialogue.rows - 1) * art.font.line + art.font.cap + art.font.descender;
const talk_h = plate.even(talk_text_dy + talk_text_h + 10);
pub const talk_size: motion.Size = .{ .w = talk_w, .h = talk_h };

const bag_hands_heads = [_][]const u8{ "Left hand", "Right hand" };
const bag_rule_dy = 6;
const bag_mark_dx = 6;
const bag_mark_dy = 18;
const lift_px = 4;
const shadow_dy = 14;
const bag_about_dy = 11;
const bag_about_rows = 3;
const bag_grid_bottom = inset + Bag.grid_y + (Bag.grid_rows - 1) * Bag.pitch + Bag.slot_px;
// a stack's digit sits in its slot's lower right corner, over the icon, shadow inside the rim
const count_dx = Bag.slot_px - 7;
const count_dy = Bag.slot_px - art.font.cap - 2;

pub const bag_size: motion.Size = .{
    .w = 2 * inset + Bag.inner_w,
    .h = plate.even(bag_grid_bottom + inset - 2),
};

const blade_names = [combat.blades][]const u8{
    "Sword", "Greatsword", "Saber", "Moon sword", "Fallow", "Dreck",
};

// what the bag's item line says of a thing: its name and the about wrapped beside the grid
const Line = struct { name: []const u8, about: []const u8 = "" };

const item_lines = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: std.enums.EnumArray(items.Item, Line) = undefined;
    const space: fit.Space = .{ .w = Bag.line_w, .edge = 0 };
    for (std.enums.values(items.Item)) |it| {
        const i = items.info.get(it);
        out.set(it, .{ .name = i.name, .about = space.wrap(i.about, .{}, null, bag_about_rows) });
    }
    break :blk out;
};

fn line_of(thing: Bag.Thing) Line {
    return switch (thing) {
        .item => |it| item_lines.get(it),
        .weapon => |w| if (combat.is_scroll(w))
            item_lines.get(scroll_item(w))
        else
            .{ .name = blade_names[@backingInt(w)] },
    };
}

fn about_rows(about: []const u8) usize {
    return if (about.len == 0) 0 else std.mem.count(u8, about, "\n") + 1;
}

// FIXME: items' scroll field inverted by a search per call that ends in unreachable (a weapon
// that is no scroll is undefined behaviour in a release build): a comptime table in
// items.zig beside ring_of, which inverts ring the same way
fn scroll_item(w: combat.Weapon) items.Item {
    for (std.enums.values(items.Item)) |it| if (items.info.get(it).scroll == w) return it;
    unreachable;
}

const ordinals = [_][]const u8{ "1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th" };
const left_where = blk: {
    var out: [Bag.left_n][]const u8 = undefined;
    for (&out, 0..) |*w, k| w.* = std.fmt.comptimePrint("Left hand, slot {d}", .{k + 1});
    break :blk out;
};
const right_where = blk: {
    var out: [Bag.right_n][]const u8 = undefined;
    for (&out, ordinals) |*w, o| w.* = "Right hand, " ++ o;
    break :blk out;
};

fn where_of(p: u8) []const u8 {
    return switch (Bag.row_of(p)) {
        .left => left_where[Bag.index_in_row(p)],
        .right => right_where[Bag.index_in_row(p)],
        .grid => "",
    };
}

const menu_row = art.plate.key_h + 2;
const menu_col_gap = 10;

const menu_label_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: u16 = 0;
    for (controls.menu_groups) |g| for (g.entries) |e| {
        w = @max(w, text.line_px(e.label));
    };

    break :blk w + 5;
};

const menu_col_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: [controls.menu_groups.len]u16 = @splat(0);
    for (controls.menu_groups, &w) |g, *cw| for (g.entries) |e| {
        const keys = @max(keycaps.caps_px(e, .world, false), keycaps.caps_px(e, .world, true));
        cw.* = @max(cw.*, menu_label_w + keys);
    };

    break :blk w;
};

const menu_entries: u32 = @max(
    controls.menu_groups[0].entries.len,
    controls.menu_groups[1].entries.len,
);
const menu_head_dy = inset + 3;
const menu_rows_dy = menu_head_dy + art.font.line + 3;
const menu_rule_dy = menu_rows_dy + (menu_entries - 1) * menu_row + art.plate.key_h + 2;
const menu_footer_dy = menu_rule_dy + 4;
pub const menu_size: motion.Size = .{
    .w = plate.even(2 * inset + menu_col_w[0] + menu_col_gap + menu_col_w[1]),
    .h = plate.even(menu_footer_dy + art.plate.key_h + inset - 2),
};

pub fn draw(out: []art.Sprite, game: *const Game, look: View, view: [2]f32) usize {
    var n: usize = 0;
    if (game.ui.bag.shape(bag_size) != null) n += bag(out[n..], game, view);

    if (game.ui.talk.shape(talk_size) != null) n += talk_box(out[n..], game, view);

    if (game.ui.menu.shape(menu_size) != null) n += controls_menu(out[n..], game, look, view);
    return n;
}

fn controls_menu(out: []art.Sprite, game: *const Game, look: View, view: [2]f32) usize {
    const w = &game.ui.menu;
    const at = plate.window(out, w.*, menu_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!w.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, "Controls", false);
    var col_x = at.x + inset;
    for (controls.menu_groups, menu_col_w) |g, cw| {
        n += lettering.text_at(out[n..], g.title, col_x, at.y + menu_head_dy, .{ .plain = .gild });
        for (g.entries, 0..) |e, r| {
            const y = at.y + menu_rows_dy + @as(f32, @floatFromInt(r * menu_row));
            n += lettering.text_at(out[n..], e.label, col_x, y + 1, .{});
            n += keycaps.caps(out[n..], e, .world, look.pad_glyphs, col_x + menu_label_w, y);
        }
        col_x += @floatFromInt(cw + menu_col_gap);
    }

    const rule_w = menu_size.w - 2 * rule_inset;
    n += plate.rule(out[n..], at.x + rule_inset, at.y + menu_rule_dy, rule_w);
    const y = at.y + menu_footer_dy;
    n += footer(out[n..], &controls.menu_footer, .menu, look.pad_glyphs, at.x + inset, y);
    return n;
}

fn footer(
    out: []art.Sprite,
    entries: []const controls.Entry,
    ctx: pad.Context,
    glyphs: bool,
    x0: f32,
    y: f32,
) usize {
    var n: usize = 0;
    var x = x0;
    for (entries) |e| {
        n += keycaps.caps(out[n..], e, ctx, glyphs, x, y);
        x += @floatFromInt(keycaps.caps_px(e, ctx, glyphs) + footer_label_gap);
        n += lettering.text_at(out[n..], e.label, x, y + 1, .{});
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
    const ix = at.x + inset;
    const iy = at.y + inset;
    const gild: lettering.Ink = .{ .plain = .gild };
    n += lettering.text_at(out[n..], bag_hands_heads[0], ix, iy, gild);
    const right_w: f32 = @floatFromInt(text.bold_px(bag_hands_heads[1]));
    n += lettering.text_at(out[n..], bag_hands_heads[1], ix + Bag.inner_w - right_w, iy, gild);
    const rule_w = bag_size.w - 2 * rule_inset;
    n += plate.rule(out[n..], at.x + rule_inset, iy + Bag.grid_y - bag_rule_dy, rule_w);

    const inv = &game.inventory;
    const bg = &game.bag;
    const cursor = &game.ui.cursor;
    for (0..Bag.places) |i| {
        const p: u8 = @intCast(i);
        const row = Bag.row_of(p);
        const k = Bag.index_in_row(p);
        if (row == .right and k >= inv.right.len) continue;
        const px = Bag.px_of(p);
        const sx = ix + @as(f32, @floatFromInt(px[0]));
        const sy = iy + @as(f32, @floatFromInt(px[1]));
        out[n] = art.hud(sx, sy, art.items.slot);
        n += 1;
        const mark: ?usize = switch (row) {
            .left => if (k == inv.left_at) 2 else @intFromBool(inv.left[k] != null),
            .right => if (inv.right.order[k] == game.player.weapon) 2 else 1,
            .grid => null,
        };
        if (mark) |m| {
            out[n] = art.hud(sx + bag_mark_dx, sy + bag_mark_dy, art.items.pips[m]);
            n += 1;
        }
        if (bg.lift == p) continue;
        const thing = Bag.thing_at(inv, p) orelse continue;
        const hopping = p == bg.at and cursor.used < motion.hop_ticks;
        const hop: f32 = @floatFromInt(@intFromBool(hopping));
        const count = if (Bag.food_index(inv, p)) |f| inv.count[f] else 0;
        n += thing_px(out[n..], thing, count, sx, sy, hop);
    }

    const cpx = Bag.px_of(bg.at);
    const cursor_x = ix + @as(f32, @floatFromInt(cpx[0] + cursor.dx));
    const cursor_y = iy + @as(f32, @floatFromInt(cpx[1] + cursor.dy));
    const breathe: f32 = @floatFromInt(game.tick / motion.breathe_ticks % 2);
    const lo = -2 - breathe;
    const hi = tile_px + cursor_gap - art.cursor_px + breathe;
    const corners = [4][2]f32{ .{ lo, lo }, .{ hi, lo }, .{ lo, hi }, .{ hi, hi } };
    for (art.cursor, corners) |cell, o| {
        out[n] = art.hud(cursor_x + o[0], cursor_y + o[1], cell);
        n += 1;
    }

    const shown = if (bg.lift) |from| Bag.thing_at(inv, from) else Bag.thing_at(inv, bg.at);
    if (bg.lift != null) if (shown) |thing| {
        const shadow = art.ground_shadow[@intFromBool(thing == .item)];
        out[n] = art.hud(cursor_x, cursor_y + shadow_dy, shadow);
        n += 1;
        n += thing_px(out[n..], thing, 0, cursor_x, cursor_y, lift_px);
    };
    if (shown) |thing| {
        const l = line_of(thing);
        const lx = ix + Bag.line_x;
        const ly = iy + Bag.grid_y + 2;
        n += lettering.text_at(out[n..], l.name, lx, ly, gild);
        n += lettering.text_at(out[n..], l.about, lx, ly + bag_about_dy, .{});
        const rows: f32 = @floatFromInt(about_rows(l.about));
        const where = where_of(bg.lift orelse bg.at);
        const where_y = ly + bag_about_dy + rows * art.font.line;
        if (where.len > 0) n += lettering.text_at(out[n..], where, lx, where_y, .{});
    }
    return n;
}

// a thing in its slot: an item with its stack's count over the corner, a right hand class
// by its sign
fn thing_px(out: []art.Sprite, thing: Bag.Thing, count: u8, x: f32, y: f32, lift: f32) usize {
    switch (thing) {
        .item => |it| {
            const n = hud.stack(out, x, y, it, 0, lift);
            if (count <= 1) return n;
            const digit = [1]u8{'0' + @as(u8, @min(count, 9))};
            return n + lettering.text_at(out[n..], &digit, x + count_dx, y + count_dy - lift, .{});
        },
        .weapon => |wp| {
            out[0] = art.hud(x, y - lift, art.weapon_sign[@backingInt(wp)][0]);
            return 1;
        },
    }
}

fn talk_box(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.talk;
    const size = talk_size;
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
        const scroll: u8 = if (turn_tick < motion.dip_ticks)
            0
        else
            (turn_tick - motion.dip_ticks + 1) * motion.scroll_px;
        const style: lettering.Ink = .{ .tick = game.tick, .scroll = scroll };
        n += lettering.text_at(out[n..], old, text_x, text_y, style);
        n += arrow(out[n..], at, size.w, @intFromBool(turn_tick < motion.dip_ticks));
        return n;
    }

    const page = talk.speech.pages[talk.page];
    const typing: lettering.Typing = .{
        .ticks = talk.ticks,
        .voice = talk.speech.voice,
        .pace = talk.speech.pace(),
    };

    const style: lettering.Ink = .{ .tick = game.tick, .typing = typing };
    n += lettering.text_at(out[n..], page, text_x, text_y, style);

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
    var g = Game.init(&overworld.baked);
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

// the bag opens only with no talk and no menu, and Esc in it is its back key, so the windows
// ready at once are the talk under the menu, or the bag alone
test "windows: the ones ready at once stay under scene.max_ui, inside the narrowest view" {
    for ([_]bool{ false, true }) |glyphs| {
        try all_windows(glyphs, .{ .talk = .{ .open = true }, .menu = .{ .open = true } });
        try all_windows(glyphs, .{ .bag = .{ .open = true } });
    }
}

fn all_windows(glyphs: bool, open: motion.State) !void {
    var g = Game.init(&overworld.baked);
    const look: View = .{ .pad_glyphs = glyphs };
    _ = g.inventory.add(.lantern, 1);
    for (0..items.bag_slots) |_| _ = g.inventory.add(.apple, 9);
    const all = dialogue.signs ++ [_]dialogue.Speech{ dialogue.princess, dialogue.vending_empty };
    var most: usize = 0;
    for (all, 0..) |sp, i| for (sp.pages, 0..) |page, k| if (page.len > most) {
        most = page.len;
        g.talk = .{ .speech = &all[i], .page = @intCast(k), .ticks = 10_000, .wait = 0 };
    };
    g.ui = open;
    g.ui.hud.toast_t = motion.toast_in;
    g.hint_t = motion.toast_in;
    var buf: [scene.max_ui]art.Sprite = undefined;
    const view = [2]f32{ talk_w + 2 * talk_edge, scene.view_h };
    const h = hud.draw(&buf, &g, false, view[1]);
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
    var g = Game.init(&overworld.baked);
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
        const wave_ticks = lettering.wave_every * lettering.wave_step;
        for (0..dialogue.type_ticks(page, sp.pace()) + wave_ticks) |t| {
            g.talk = .{ .speech = sp, .page = @intCast(k), .ticks = @intCast(t), .wait = 0 };
            g.tick = @intCast(t);
            try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
        }
    };
    g.ui.talk = .{};
    _ = g.inventory.add(.lantern, 1);
    while (g.inventory.add(.apple, 9) and g.inventory.add(.soda, 9)) {}
    for ([_]items.Item{ .moon_ring, .plated_ring, .blood_ring, .animal_ring }) |it| {
        _ = g.inventory.add(it, 1);
    }
    for ([_]items.Item{ .thunder_scroll, .fire_scroll }) |it| _ = g.inventory.add(it, 1);
    g.ui.bag = .{ .open = true };
    for ([_]bool{ false, true }) |glyphs| for (0..Bag.places) |p| {
        look = .{ .pad_glyphs = glyphs };
        g.bag = .{ .at = @intCast(p) };
        try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
        g.bag.lift = @intCast(p);
        if (Bag.thing_at(&g.inventory, g.bag.lift.?) == null) continue;
        try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
    };
    look = .{};
    g.ui.bag = .{};
    g.ui.menu = .{ .open = true };
    for ([_]bool{ false, true }) |glyphs| {
        look = .{ .pad_glyphs = glyphs };
        try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
    }
    g.ui.hud.toast_t = motion.toast_in;
    g.ui.hud.toast_n = 9;
    for (std.enums.values(items.Item)) |it| {
        g.ui.hud.toast_item = @backingInt(it);
        try text_inside(buf[0..hud.toast(&buf, &g, scene.view_h)], &inks);
    }
}

test "the toast with the bag out sits below the bag's slots, clear of the whole bag at 180" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    g.ui.hud.toast_t = motion.toast_in;
    g.ui.hud.toast_n = 9;
    g.ui.bag = .{ .open = true };
    var buf: [64]art.Sprite = undefined;
    for ([_]f32{ min_view_h, scene.view_h }) |view_h| {
        const list = buf[0..hud.toast(&buf, &g, view_h)];
        var top: f32 = view_h;
        for (list) |s| top = @min(top, s.y);
        const plate_bottom = @floor(view_h / 2) - @as(f32, @floatFromInt(bag_size.h / 2)) +
            @as(f32, @floatFromInt(bag_size.h));
        try t.expect(top >= plate_bottom - inset);
        if (view_h == scene.view_h) try t.expect(top >= plate_bottom);
    }
    g.ui.bag = .{};
    var top: f32 = scene.view_h;
    for (buf[0..hud.toast(&buf, &g, scene.view_h)]) |s| top = @min(top, s.y);
    try t.expect(top < scene.view_h / 2);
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
    if (talk_w + 2 * talk_edge > scene.min_view_w) @compileError("the talk window off its edges");
    if (talk_w - 2 * inset < dialogue.width) @compileError("a talk row wider than the window");
    for ([_]motion.Size{ bag_size, menu_size }) |sz| {
        if (sz.w + 2 > scene.min_view_w or sz.h + tab_overhang + 2 > min_view_h) {
            @compileError("a window bigger than the smallest view");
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
        if (plate.tab_dx + face_w + 4 > talk_w) {
            @compileError("a tab wider than its window: " ++ label);
        }
    }

    const bag_space = plate.inner(bag_size);
    const bag_pen = plate.in_inner(inset, inset);
    const gild: fit.Look = .{ .plain = .gild };
    bag_space.require_at(bag_pen[0], bag_pen[1], bag_hands_heads[0], gild, "bag hands head");
    const right_head_x = bag_pen[0] + Bag.inner_w - text.bold_px(bag_hands_heads[1]);
    bag_space.require_at(right_head_x, bag_pen[1], bag_hands_heads[1], gild, "bag hands head");
    if (text.bold_px(bag_hands_heads[0]) + 4 > Bag.right_x) @compileError("hands heads meet");
    const line_x = bag_pen[0] + Bag.line_x;
    const line_y = bag_pen[1] + Bag.grid_y + 2;
    var lines: []const Line = &.{};
    for (item_lines.values) |l| lines = lines ++ .{l};
    for (blade_names) |name| lines = lines ++ .{Line{ .name = name }};
    for (lines) |l| {
        bag_space.require_at(line_x, line_y, l.name, gild, "item name");
        bag_space.require_at(line_x, line_y + bag_about_dy, l.about, .{}, "item about");
        const rows = about_rows(l.about);
        const where_y = line_y + bag_about_dy + rows * art.font.line;
        for (left_where ++ right_where) |where| {
            bag_space.require_at(line_x, where_y, where, .{}, "item where");
        }
    }
    const slot_space: fit.Space = .{ .w = Bag.slot_px, .h = Bag.slot_px };
    for ("23456789") |digit| slot_space.require_at(count_dx, count_dy, &.{digit}, .{}, "count");

    const menu_space = plate.inner(menu_size);
    var col_x: i32 = plate.in_inner(inset, 0)[0];
    for (controls.menu_groups, menu_col_w) |g, cw| {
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
        for (controls.menu_footer) |e| {
            x += keycaps.caps_px(e, .menu, glyphs) + footer_label_gap;
            menu_space.require_at(x, y, e.label, .{}, "menu footer");
            x += text.line_px(e.label) + footer_item_gap;
        }
    }
}
