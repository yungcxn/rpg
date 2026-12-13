//! the bag window: the hands row, the item grid, the lifted thing and the item line

const std = @import("std");
const Game = @import("../../Game.zig");
const text = @import("../../ui/text.zig");
const motion = @import("../../ui/motion.zig");
const Bag = @import("../../ui/Bag.zig");
const Inventory = @import("../../player/Inventory.zig");
const catalog = @import("../../items/catalog.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const hud = @import("hud.zig");
const windows = @import("windows.zig");
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const art_props = @import("../../art/props.zig");
const engine = @import("engine");
const lift_px = 4;
const shadow_dy = 14;
const cursor_gap = 2;
const bag_mark_dy = 18;
const bag_mark_dx = 6;
const bag_rule_dy = 6;

pub fn bag(out: []engine.layout.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.bag;
    const at = plate.window(out, w.*, windows.bag_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!w.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, text.lang.bag.tab, false);
    const ix = at.x + plate.inset;
    const iy = at.y + plate.inset;
    const gild: lettering.Ink = .{ .plain = .gild };
    n += lettering.text_at(out[n..], text.lang.bag.left_hand, ix, iy, gild);
    const right_w: f32 = @floatFromInt(text.layout.line_px_from(text.lang.bag.right_hand, .bold));
    n += lettering.text_at(
        out[n..],
        text.lang.bag.right_hand,
        ix + Bag.inner_w - right_w,
        iy,
        gild,
    );
    const rule_w = windows.bag_size.w - 2 * plate.rule_inset;
    n += plate.rule(out[n..], at.x + plate.rule_inset, iy + Bag.grid_y - bag_rule_dy, rule_w);

    const inv = &game.inventory;
    const bg = &game.windows.bag;
    const cursor = &game.ui.cursor;
    for (0..Bag.places) |i| {
        const p: u8 = @intCast(i);
        const row = Bag.row_of(p);
        const k = Bag.index_in_row(p);
        const px = Bag.px_of(p);
        const sx = ix + @as(f32, @floatFromInt(px[0]));
        const sy = iy + @as(f32, @floatFromInt(px[1]));
        out[n] = engine.cell.hud(sx, sy, art_props.items.slot);
        n += 1;
        const mark: ?usize = switch (row) {
            .left => if (k == inv.left_at) 2 else @intFromBool(inv.left[k] != null),
            .right => if (inv.right.slots[k]) |class|
                @as(usize, if (class == game.player.weapon) 2 else 1)
            else
                0,
            .grid => null,
        };
        if (mark) |m| {
            out[n] = engine.cell.hud(sx + bag_mark_dx, sy + bag_mark_dy, art_props.items.pips[m]);
            n += 1;
        }
        if (bg.lift == p) continue;
        const thing = Bag.thing_at(inv, p) orelse continue;
        const here = p == bg.at;
        const hop: f32 = @floatFromInt(@intFromBool(here and cursor.used < motion.hop_ticks));
        const count = if (Bag.food_index(inv, p)) |f| inv.count[f] else 0;
        const pose: motion.Pose = if (here) cursor.sign_pose() else .full;
        n += thing_px(out[n..], thing, count, sx, sy, hop, pose);
    }

    const cpx = Bag.px_of(bg.at);
    const cursor_x = ix + @as(f32, @floatFromInt(cpx[0] + cursor.dx));
    const cursor_y = iy + @as(f32, @floatFromInt(cpx[1] + cursor.dy));
    const breathe: f32 = @floatFromInt(game.tick / motion.breathe_ticks % 2);
    const lo = -2 - breathe;
    const hi = engine.layout.tile_px + cursor_gap - art_hud.cursor_px + breathe;
    const corners = [4][2]f32{ .{ lo, lo }, .{ hi, lo }, .{ lo, hi }, .{ hi, hi } };
    for (art_hud.cursor, corners) |cell, o| {
        out[n] = engine.cell.hud(cursor_x + o[0], cursor_y + o[1], cell);
        n += 1;
    }

    const shown = if (bg.lift) |from| Bag.thing_at(inv, from) else Bag.thing_at(inv, bg.at);
    if (bg.lift != null) if (shown) |thing| {
        const picked = motion.flip_pose(cursor.used);
        const shadow = art_hud.ground_shadow[@intFromBool(thing == .item)];
        out[n] = engine.cell.hud(cursor_x, cursor_y + shadow_dy, shadow);
        n += 1;
        n += thing_px(out[n..], thing, 0, cursor_x, cursor_y, lift_px, picked);
    };
    if (shown) |thing| {
        const l = line_of(thing);
        const lx = ix + Bag.line_x;
        const ly = iy + Bag.grid_y + 2;
        n += lettering.text_at(out[n..], l.name, lx, ly, gild);
        n += lettering.text_at(out[n..], l.about, lx, ly + windows.bag_about_dy, .{});
        const rows: f32 = @floatFromInt(about_rows(l.about));
        const where = where_of(bg.lift orelse bg.at);
        const where_y = ly + windows.bag_about_dy + rows * art_font.line;
        if (where.len > 0) n += lettering.text_at(out[n..], where, lx, where_y, .{});
    }
    return n;
}

// a thing in its slot: an item with its stack's count over the corner, a right hand class
// by its sign in `pose`
fn thing_px(
    out: []engine.layout.Sprite,
    thing: Inventory.Thing,
    count: u8,
    x: f32,
    y: f32,
    lift: f32,
    pose: motion.Pose,
) usize {
    switch (thing) {
        .item => |it| {
            const n = hud.stack(out, x, y, it, 0, lift);
            if (count <= 1) return n;
            const digit = [1]u8{'0' + @as(u8, @min(count, 9))};
            return n + lettering.text_at(
                out[n..],
                &digit,
                x + windows.count_dx,
                y + windows.count_dy - lift,
                .{},
            );
        },
        .weapon => |wp| {
            const sign = art_hud.weapon_sign[@backingInt(wp)][@backingInt(pose)];
            out[0] = engine.cell.hud(x, y - lift, sign);
            return 1;
        },
    }
}

pub fn line_of(thing: Inventory.Thing) windows.Line {
    return switch (thing) {
        .item => |it| windows.item_lines.get(it),
        .weapon => |w| if (catalog.scroll_of(w)) |it|
            windows.item_lines.get(it)
        else
            .{ .name = text.lang.bag.blades[@backingInt(w)] },
    };
}

pub fn about_rows(about: []const u8) usize {
    return if (about.len == 0) 0 else std.mem.count(u8, about, "\n") + 1;
}

pub fn where_of(p: u8) []const u8 {
    return switch (Bag.row_of(p)) {
        .left => windows.left_where[Bag.index_in_row(p)],
        .right => windows.right_where[Bag.index_in_row(p)],
        .grid => "",
    };
}
