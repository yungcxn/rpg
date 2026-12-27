//! the widths a node's name and about keep to, held over every language (ui/text/)

const std = @import("std");
const node = @import("../skilltree/node.zig");
const ui_text = @import("text.zig");

pub const max_about_px = 210;
const max_name_px = 110;

comptime {
    @setEvalBranchQuota(1_000_000);
    for (ui_text.languages) |l| for (std.enums.values(node.Id)) |node_id| {
        const w = l.tree.get(node_id);
        if (w.name.len == 0 or w.about.len == 0) @compileError(
            @tagName(node_id) ++ " has no words",
        );
        ui_text.layout.check(w.name);
        ui_text.layout.check(w.about);
        if (ui_text.layout.line_px_from(w.name, .bold) > max_name_px) {
            @compileError("name too wide: " ++ w.name);
        }
        if (ui_text.layout.line_px(w.about) > max_about_px) {
            @compileError("about too wide: " ++ w.about);
        }
        const i = node.info(node_id);
        for ([_]?node.Id{ i.parent, i.alt, node.body_node(node_id) }) |link| {
            if (link) |p| {
                const need = std.fmt.comptimePrint(l.tree_menu.needs_one, .{l.tree.get(p).name});
                ui_text.layout.check(need);
                if (ui_text.layout.line_px(need) > max_about_px) {
                    @compileError("refusal too wide: " ++ need);
                }
            }
        }
    };
}
