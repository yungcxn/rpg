//! the windows: the bag, the dialogue box and the controls menu
// the windows over the world drawn in order; the bag, the talk box and the controls menu have a
// file each, their shared sizes stay here

const std = @import("std");
const overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const View = @import("../../View.zig");
const ui_dialogue = @import("../../ui/dialogue.zig");
const UiDialogueTalk = @import("../../ui/dialogue/Talk.zig");
const ui_dialogue_reactions = @import("../../ui/dialogue/reactions.zig");
const EntitiesOnlooker = @import("../../entities/Onlooker.zig");
const entities_interactables = @import("../../entities/interactables.zig");
const fight_forms = @import("../../fight/forms.zig");
const ui_text = @import("../../ui/text.zig");
const UiTextStrings = @import("../../ui/text/Strings.zig");
const ui_motion = @import("../../ui/motion.zig");
const UiBag = @import("../../ui/Bag.zig");
const PlayerInventory = @import("../../player/Inventory.zig");
const fight_combat = @import("../../fight/combat.zig");
const ui_controls_menu = @import("../../ui/controls_menu.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const keycaps = @import("keycaps.zig");
const hud = @import("hud.zig");
const camera = @import("../camera.zig");
const bag = @import("bag.zig");
const talk = @import("talk.zig");
const controls = @import("controls.zig");
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const art_base_sheet = @import("../../art/base/sheet.zig");
const engine_frame = @import("engine:frame.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const items = @import("../../items.zig");

pub const footer_label_gap = 3;
pub const footer_item_gap = 10;

pub const talk_text_dy = plate.inset + 1;

pub const talk_w = 316;
pub const talk_edge = 2;
const tab_overhang = art_hud.plate.tab_h;

const talk_text_h = (ui_dialogue.rows - 1) * art_font.line + art_font.cap + art_font.descender;
const talk_h = plate.even(talk_text_dy + talk_text_h + 10);
pub const talk_size: ui_motion.Size = .{ .w = talk_w, .h = talk_h };

pub const bag_about_dy = 11;
const bag_about_rows = 3;
const bag_grid_bottom =
    plate.inset + UiBag.grid_y + (UiBag.grid_rows - 1) * UiBag.pitch + UiBag.slot_px;
// a stack's digit sits in its slot's lower right corner, over the icon, shadow inside the rim
pub const count_dx = UiBag.slot_px - 7;
pub const count_dy = UiBag.slot_px - art_font.cap - 2;

pub const bag_size: ui_motion.Size = .{
    .w = 2 * plate.inset + UiBag.inner_w,
    .h = plate.even(bag_grid_bottom + plate.inset - 2),
};

// what the bag's item line says of a thing: its name and the about wrapped beside the grid
pub const Line = struct { name: []const u8, about: []const u8 = "" };

pub const item_lines = item_lines_of(ui_text.lang);

fn item_lines_of(comptime lang: *const UiTextStrings) std.enums.EnumArray(items.Id, Line) {
    @setEvalBranchQuota(1_000_000);
    var out: std.enums.EnumArray(items.Id, Line) = undefined;
    const space: ui_text.layout.Space = .{ .w = UiBag.line_w, .edge = 0 };
    for (std.enums.values(items.Id)) |item| {
        const words = lang.item_texts.get(item);
        const about = space.wrap(words.about, .{}, null, bag_about_rows);
        out.set(item, .{ .name = words.name, .about = about });
    }
    return out;
}

pub const left_where = left_where_of(ui_text.lang);
pub const right_where = right_where_of(ui_text.lang);

fn left_where_of(comptime lang: *const UiTextStrings) [PlayerInventory.quickslots][]const u8 {
    var out: [PlayerInventory.quickslots][]const u8 = undefined;
    for (&out, 0..) |*where, slot| {
        where.* = std.fmt.comptimePrint(lang.bag.left_slot, .{slot + 1});
    }
    return out;
}

fn right_where_of(comptime lang: *const UiTextStrings) [fight_combat.right_slots][]const u8 {
    var out: [fight_combat.right_slots][]const u8 = undefined;
    for (&out, 0..) |*where, slot| {
        where.* = std.fmt.comptimePrint(lang.bag.right_slot, .{slot + 1});
    }
    return out;
}

pub const menu_row = art_hud.plate.key_h + 2;
pub const menu_col_gap = 10;

// the menu's columns hold the widest of every language (one size for all)
pub const menu_label_w = blk: {
    @setEvalBranchQuota(1_000_000);
    var width: u16 = 0;
    for (ui_text.languages) |lang| for (ui_controls_menu.menu_groups_of(lang)) |group| {
        for (group.entries) |entry| width = @max(width, ui_text.layout.line_px(entry.label));
    };

    break :blk width + 5;
};

pub const menu_col_w = blk: {
    @setEvalBranchQuota(1_000_000);
    var widths: [ui_controls_menu.menu_groups.len]u16 = @splat(0);
    for (ui_text.languages) |lang| for (ui_controls_menu.menu_groups_of(
        lang,
    ), &widths) |group, *width| {
        for (group.entries) |entry| {
            const keys_w = keycaps.caps_px(entry, .world, false);
            const glyphs_w = keycaps.caps_px(entry, .world, true);
            width.* = @max(width.*, menu_label_w + @max(keys_w, glyphs_w));
        }
    };

    break :blk widths;
};

const menu_entries: u32 = @max(
    ui_controls_menu.menu_groups[0].entries.len,
    ui_controls_menu.menu_groups[1].entries.len,
);
pub const menu_head_dy = plate.inset + 3;
pub const menu_rows_dy = menu_head_dy + art_font.line + 3;
pub const menu_rule_dy = menu_rows_dy + (menu_entries - 1) * menu_row + art_hud.plate.key_h + 2;
pub const menu_footer_dy = menu_rule_dy + 4;
pub const menu_size: ui_motion.Size = .{
    .w = plate.even(2 * plate.inset + menu_col_w[0] + menu_col_gap + menu_col_w[1]),
    .h = plate.even(menu_footer_dy + art_hud.plate.key_h + plate.inset - 2),
};

pub fn draw(
    out: []engine_shaders_layout.Sprite,
    game: *const Game,
    look: View,
    view: [2]f32,
) usize {
    var n: usize = 0;
    if (game.ui.bag.shape(bag_size) != null) n += bag.bag(out[n..], game, view);
    if (game.ui.talk.shape(talk_size) != null) {
        n += talk.talk_box(out[n..], game.talk, &game.ui.talk, game.tick, view);
    }
    if (game.ui.menu.shape(menu_size) != null) {
        n += controls.controls_menu(out[n..], &game.ui.menu, look, view);
    }
    return n;
}

test "talking: every glyph of the page and the label inside the 320 view" {
    const scene = @import("../scene.zig");
    var game = Game.init();
    const hello: UiDialogueTalk.Said = .{ .reply = .{ .who = .princess, .form = .human } };
    game.talk = .{ .said = hello, .ticks = 10_000, .wait = 0 };
    game.ui.talk = .{ .open = true };
    var buf: [2048]engine_shaders_layout.Sprite = undefined;
    const view = [2]f32{ talk_w + 2 * talk_edge, camera.view_h };
    const cam = overworld.camera(camera.focus(&game.player, .{}), view);
    const list = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    var want: usize = 0;
    for (ui_dialogue.princess.pages[0] ++ ui_dialogue.princess.who) |ch| {
        want += @intFromBool(art_font.glyph_index(ch) != null);
    }
    var glyphs: usize = 0;
    for (list) |sprite| {
        const size: engine_shaders_layout.Size = @bitCast(sprite.size);
        if (!size.screen or !art_font.is_glyph(sprite.cell)) continue;
        try std.testing.expect(sprite.x >= 0 and sprite.x + 8 <= view[0]);
        try std.testing.expect(sprite.y >= 0 and sprite.y + art_font.line <= view[1]);
        glyphs += 1;
    }
    try std.testing.expectEqual(want, glyphs);
}

// the bag opens only with no talk and no menu, and Esc in it is its back key, so the windows
// ready at once are the talk under the menu, or the bag alone
test "windows: the ones ready at once stay under scene.max_ui, inside the narrowest view" {
    const scene = @import("../scene.zig");
    var buf: [scene.max_ui]engine_shaders_layout.Sprite = undefined;
    for ([_]bool{ false, true }) |glyphs| {
        try all_windows(&buf, glyphs, .{ .talk = .{ .open = true }, .menu = .{ .open = true } });
        try all_windows(&buf, glyphs, .{ .bag = .{ .open = true } });
    }
}

// every speech the game can say, by its handle
const every_said = blk: {
    var out: []const UiDialogueTalk.Said = &.{};
    for (std.enums.values(entities_interactables.Text)) |text_id| {
        out = out ++ [_]UiDialogueTalk.Said{.{ .sign = text_id }};
    }
    const people = std.enums.values(EntitiesOnlooker.Person);
    for (people) |who| for (std.enums.values(fight_forms.Id)) |form| {
        out = out ++ [_]UiDialogueTalk.Said{.{ .reply = .{ .who = who, .form = form } }};
    };
    break :blk out[0..out.len].*;
};

// `buf` the ui's whole room in a frame
fn all_windows(buf: []engine_shaders_layout.Sprite, glyphs: bool, open: ui_motion.State) !void {
    var game = Game.init();
    const look: View = .{ .pad_glyphs = glyphs };
    _ = game.inventory.add(.lantern, 1);
    for (0..PlayerInventory.bag_slots) |_| _ = game.inventory.add(.apple, 9);
    var most: usize = 0;
    for (every_said) |said| for (
        UiDialogueTalk.speech(.{ .said = said }).pages,
        0..,
    ) |page, page_index| {
        if (page.len <= most) continue;
        most = page.len;
        game.talk = .{ .said = said, .page = @intCast(page_index), .ticks = 10_000, .wait = 0 };
    };
    game.ui = open;
    game.ui.hud.toast_t = ui_motion.toast_in;
    game.hint_t = ui_motion.toast_in;
    const view = [2]f32{ talk_w + 2 * talk_edge, camera.view_h };
    const hud_count = hud.draw(buf, &game, false, view[1]);
    const window_count = draw(buf[hud_count..], &game, look, view);
    try std.testing.expect(hud_count + window_count <= buf.len);
    for (buf[hud_count..][0..window_count]) |sprite| {
        try std.testing.expect(sprite.x >= 0);
        try std.testing.expect(sprite.y >= 0);
        try std.testing.expect(sprite.x < view[0]);
        try std.testing.expect(sprite.y < view[1]);
        if (art_font.is_glyph(sprite.cell)) try std.testing.expect(sprite.x + 8 <= view[0]);
    }
}

test "windows: every glyph inside its plate, tab or keycap, typing, waving, by the arrow" {
    const scene = @import("../scene.zig");
    var inks: Inks = .{};
    defer inks.map.deinit(std.testing.allocator);
    var buf: [scene.max_ui]engine_shaders_layout.Sprite = undefined;
    var look: View = .{};
    const view = [2]f32{ talk_w + 2 * talk_edge, camera.view_h };
    var game = Game.init();
    const tall = comptime blk: {
        const y_advance = art_font.upright[art_font.glyph_index('y').?] + ui_text.gap;
        const row: [@as(u16, ui_dialogue.width) / y_advance]u8 =
            @splat('y');
        break :blk row ++ "\n" ++ row ++ "\n" ++ row;
    };
    const sign = ui_dialogue.signs.values[0];
    const full: ui_dialogue.Speech = .{
        .who = "Sign",
        .voice = .machine,
        .speaker = sign.speaker,
        .pages = &.{ tall, "y" },
    };
    var shown: [every_said.len + 1]talk.Shown = undefined;
    for (every_said, shown[0..every_said.len]) |said, *entry| {
        entry.* = .{
            .talk = .{ .said = said },
            .speech = UiDialogueTalk.speech(.{ .said = said }),
        };
    }
    shown[every_said.len] = .{ .talk = .{ .said = .{ .sign = .east_road } }, .speech = &full };
    game.ui.talk = .{ .open = true };
    for (shown) |entry| for (entry.speech.pages, 0..) |page, page_index| {
        const wave_ticks = lettering.wave_every * lettering.wave_step;
        for (0..ui_dialogue.type_ticks(page, entry.speech.pace()) + wave_ticks) |tick| {
            var talk_state = entry.talk;
            talk_state.page = @intCast(page_index);
            talk_state.ticks = @intCast(tick);
            talk_state.wait = 0;
            game.tick = @intCast(tick);
            const n = talk.box(
                &buf,
                &game.ui.talk,
                game.tick,
                view,
                .{ .talk = talk_state, .speech = entry.speech },
            );
            try text_inside(buf[0..n], &inks);
        }
    };
    game.ui.talk = .{};
    _ = game.inventory.add(.lantern, 1);
    while (game.inventory.add(.apple, 9) and game.inventory.add(.soda, 9)) {}
    for ([_]items.Id{ .moon_ring, .plated_ring, .blood_ring, .animal_ring }) |item| {
        _ = game.inventory.add(item, 1);
    }
    for ([_]items.Id{ .thunder_scroll, .fire_scroll }) |item| _ = game.inventory.add(item, 1);
    game.ui.bag = .{ .open = true };
    for ([_]bool{ false, true }) |glyphs| for (0..UiBag.places) |place| {
        look = .{ .pad_glyphs = glyphs };
        game.windows.bag = .{ .at = @intCast(place) };
        try text_inside(buf[0..draw(&buf, &game, look, view)], &inks);
        game.windows.bag.lift = @intCast(place);
        if (UiBag.thing_at(&game.inventory, game.windows.bag.lift.?) == null) continue;
        try text_inside(buf[0..draw(&buf, &game, look, view)], &inks);
    };
    look = .{};
    game.ui.bag = .{};
    game.ui.menu = .{ .open = true };
    for ([_]bool{ false, true }) |glyphs| {
        look = .{ .pad_glyphs = glyphs };
        try text_inside(buf[0..draw(&buf, &game, look, view)], &inks);
    }
    game.ui.hud.toast_t = ui_motion.toast_in;
    game.ui.hud.toast_n = 9;
    for (std.enums.values(items.Id)) |item| {
        game.ui.hud.toast_item = item;
        try text_inside(buf[0..hud.toast(&buf, &game.ui, game.tick, camera.view_h)], &inks);
    }
}

test "the toast with the bag out sits below the bag's slots, clear of the whole bag at 180" {
    const t = std.testing;
    var game = Game.init();
    game.ui.hud.toast_t = ui_motion.toast_in;
    game.ui.hud.toast_n = 9;
    game.ui.bag = .{ .open = true };
    var buf: [64]engine_shaders_layout.Sprite = undefined;
    for ([_]f32{ engine_frame.min_view_h, camera.view_h }) |view_h| {
        const list = buf[0..hud.toast(&buf, &game.ui, game.tick, view_h)];
        var top: f32 = view_h;
        for (list) |sprite| top = @min(top, sprite.y);
        const bag_h: f32 = @floatFromInt(bag_size.h);
        const plate_bottom = @floor(view_h / 2) - @as(f32, @floatFromInt(bag_size.h / 2)) + bag_h;
        try t.expect(top >= plate_bottom - plate.inset);
        if (view_h == camera.view_h) try t.expect(top >= plate_bottom);
    }
    game.ui.bag = .{};
    var top: f32 = camera.view_h;
    for (buf[0..hud.toast(
        &buf,
        &game.ui,
        game.tick,
        camera.view_h,
    )]) |sprite| top = @min(top, sprite.y);
    try t.expect(top < camera.view_h / 2);
}

fn text_inside(list: []const engine_shaders_layout.Sprite, inks: *Inks) !void {
    const plate_art = art_hud.plate;
    const faces = [_]struct { cells: [3]u32, h: f32, rim: f32 }{
        .{ .cells = plate_art.tab, .h = plate_art.tab_h - 5, .rim = 2 },
        .{ .cells = plate_art.tab_red, .h = plate_art.tab_h - 5, .rim = 2 },
        .{ .cells = plate_art.key, .h = plate_art.key_h - 1, .rim = 1 },
    };
    var boxes: [32][4]f32 = undefined;
    var after: [32]usize = undefined;
    var n: usize = 0;
    var arrow_ink: ?[4]f32 = null;
    for (list, 0..) |sprite, i| {
        const rest = list[i + 1 ..];
        if (sprite.cell == art_hud.next_arrow) arrow_ink = try inks.at(sprite);
        if (sprite.cell == plate_art.top[0] or sprite.cell == plate_art.glint[0]) {
            const end = try next_piece(rest, plate_art.bottom[2]);
            const rim = plate.rim;
            boxes[n] = .{
                sprite.x + rim.left,
                sprite.y + rim.top,
                end.x + plate_art.right_in - rim.right,
                end.y + engine_shaders_layout.tile_px - 2 - rim.bottom,
            };
            after[n] = i;
            n += 1;
        }
        for (faces) |face| if (sprite.cell == face.cells[0]) {
            const end = try next_piece(rest, face.cells[2]);
            boxes[n] = .{
                sprite.x + face.rim,
                sprite.y + face.rim,
                end.x + plate_art.end_px - face.rim,
                sprite.y + face.rim + face.h,
            };
            after[n] = i;
            n += 1;
        };
    }
    for (list, 0..) |sprite, i| {
        const static = std.mem.indexOfScalar(u32, &art_hud.static, sprite.cell) != null;
        if (!art_font.is_glyph(sprite.cell) and !static) continue;
        const drawn = try inks.at(sprite);
        var candidate = n;
        const box = while (candidate > 0) {
            candidate -= 1;
            const around = boxes[candidate];
            const inside_x = drawn[0] >= around[0] and drawn[0] < around[2];
            const inside_y = drawn[1] >= around[1] and drawn[1] < around[3];
            if (after[candidate] < i and inside_x and inside_y) break around;
        } else return error.TextOutsideItsWindow;
        try std.testing.expect(drawn[2] <= box[2] and drawn[3] <= box[3]);
        const arrow = arrow_ink orelse continue;
        const beside = drawn[2] <= arrow[0] or arrow[2] <= drawn[0];
        const above_or_below = drawn[3] <= arrow[1] or arrow[3] <= drawn[1];
        try std.testing.expect(beside or above_or_below);
    }
}

fn next_piece(list: []const engine_shaders_layout.Sprite, cell: u32) !engine_shaders_layout.Sprite {
    for (list) |sprite| if (sprite.cell == cell) return sprite;
    return error.NoPiece;
}

const Inks = struct {
    map: std.AutoHashMapUnmanaged(u32, [4]f32) = .empty,

    fn at(self: *Inks, sprite: engine_shaders_layout.Sprite) ![4]f32 {
        const got = try self.map.getOrPut(std.testing.allocator, sprite.cell);
        if (!got.found_existing) {
            const cell: engine_shaders_layout.Cell = @bitCast(sprite.cell);
            const left = @as(usize, cell.tx) * engine_shaders_layout.tile_px;
            const top = @as(usize, cell.ty) * engine_shaders_layout.tile_px;
            var bounds =
                [4]f32{ engine_shaders_layout.tile_px, engine_shaders_layout.tile_px, 0, 0 };
            for (0..engine_shaders_layout.tile_px) |y| for (0..engine_shaders_layout.tile_px) |x| {
                if (art_base_sheet.pixel(left + x, top + y) == 0) continue;
                const px_x: f32 = @floatFromInt(x);
                const px_y: f32 = @floatFromInt(y);
                bounds = .{
                    @min(bounds[0], px_x),
                    @min(bounds[1], px_y),
                    @max(bounds[2], px_x + 1),
                    @max(bounds[3], px_y + 1),
                };
            };
            got.value_ptr.* = bounds;
        }
        const bounds = got.value_ptr.*;
        return .{
            sprite.x + bounds[0],
            sprite.y + bounds[1],
            sprite.x + bounds[2],
            sprite.y + bounds[3],
        };
    }
};

fn tab_names(comptime speeches: anytype) [speeches.len][]const u8 {
    var out: [speeches.len][]const u8 = undefined;
    for (speeches, &out) |speech, *name| name.* = speech.who;
    return out;
}

comptime {
    @setEvalBranchQuota(10_000_000);
    if (talk_w + 2 * talk_edge > camera.min_view_w) @compileError("the talk window off its edges");
    if (talk_w - 2 * plate.inset < ui_dialogue.width) {
        @compileError("a talk row wider than the window");
    }
    for ([_]ui_motion.Size{ bag_size, menu_size }) |size| {
        const too_wide = size.w + 2 > camera.min_view_w;
        if (too_wide or size.h + tab_overhang + 2 > engine_frame.min_view_h) {
            @compileError("a window bigger than the smallest view");
        }
    }
    if (talk_size.h + tab_overhang + 2 > engine_frame.min_view_h) {
        @compileError("the talk window too high");
    }

    for (ui_text.languages) |lang| talk_fits(lang);

    for (ui_text.languages) |lang| bag_fits(lang);
    const slot_space: ui_text.layout.Space = .{ .w = UiBag.slot_px, .h = UiBag.slot_px };
    for ("23456789") |digit| slot_space.require_at(count_dx, count_dy, &.{digit}, .{}, "count");

    for (ui_text.languages) |lang| menu_fits(lang);
}

// the controls menu of a language inside its window: titles, labels, the footer
fn menu_fits(comptime lang: *const UiTextStrings) void {
    const menu_space = plate.inner(menu_size);
    var col_x: i32 = plate.in_inner(plate.inset, 0)[0];
    for (ui_controls_menu.menu_groups_of(lang), menu_col_w) |group, column_w| {
        const head_y = plate.in_inner(0, menu_head_dy)[1];
        menu_space.require_at(col_x, head_y, group.title, .{ .plain = .gild }, "menu title");
        for (group.entries, 0..) |entry, row| {
            const y = plate.in_inner(0, menu_rows_dy + row * menu_row + 1)[1];
            menu_space.require_at(col_x, y, entry.label, .{}, "menu label");
        }
        col_x += column_w + menu_col_gap;
    }

    for ([_]bool{ false, true }) |glyphs| {
        var x: i32 = plate.in_inner(plate.inset, 0)[0];
        const y = plate.in_inner(0, menu_footer_dy + 1)[1];
        for (ui_controls_menu.menu_footer_of(lang)) |entry| {
            x += keycaps.caps_px(entry, .menu, glyphs) + footer_label_gap;
            menu_space.require_at(x, y, entry.label, .{}, "menu footer");
            x += ui_text.layout.line_px(entry.label) + footer_item_gap;
        }
    }
}

// every bag line of a language inside the bag: hands heads, item names and abouts, where lines
fn bag_fits(comptime lang: *const UiTextStrings) void {
    const bag_space = plate.inner(bag_size);
    const bag_pen = plate.in_inner(plate.inset, plate.inset);
    const gild: ui_text.Look = .{ .plain = .gild };
    bag_space.require_at(bag_pen[0], bag_pen[1], lang.bag.left_hand, gild, "bag hands head");
    const right_head_px = ui_text.layout.line_px_from(lang.bag.right_hand, .bold);
    const right_head_x = bag_pen[0] + UiBag.inner_w - right_head_px;
    bag_space.require_at(right_head_x, bag_pen[1], lang.bag.right_hand, gild, "bag hands head");
    const left_head_px = ui_text.layout.line_px_from(lang.bag.left_hand, .bold);
    if (left_head_px + 4 > UiBag.right_x) @compileError("hands heads meet");
    const line_x = bag_pen[0] + UiBag.line_x;
    const line_y = bag_pen[1] + UiBag.grid_y + 2;
    var lines: []const Line = &.{};
    for (item_lines_of(lang).values) |line| lines = lines ++ .{line};
    for (std.meta.fieldNames(@TypeOf(lang.bag.blades))) |name| {
        lines = lines ++ .{Line{ .name = @field(lang.bag.blades, name) }};
    }
    for (lines) |line| {
        bag_space.require_at(line_x, line_y, line.name, gild, "item name");
        bag_space.require_at(line_x, line_y + bag_about_dy, line.about, .{}, "item about");
        const rows = bag.about_rows(line.about);
        const where_y = line_y + bag_about_dy + rows * art_font.line;
        for (left_where_of(lang) ++ right_where_of(lang)) |where| {
            bag_space.require_at(line_x, where_y, where, .{}, "item where");
        }
    }
}

// every talk page and tab label of a language inside its window
fn talk_fits(comptime lang: *const UiTextStrings) void {
    const talk_space = plate.inner(talk_size);
    const talk_at = plate.in_inner(plate.inset, talk_text_dy);
    const speeches = ui_dialogue.signs_of(lang).values ++ ui_dialogue_reactions.replies_of(lang);
    const talk_look: ui_text.Look = .{ .drop = true };
    for (speeches) |speech| for (speech.pages) |page| {
        talk_space.require_at(talk_at[0], talk_at[1], page, talk_look, "talk page");
    };

    const tab_face_h = art_hud.plate.tab_h - 5;
    const labels = [_][]const u8{ lang.bag.tab, lang.controls.tab };
    for (labels ++ tab_names(speeches)) |label| {
        const face_w = ui_text.layout.line_px_from(label, .bold) + 2 * plate.tab_pad - 4;
        const face: ui_text.layout.Space = .{ .w = face_w, .h = tab_face_h, .edge = 0 };
        face.require_at(plate.tab_pad - 2, 0, label, .{ .plain = .gild }, "tab label");
        if (plate.tab_dx + face_w + 4 > talk_w) {
            @compileError("a tab wider than its window: " ++ label);
        }
    }
}
