//! the controls menu: every action with its keys or pad glyphs, the footer
const Game = @import("../../Game.zig");
const View = @import("../../View.zig");
const text = @import("../../ui/text.zig");
const controls = @import("../../input/controls.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const keycaps = @import("keycaps.zig");
const pad = @import("../../input/pad.zig");
const windows = @import("windows.zig");
const engine = @import("engine");
const menu_footer_dy = windows.menu_footer_dy;
const menu_rule_dy = windows.menu_rule_dy;
const rule_inset = windows.rule_inset;
const menu_col_gap = windows.menu_col_gap;
const menu_label_w = windows.menu_label_w;
const menu_row = windows.menu_row;
const menu_rows_dy = windows.menu_rows_dy;
const menu_head_dy = windows.menu_head_dy;
const menu_col_w = windows.menu_col_w;
const inset = windows.inset;
const footer_item_gap = windows.footer_item_gap;
const menu_size = windows.menu_size;
const footer_label_gap = windows.footer_label_gap;

pub fn controls_menu(
    out: []engine.frame.Sprite,
    game: *const Game,
    look: View,
    view: [2]f32,
) usize {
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

pub fn footer(
    out: []engine.frame.Sprite,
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
