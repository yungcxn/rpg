//! the bag window: the hands row, the item grid, the lifted thing and the item line

const std = @import("std");
const Game = @import("../../Game.zig");
const Skilltree = @import("../../Skilltree.zig");
const ui_text = @import("../../ui/text.zig");
const ui_motion = @import("../../ui/motion.zig");
const UiBag = @import("../../ui/Bag.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const PlayerInventory = @import("../../player/Inventory.zig");
const item_catalog = @import("../../item/catalog.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const hud = @import("hud.zig");
const window = @import("window.zig");
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const art_prop = @import("../../art/prop.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const lift_px = 4;
const shadow_dy = 14;
const cursor_gap = 2;
const bag_mark_dy = 18;
const bag_mark_dx = 6;
const bag_rule_dy = 6;

pub fn bag(out: []engine_shader_layout.Sprite, game: *const Game, view: [2]f32) usize {
    const bag_window = &game.ui.bag;
    const at = plate.window(out, bag_window.*, window.bag_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!bag_window.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, ui_text.lang.bag.tab, false);
    const inner_x = at.x + plate.inset;
    const inner_y = at.y + plate.inset;
    const gild: lettering.Ink = .{ .plain = .gild };
    n += lettering.text_at(out[n..], ui_text.lang.bag.left_hand, inner_x, inner_y, gild);
    const right_w: f32 = @floatFromInt(ui_text.layout.line_px_from(
        ui_text.lang.bag.right_hand,
        .bold,
    ));
    n += lettering.text_at(
        out[n..],
        ui_text.lang.bag.right_hand,
        inner_x + UiBag.inner_w - right_w,
        inner_y,
        gild,
    );
    const rule_w = window.bag_size.w - 2 * plate.rule_inset;
    n += plate.rule(
        out[n..],
        at.x + plate.rule_inset,
        inner_y + UiBag.grid_y - bag_rule_dy,
        rule_w,
    );

    const inventory = &game.inventory;
    const bag_state = &game.windows.bag;
    const cursor = &game.ui.cursor;
    const skilltree = &game.skilltree;
    // FIXME perf: each of the 46 places calls inventory.grid() 2-3 times (thing_at, kept_at
    //   (player/Inventory.zig), food_index (ui/Bag.zig) inside thing_at and again below, one more
    //   further down): 80-120 grid() builds a frame while the bag is open, each walking all things
    //   twice and returning a 40 entry array by value; measured on a copy (probe/view/ui):
    //   23.8-25.1 us release (~17 % of the frame), 291-293 us debug; one grid() and a running food
    //   count: 0.25 and 3.4 us, checksums equal
    //   fix: one ui/Bag.zig function lays out all places from a single grid() as [places] of
    //   {thing, food index}, the food index a running count of free grid places; bag.zig calls it
    //   once before this loop; the sim's event time callers (press, opened) may stay
    //   gain: ~24 us release a bag frame; add a bag open perf scene
    for (0..UiBag.places) |i| {
        const place: u8 = @intCast(i);
        const row = UiBag.row_of(place);
        const column = UiBag.index_in_row(place);
        const slot_px = UiBag.px_of(place);
        const slot_x = inner_x + @as(f32, @floatFromInt(slot_px[0]));
        const slot_y = inner_y + @as(f32, @floatFromInt(slot_px[1]));
        out[n] = engine_sheet_cell.hud(slot_x, slot_y, art_prop.items.slot);
        n += 1;
        const mark: ?usize = switch (row) {
            .left => left: {
                if (column == inventory.active_quickslot) break :left 2;
                break :left @intFromBool(inventory.left[column] != null);
            },
            .right => right: {
                const class = inventory.right_hand.slots[column] orelse break :right 0;
                break :right @as(usize, if (class == game.player.weapon) 2 else 1);
            },
            .grid => null,
        };
        if (mark) |pip| {
            const pip_cell = art_prop.items.pips[pip];
            out[n] = engine_sheet_cell.hud(slot_x + bag_mark_dx, slot_y + bag_mark_dy, pip_cell);
            n += 1;
        }
        if (bag_state.lift == place) continue;
        const thing = UiBag.thing_at(inventory, place) orelse continue;
        const here = place == bag_state.at;
        const hop: f32 = @floatFromInt(@intFromBool(here and cursor.used < ui_motion.hop_ticks));
        const count = if (UiBag.food_index(inventory, place)) |food| inventory.count[food] else 0;
        const pose: ui_motion.Pose = if (here) cursor.sign_pose() else .full;
        n += thing_px(out[n..], thing, skilltree, count, slot_x, slot_y, hop, pose);
    }

    const cursor_px = UiBag.px_of(bag_state.at);
    const cursor_x = inner_x + @as(f32, @floatFromInt(cursor_px[0] + cursor.dx));
    const cursor_y = inner_y + @as(f32, @floatFromInt(cursor_px[1] + cursor.dy));
    const breathe: f32 = @floatFromInt(game.tick / ui_motion.breathe_ticks % 2);
    const near = -2 - breathe;
    const far = engine_shader_layout.tile_px + cursor_gap - art_hud.cursor_px + breathe;
    const corners = [4][2]f32{ .{ near, near }, .{ far, near }, .{ near, far }, .{ far, far } };
    for (art_hud.cursor, corners) |cell, corner| {
        out[n] = engine_sheet_cell.hud(cursor_x + corner[0], cursor_y + corner[1], cell);
        n += 1;
    }

    const shown_place = bag_state.lift orelse bag_state.at;
    const shown = UiBag.thing_at(inventory, shown_place);
    if (bag_state.lift != null) if (shown) |thing| {
        const picked = ui_motion.flip_pose(cursor.used);
        const shadow = art_hud.ground_shadow[@intFromBool(thing == .item)];
        out[n] = engine_sheet_cell.hud(cursor_x, cursor_y + shadow_dy, shadow);
        n += 1;
        n += thing_px(out[n..], thing, skilltree, 0, cursor_x, cursor_y, lift_px, picked);
    };
    if (shown) |thing| {
        const line = line_of(thing);
        const line_x = inner_x + UiBag.line_x;
        const line_y = inner_y + UiBag.grid_y + 2;
        n += lettering.text_at(out[n..], line.name, line_x, line_y, gild);
        n += lettering.text_at(out[n..], line.about, line_x, line_y + window.bag_about_dy, .{});
        // FIXME perf: small repeats: about_rows std.mem.count of "\n" on a comptime string every
        //   bag frame (store the row count in window.Line); window.zig and plate.zig call shape()
        //   twice; view/player/carry.zig computes frame() twice; art/base/digits.zig shape returns
        //   the 184 B Shape by value 2-3 times per digit (debug ~1 us a frame: return *const);
        //   window.zig and control.zig take View (20 B) by value for pad_glyphs
        //   gain: each tiny; together ~1-2 us debug a menu frame
        const rows: f32 = @floatFromInt(about_rows(line.about));
        const where = where_of(shown_place);
        const where_y = line_y + window.bag_about_dy + rows * art_font.line;
        if (where.len > 0) n += lettering.text_at(out[n..], where, line_x, where_y, .{});
    }
    return n;
}

// a thing in its slot: an item with its stack's count over the corner, a right hand class
// by its sign at its level in `pose`
fn thing_px(
    out: []engine_shader_layout.Sprite,
    thing: PlayerInventory.Thing,
    skilltree: *const Skilltree,
    count: u8,
    x: f32,
    y: f32,
    lift: f32,
    pose: ui_motion.Pose,
) usize {
    switch (thing) {
        .item => |item| {
            const n = hud.stack(out, x, y, item, 0, lift);
            if (count <= 1) return n;
            const digit = [1]u8{'0' + @as(u8, @min(count, 9))};
            return n + lettering.text_at(
                out[n..],
                &digit,
                x + window.count_dx,
                y + window.count_dy - lift,
                .{},
            );
        },
        .weapon => |weapon| {
            const sign = hud.sign_cell(weapon, skilltree, pose).?;
            out[0] = engine_sheet_cell.hud(x, y - lift, sign);
            return 1;
        },
    }
}

// each blade's name by its tag (ui/text/Strings.zig Blades); the scrolls are items
const blade_names = names: {
    var out: std.EnumArray(fight_combat.Weapon, ?[]const u8) = .initFill(null);
    for (fight_class.all_blades) |blade| {
        out.set(blade, @field(ui_text.lang.bag.blades, @tagName(blade)));
    }
    break :names out;
};

pub fn line_of(thing: PlayerInventory.Thing) window.Line {
    return switch (thing) {
        .item => |item| window.item_lines.get(item),
        .weapon => |weapon| if (item_catalog.scroll_of(weapon)) |item|
            window.item_lines.get(item)
        else
            .{ .name = blade_names.get(weapon).? },
    };
}

pub fn about_rows(about: []const u8) usize {
    return if (about.len == 0) 0 else std.mem.count(u8, about, "\n") + 1;
}

fn where_of(place: u8) []const u8 {
    return switch (UiBag.row_of(place)) {
        .left => window.left_where[UiBag.index_in_row(place)],
        .right => window.right_where[UiBag.index_in_row(place)],
        .grid => "",
    };
}
