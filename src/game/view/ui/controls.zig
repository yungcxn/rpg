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

pub fn controls_menu(
    out: []engine.layout.Sprite,
    game: *const Game,
    look: View,
    view: [2]f32,
) usize {
    const w = &game.ui.menu;
    const at = plate.window(out, w.*, windows.menu_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!w.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, text.lang.controls.tab, false);
    var col_x = at.x + plate.inset;
    for (controls.menu_groups, windows.menu_col_w) |g, cw| {
        n += lettering.text_at(
            out[n..],
            g.title,
            col_x,
            at.y + windows.menu_head_dy,
            .{ .plain = .gild },
        );
        for (g.entries, 0..) |e, r| {
            const y = at.y + windows.menu_rows_dy + @as(f32, @floatFromInt(r * windows.menu_row));
            n += lettering.text_at(out[n..], e.label, col_x, y + 1, .{});
            n += keycaps.caps(
                out[n..],
                e,
                .world,
                look.pad_glyphs,
                col_x + windows.menu_label_w,
                y,
            );
        }
        col_x += @floatFromInt(cw + windows.menu_col_gap);
    }

    const rule_w = windows.menu_size.w - 2 * plate.rule_inset;
    n += plate.rule(out[n..], at.x + plate.rule_inset, at.y + windows.menu_rule_dy, rule_w);
    const y = at.y + windows.menu_footer_dy;
    n += footer(out[n..], &controls.menu_footer, .menu, look.pad_glyphs, at.x + plate.inset, y);
    return n;
}

pub fn footer(
    out: []engine.layout.Sprite,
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
        x += @floatFromInt(keycaps.caps_px(e, ctx, glyphs) + windows.footer_label_gap);
        n += lettering.text_at(out[n..], e.label, x, y + 1, .{});
        x += @floatFromInt(text.layout.line_px(e.label) + windows.footer_item_gap);
    }
    return n;
}
