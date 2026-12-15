//! the controls menu: every action with its keys or pad glyphs, the footer
const View = @import("../../View.zig");
const ui_text = @import("../../ui/text.zig");
const ui_controls_menu = @import("../../ui/controls_menu.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const keycap = @import("keycap.zig");
const input_pad = @import("../../input/pad.zig");
const window = @import("window.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const ui_motion = @import("../../ui/motion.zig");

pub fn controls_menu(
    out: []engine_shader_layout.Sprite,
    box: *const ui_motion.Window,
    look: View,
    view: [2]f32,
) usize {
    const at = plate.window(out, box.*, window.menu_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!box.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, ui_text.lang.controls.tab, false);
    var col_x = at.x + plate.inset;
    for (ui_controls_menu.menu_groups, window.menu_col_w) |group, column_w| {
        n += lettering.text_at(
            out[n..],
            group.title,
            col_x,
            at.y + window.menu_head_dy,
            .{ .plain = .gild },
        );
        for (group.entries, 0..) |entry, row| {
            const y = at.y + window.menu_rows_dy + @as(f32, @floatFromInt(row * window.menu_row));
            n += lettering.text_at(out[n..], entry.label, col_x, y + 1, .{});
            n += keycap.caps(
                out[n..],
                entry,
                .world,
                look.pad_glyphs,
                col_x + window.menu_label_w,
                y,
            );
        }
        col_x += @floatFromInt(column_w + window.menu_col_gap);
    }

    const rule_w = window.menu_size.w - 2 * plate.rule_inset;
    n += plate.rule(out[n..], at.x + plate.rule_inset, at.y + window.menu_rule_dy, rule_w);
    const y = at.y + window.menu_footer_dy;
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
    out: []engine_shader_layout.Sprite,
    entries: []const ui_controls_menu.Entry,
    ctx: input_pad.Context,
    glyphs: bool,
    start_x: f32,
    y: f32,
) usize {
    var n: usize = 0;
    var x = start_x;
    for (entries) |entry| {
        n += keycap.caps(out[n..], entry, ctx, glyphs, x, y);
        x += @floatFromInt(keycap.caps_px(entry, ctx, glyphs) + window.footer_label_gap);
        n += lettering.text_at(out[n..], entry.label, x, y + 1, .{});
        x += @floatFromInt(ui_text.layout.line_px(entry.label) + window.footer_item_gap);
    }
    return n;
}
