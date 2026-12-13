//! the windows: the bag, the dialogue box and the controls menu
// the windows over the world drawn in order; the bag, the talk box and the controls menu have a
// file each, their shared sizes stay here

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const View = @import("../../View.zig");
const dialogue = @import("../../ui/dialogue.zig");
const Talk = @import("../../ui/dialogue/Talk.zig");
const reactions = @import("../../ui/dialogue/reactions.zig");
const interactables = @import("../../entities/interactables.zig");
const Form = @import("../../player/Form.zig");
const text = @import("../../ui/text.zig");
const Strings = @import("../../ui/text/Strings.zig");
const motion = @import("../../ui/motion.zig");
const Bag = @import("../../ui/Bag.zig");
const Inventory = @import("../../player/Inventory.zig");
const combat = @import("../../fight/combat.zig");
const controls = @import("../../input/controls.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const keycaps = @import("keycaps.zig");
const hud = @import("hud.zig");
const scene = @import("../scene.zig");
const ui_bag = @import("bag.zig");
const ui_talk = @import("talk.zig");
const ui_controls = @import("controls.zig");

pub const footer_label_gap = 3;
pub const footer_item_gap = 10;

pub const talk_text_dy = plate.inset + 1;

pub const talk_w = 316;
pub const talk_edge = 2;
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const art_sheet = @import("../../art/base/sheet.zig");
const engine = @import("engine");
const items = @import("../../items.zig");
const tab_overhang = art_hud.plate.tab_h;

const talk_text_h = (dialogue.rows - 1) * art_font.line + art_font.cap + art_font.descender;
const talk_h = plate.even(talk_text_dy + talk_text_h + 10);
pub const talk_size: motion.Size = .{ .w = talk_w, .h = talk_h };

pub const bag_about_dy = 11;
const bag_about_rows = 3;
const bag_grid_bottom = plate.inset + Bag.grid_y + (Bag.grid_rows - 1) * Bag.pitch + Bag.slot_px;
// a stack's digit sits in its slot's lower right corner, over the icon, shadow inside the rim
pub const count_dx = Bag.slot_px - 7;
pub const count_dy = Bag.slot_px - art_font.cap - 2;

pub const bag_size: motion.Size = .{
    .w = 2 * plate.inset + Bag.inner_w,
    .h = plate.even(bag_grid_bottom + plate.inset - 2),
};

// what the bag's item line says of a thing: its name and the about wrapped beside the grid
pub const Line = struct { name: []const u8, about: []const u8 = "" };

pub const item_lines = item_lines_of(text.lang);

fn item_lines_of(comptime l: *const Strings) std.enums.EnumArray(items.Id, Line) {
    @setEvalBranchQuota(1_000_000);
    var out: std.enums.EnumArray(items.Id, Line) = undefined;
    const space: text.layout.Space = .{ .w = Bag.line_w, .edge = 0 };
    for (std.enums.values(items.Id)) |it| {
        const i = l.items.get(it);
        out.set(it, .{ .name = i.name, .about = space.wrap(i.about, .{}, null, bag_about_rows) });
    }
    return out;
}

pub const left_where = left_where_of(text.lang);
pub const right_where = right_where_of(text.lang);

fn left_where_of(comptime l: *const Strings) [Inventory.quickslots][]const u8 {
    var out: [Inventory.quickslots][]const u8 = undefined;
    for (&out, 0..) |*w, k| w.* = std.fmt.comptimePrint(l.bag.left_slot, .{k + 1});
    return out;
}

fn right_where_of(comptime l: *const Strings) [combat.right_slots][]const u8 {
    var out: [combat.right_slots][]const u8 = undefined;
    for (&out, 0..) |*w, k| w.* = std.fmt.comptimePrint(l.bag.right_slot, .{k + 1});
    return out;
}

pub const menu_row = art_hud.plate.key_h + 2;
pub const menu_col_gap = 10;

// the menu's columns hold the widest of every language (one size for all)
pub const menu_label_w = blk: {
    @setEvalBranchQuota(1_000_000);
    var w: u16 = 0;
    for (text.languages) |l| for (controls.menu_groups_of(l)) |g| for (g.entries) |e| {
        w = @max(w, text.layout.line_px(e.label));
    };

    break :blk w + 5;
};

pub const menu_col_w = blk: {
    @setEvalBranchQuota(1_000_000);
    var w: [controls.menu_groups.len]u16 = @splat(0);
    for (text.languages) |l| for (controls.menu_groups_of(l), &w) |g, *cw| for (g.entries) |e| {
        const keys = @max(keycaps.caps_px(e, .world, false), keycaps.caps_px(e, .world, true));
        cw.* = @max(cw.*, menu_label_w + keys);
    };

    break :blk w;
};

const menu_entries: u32 = @max(
    controls.menu_groups[0].entries.len,
    controls.menu_groups[1].entries.len,
);
pub const menu_head_dy = plate.inset + 3;
pub const menu_rows_dy = menu_head_dy + art_font.line + 3;
pub const menu_rule_dy = menu_rows_dy + (menu_entries - 1) * menu_row + art_hud.plate.key_h + 2;
pub const menu_footer_dy = menu_rule_dy + 4;
pub const menu_size: motion.Size = .{
    .w = plate.even(2 * plate.inset + menu_col_w[0] + menu_col_gap + menu_col_w[1]),
    .h = plate.even(menu_footer_dy + art_hud.plate.key_h + plate.inset - 2),
};

pub fn draw(out: []engine.layout.Sprite, game: *const Game, look: View, view: [2]f32) usize {
    var n: usize = 0;
    if (game.ui.bag.shape(bag_size) != null) n += ui_bag.bag(out[n..], game, view);
    if (game.ui.talk.shape(talk_size) != null) n += ui_talk.talk_box(out[n..], game, view);
    if (game.ui.menu.shape(menu_size) != null) {
        n += ui_controls.controls_menu(out[n..], game, look, view);
    }
    return n;
}

test "talking: every glyph of the page and the label inside the 320 view" {
    var g = Game.init();
    const hello: Talk.Said = .{ .reply = .{ .who = .princess, .form = .human } };
    g.talk = .{ .said = hello, .ticks = 10_000, .wait = 0 };
    g.ui.talk = .{ .open = true };
    var buf: [2048]engine.layout.Sprite = undefined;
    const view = [2]f32{ talk_w + 2 * talk_edge, scene.view_h };
    const cam = overworld.camera(scene.focus(&g, .{}), view);
    const list = scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{});
    var want: usize = 0;
    for (dialogue.princess.pages[0] ++ dialogue.princess.who) |ch| {
        want += @intFromBool(art_font.glyph_index(ch) != null);
    }
    var glyphs: usize = 0;
    for (list) |s| {
        if (!@as(
            engine.layout.Size,
            @bitCast(s.size),
        ).screen or !art_font.is_glyph(s.cell)) continue;
        try std.testing.expect(s.x >= 0 and s.x + 8 <= view[0]);
        try std.testing.expect(s.y >= 0 and s.y + art_font.line <= view[1]);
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

// every speech the game can say, by its handle
const every_said = blk: {
    var out: []const Talk.Said = &.{};
    for (std.enums.values(interactables.Text)) |text_id| {
        out = out ++ [_]Talk.Said{.{ .sign = text_id }};
    }
    for (std.enums.values(reactions.Person)) |who| for (std.enums.values(Form.FormId)) |form| {
        out = out ++ [_]Talk.Said{.{ .reply = .{ .who = who, .form = form } }};
    };
    break :blk out[0..out.len].*;
};

fn all_windows(glyphs: bool, open: motion.State) !void {
    var g = Game.init();
    const look: View = .{ .pad_glyphs = glyphs };
    _ = g.inventory.add(.lantern, 1);
    for (0..Inventory.bag_slots) |_| _ = g.inventory.add(.apple, 9);
    var most: usize = 0;
    for (every_said) |said| for (Talk.speech(.{ .said = said }).pages, 0..) |page, k| {
        if (page.len <= most) continue;
        most = page.len;
        g.talk = .{ .said = said, .page = @intCast(k), .ticks = 10_000, .wait = 0 };
    };
    g.ui = open;
    g.ui.hud.toast_t = motion.toast_in;
    g.hint_t = motion.toast_in;
    var buf: [scene.max_ui]engine.layout.Sprite = undefined;
    const view = [2]f32{ talk_w + 2 * talk_edge, scene.view_h };
    const h = hud.draw(&buf, &g, false, view[1]);
    const w = draw(buf[h..], &g, look, view);
    try std.testing.expect(h + w <= scene.max_ui);
    for (buf[h..][0..w]) |s| {
        try std.testing.expect(s.x >= 0 and s.y >= 0 and s.x < view[0] and s.y < view[1]);
        if (art_font.is_glyph(s.cell)) try std.testing.expect(s.x + 8 <= view[0]);
    }
}

test "windows: every glyph inside its plate, tab or keycap, typing, waving, by the arrow" {
    var inks: Inks = .{};
    defer inks.map.deinit(std.testing.allocator);
    var buf: [scene.max_ui]engine.layout.Sprite = undefined;
    var look: View = .{};
    const view = [2]f32{ talk_w + 2 * talk_edge, scene.view_h };
    var g = Game.init();
    const tall = comptime blk: {
        const y_advance = art_font.upright[art_font.glyph_index('y').?] + text.gap;
        const row: [@as(u16, dialogue.width) / y_advance]u8 =
            @splat('y');
        break :blk row ++ "\n" ++ row ++ "\n" ++ row;
    };
    const sign = dialogue.signs.values[0];
    const full: dialogue.Speech = .{
        .who = "Sign",
        .voice = .machine,
        .speaker = sign.speaker,
        .pages = &.{ tall, "y" },
    };
    var shown: [every_said.len + 1]ui_talk.Shown = undefined;
    for (every_said, shown[0..every_said.len]) |said, *s| {
        s.* = .{ .talk = .{ .said = said }, .speech = Talk.speech(.{ .said = said }) };
    }
    shown[every_said.len] = .{ .talk = .{ .said = .{ .sign = .east_road } }, .speech = &full };
    g.ui.talk = .{ .open = true };
    for (shown) |s| for (s.speech.pages, 0..) |page, k| {
        const wave_ticks = lettering.wave_every * lettering.wave_step;
        for (0..dialogue.type_ticks(page, s.speech.pace()) + wave_ticks) |t| {
            var talk = s.talk;
            talk.page = @intCast(k);
            talk.ticks = @intCast(t);
            talk.wait = 0;
            g.tick = @intCast(t);
            const n = ui_talk.box(&buf, &g, view, .{ .talk = talk, .speech = s.speech });
            try text_inside(buf[0..n], &inks);
        }
    };
    g.ui.talk = .{};
    _ = g.inventory.add(.lantern, 1);
    while (g.inventory.add(.apple, 9) and g.inventory.add(.soda, 9)) {}
    for ([_]items.Id{ .moon_ring, .plated_ring, .blood_ring, .animal_ring }) |it| {
        _ = g.inventory.add(it, 1);
    }
    for ([_]items.Id{ .thunder_scroll, .fire_scroll }) |it| _ = g.inventory.add(it, 1);
    g.ui.bag = .{ .open = true };
    for ([_]bool{ false, true }) |glyphs| for (0..Bag.places) |p| {
        look = .{ .pad_glyphs = glyphs };
        g.windows.bag = .{ .at = @intCast(p) };
        try text_inside(buf[0..draw(&buf, &g, look, view)], &inks);
        g.windows.bag.lift = @intCast(p);
        if (Bag.thing_at(&g.inventory, g.windows.bag.lift.?) == null) continue;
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
    for (std.enums.values(items.Id)) |it| {
        g.ui.hud.toast_item = @backingInt(it);
        try text_inside(buf[0..hud.toast(&buf, &g, scene.view_h)], &inks);
    }
}

test "the toast with the bag out sits below the bag's slots, clear of the whole bag at 180" {
    const t = std.testing;
    var g = Game.init();
    g.ui.hud.toast_t = motion.toast_in;
    g.ui.hud.toast_n = 9;
    g.ui.bag = .{ .open = true };
    var buf: [64]engine.layout.Sprite = undefined;
    for ([_]f32{ engine.frame.min_view_h, scene.view_h }) |view_h| {
        const list = buf[0..hud.toast(&buf, &g, view_h)];
        var top: f32 = view_h;
        for (list) |s| top = @min(top, s.y);
        const plate_bottom = @floor(view_h / 2) - @as(f32, @floatFromInt(bag_size.h / 2)) +
            @as(f32, @floatFromInt(bag_size.h));
        try t.expect(top >= plate_bottom - plate.inset);
        if (view_h == scene.view_h) try t.expect(top >= plate_bottom);
    }
    g.ui.bag = .{};
    var top: f32 = scene.view_h;
    for (buf[0..hud.toast(&buf, &g, scene.view_h)]) |s| top = @min(top, s.y);
    try t.expect(top < scene.view_h / 2);
}

fn text_inside(list: []const engine.layout.Sprite, inks: *Inks) !void {
    const P = art_hud.plate;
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
        if (s.cell == art_hud.next_arrow) arrow_ink = try inks.at(s);
        if (s.cell == P.top[0] or s.cell == P.glint[0]) {
            const end = try next_piece(rest, P.bottom[2]);
            const rim = plate.rim;
            boxes[n] = .{
                s.x + rim.left,
                s.y + rim.top,
                end.x + P.right_in - rim.right,
                end.y + engine.layout.tile_px - 2 - rim.bottom,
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
        const static = std.mem.indexOfScalar(u32, &art_hud.static, s.cell) != null;
        if (!art_font.is_glyph(s.cell) and !static) continue;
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

fn next_piece(list: []const engine.layout.Sprite, c: u32) !engine.layout.Sprite {
    for (list) |s| if (s.cell == c) return s;
    return error.NoPiece;
}

const Inks = struct {
    map: std.AutoHashMapUnmanaged(u32, [4]f32) = .empty,

    fn at(self: *Inks, s: engine.layout.Sprite) ![4]f32 {
        const got = try self.map.getOrPut(std.testing.allocator, s.cell);
        if (!got.found_existing) {
            const c: engine.layout.Cell = @bitCast(s.cell);
            const left = @as(usize, c.tx) * engine.layout.tile_px;
            const top = @as(usize, c.ty) * engine.layout.tile_px;
            var b = [4]f32{ engine.layout.tile_px, engine.layout.tile_px, 0, 0 };
            for (0..engine.layout.tile_px) |y| for (0..engine.layout.tile_px) |x| {
                if (art_sheet.pixel(left + x, top + y) == 0) continue;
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
    if (talk_w - 2 * plate.inset < dialogue.width) @compileError(
        "a talk row wider than the window",
    );
    for ([_]motion.Size{ bag_size, menu_size }) |sz| {
        if (sz.w + 2 > scene.min_view_w or sz.h + tab_overhang + 2 > engine.frame.min_view_h) {
            @compileError("a window bigger than the smallest view");
        }
    }
    if (talk_size.h + tab_overhang + 2 > engine.frame.min_view_h) @compileError(
        "the talk window too high",
    );

    for (text.languages) |l| talk_fits(l);

    for (text.languages) |l| bag_fits(l);
    const slot_space: text.layout.Space = .{ .w = Bag.slot_px, .h = Bag.slot_px };
    for ("23456789") |digit| slot_space.require_at(count_dx, count_dy, &.{digit}, .{}, "count");

    for (text.languages) |l| menu_fits(l);
}

// the controls menu of a language inside its window: titles, labels, the footer
fn menu_fits(comptime l: *const Strings) void {
    const menu_space = plate.inner(menu_size);
    var col_x: i32 = plate.in_inner(plate.inset, 0)[0];
    for (controls.menu_groups_of(l), menu_col_w) |g, cw| {
        const head_y = plate.in_inner(0, menu_head_dy)[1];
        menu_space.require_at(col_x, head_y, g.title, .{ .plain = .gild }, "menu title");
        for (g.entries, 0..) |e, r| {
            const y = plate.in_inner(0, menu_rows_dy + r * menu_row + 1)[1];
            menu_space.require_at(col_x, y, e.label, .{}, "menu label");
        }
        col_x += cw + menu_col_gap;
    }

    for ([_]bool{ false, true }) |glyphs| {
        var x: i32 = plate.in_inner(plate.inset, 0)[0];
        const y = plate.in_inner(0, menu_footer_dy + 1)[1];
        for (controls.menu_footer_of(l)) |e| {
            x += keycaps.caps_px(e, .menu, glyphs) + footer_label_gap;
            menu_space.require_at(x, y, e.label, .{}, "menu footer");
            x += text.layout.line_px(e.label) + footer_item_gap;
        }
    }
}

// every bag line of a language inside the bag: hands heads, item names and abouts, where lines
fn bag_fits(comptime l: *const Strings) void {
    const bag_space = plate.inner(bag_size);
    const bag_pen = plate.in_inner(plate.inset, plate.inset);
    const gild: text.Look = .{ .plain = .gild };
    bag_space.require_at(bag_pen[0], bag_pen[1], l.bag.left_hand, gild, "bag hands head");
    const right_head_px = text.layout.line_px_from(l.bag.right_hand, .bold);
    const right_head_x = bag_pen[0] + Bag.inner_w - right_head_px;
    bag_space.require_at(right_head_x, bag_pen[1], l.bag.right_hand, gild, "bag hands head");
    const left_head_px = text.layout.line_px_from(l.bag.left_hand, .bold);
    if (left_head_px + 4 > Bag.right_x) @compileError("hands heads meet");
    const line_x = bag_pen[0] + Bag.line_x;
    const line_y = bag_pen[1] + Bag.grid_y + 2;
    var lines: []const Line = &.{};
    for (item_lines_of(l).values) |line| lines = lines ++ .{line};
    for (l.bag.blades) |name| lines = lines ++ .{Line{ .name = name }};
    for (lines) |line| {
        bag_space.require_at(line_x, line_y, line.name, gild, "item name");
        bag_space.require_at(line_x, line_y + bag_about_dy, line.about, .{}, "item about");
        const rows = ui_bag.about_rows(line.about);
        const where_y = line_y + bag_about_dy + rows * art_font.line;
        for (left_where_of(l) ++ right_where_of(l)) |where| {
            bag_space.require_at(line_x, where_y, where, .{}, "item where");
        }
    }
}

// every talk page and tab label of a language inside its window
fn talk_fits(comptime l: *const Strings) void {
    const talk_space = plate.inner(talk_size);
    const talk_at = plate.in_inner(plate.inset, talk_text_dy);
    const speeches = dialogue.signs_of(l).values ++ reactions.replies_of(l);
    const talk_look: text.Look = .{ .drop = true };
    for (speeches) |speech| for (speech.pages) |page| {
        talk_space.require_at(talk_at[0], talk_at[1], page, talk_look, "talk page");
    };

    const tab_face_h = art_hud.plate.tab_h - 5;
    const labels = [_][]const u8{ l.bag.tab, l.controls.tab };
    for (labels ++ tab_names(speeches)) |label| {
        const face_w = text.layout.line_px_from(label, .bold) + 2 * plate.tab_pad - 4;
        const face: text.layout.Space = .{ .w = face_w, .h = tab_face_h, .edge = 0 };
        face.require_at(plate.tab_pad - 2, 0, label, .{ .plain = .gild }, "tab label");
        if (plate.tab_dx + face_w + 4 > talk_w) {
            @compileError("a tab wider than its window: " ++ label);
        }
    }
}
