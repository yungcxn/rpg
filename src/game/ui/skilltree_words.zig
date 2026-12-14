//! the widths a node's name and about keep to, held over every language (ui/text/)

const std = @import("std");
const skilltree_nodes = @import("../skilltree/nodes.zig");
const text = @import("text.zig");

pub const max_about_px = 210;
pub const max_name_px = 110;

comptime {
    @setEvalBranchQuota(1_000_000);
    for (text.languages) |l| for (std.enums.values(skilltree_nodes.Id)) |node| {
        const w = l.tree.get(node);
        if (w.name.len == 0 or w.about.len == 0) @compileError(@tagName(node) ++ " has no words");
        text.layout.check(w.name);
        text.layout.check(w.about);
        if (text.layout.line_px_from(w.name, .bold) > max_name_px) {
            @compileError("name too wide: " ++ w.name);
        }
        if (text.layout.line_px(w.about) > max_about_px) {
            @compileError("about too wide: " ++ w.about);
        }
        const i = skilltree_nodes.info(node);
        for ([_]?skilltree_nodes.Id{ i.parent, i.alt }) |link| {
            if (link) |p| {
                const need = std.fmt.comptimePrint(l.tree_menu.needs_one, .{l.tree.get(p).name});
                text.layout.check(need);
                if (text.layout.line_px(need) > max_about_px) {
                    @compileError("refusal too wide: " ++ need);
                }
            }
        }
    };
}
