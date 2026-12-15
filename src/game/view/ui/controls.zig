//! the controls menu: every action with its keys or pad glyphs, the footer
const View = @import("../../View.zig");
const ui_text = @import("../../ui/text.zig");
const ui_controls_menu = @import("../../ui/controls_menu.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const keycaps = @import("keycaps.zig");
const input_pad = @import("../../input/pad.zig");
const windows = @import("windows.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const ui_motion = @import("../../ui/motion.zig");

pub fn controls_menu(
    out: []engine_shaders_layout.Sprite,
    window: *const ui_motion.Window,
    look: View,
    view: [2]f32,
) usize {
    const at = plate.window(out, window.*, windows.menu_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!window.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, ui_text.lang.controls.tab, false);
    var col_x = at.x + plate.inset;
    for (ui_controls_menu.menu_groups, windows.menu_col_w) |group, column_w| {
        n += lettering.text_at(
            out[n..],
            group.title,
            col_x,
            at.y + windows.menu_head_dy,
            .{ .plain = .gild },
        );
        for (group.entries, 0..) |entry, row| {
            const y = at.y + windows.menu_rows_dy + @as(f32, @floatFromInt(row * windows.menu_row));
            n += lettering.text_at(out[n..], entry.label, col_x, y + 1, .{});
            n += keycaps.caps(
                out[n..],
                entry,
                .world,
                look.pad_glyphs,
                col_x + windows.menu_label_w,
                y,
            );
        }
        col_x += @floatFromInt(column_w + windows.menu_col_gap);
    }

    const rule_w = windows.menu_size.w - 2 * plate.rule_inset;
    n += plate.rule(out[n..], at.x + plate.rule_inset, at.y + windows.menu_rule_dy, rule_w);
    const y = at.y + windows.menu_footer_dy;
    n += footer(
        out[n..],
        &ui_controls_menu.menu_footer,
        .menu,
        look.pad_glyphs,
        at.x + plate.inset,
        y,
    );
    return n;
}

pub fn footer(
    out: []engine_shaders_layout.Sprite,
    entries: []const ui_controls_menu.Entry,
    ctx: input_pad.Context,
    glyphs: bool,
    start_x: f32,
    y: f32,
) usize {
    var n: usize = 0;
    var x = start_x;
    for (entries) |entry| {
        n += keycaps.caps(out[n..], entry, ctx, glyphs, x, y);
        x += @floatFromInt(keycaps.caps_px(entry, ctx, glyphs) + windows.footer_label_gap);
        n += lettering.text_at(out[n..], entry.label, x, y + 1, .{});
        x += @floatFromInt(ui_text.layout.line_px(entry.label) + windows.footer_item_gap);
    }
    return n;
}
