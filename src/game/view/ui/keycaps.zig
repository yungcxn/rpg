//! keycaps and pad glyphs of an action, and their widths

const std = @import("std");
const text = @import("../../ui/text.zig");
const Strings = @import("../../ui/text/Strings.zig");
const controls = @import("../../input/controls.zig");
const pad = @import("../../input/pad.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const art_hud = @import("../../art/hud.zig");
const engine = @import("engine");

const key_pad = 2;
const key_rim = 2;
pub const key_gap = 2;

const pad_cells = blk: {
    var out: std.enums.EnumArray(pad.Control, u32) = undefined;
    for (std.enums.values(pad.Control)) |c| out.set(c, @field(art_hud.pad, @tagName(c)));
    break :blk out;
};

const pad_widths = blk: {
    var out: std.enums.EnumArray(pad.Control, u8) = undefined;
    for (std.enums.values(pad.Control)) |c| out.set(c, art_hud.pad.width(pad_cells.get(c)));
    break :blk out;
};

const pad_notes = pad_notes_of(text.lang);

fn pad_notes_of(comptime l: *const Strings) std.enums.EnumArray(controls.Action, []const u8) {
    return .initDefault("", .{ .run = l.controls.hold, .roll = l.controls.tap });
}

const note_gap = 3;

comptime {
    @setEvalBranchQuota(1_000_000);
    for (text.languages) |l| for (pad_notes_of(l).values) |note| {
        if (note.len == 0) continue;
        const box: text.layout.Space = .{
            .w = text.layout.line_px(note) + 3,
            .h = art_hud.plate.key_h + 2,
        };
        box.require_at(1, 1, note, .{}, "pad note");
    };
}

pub fn caps_px(e: controls.Entry, ctx: pad.Context, glyphs: bool) u16 {
    @setEvalBranchQuota(100_000);
    const a = e.act orelse return keys_px(e.keys);
    if (!glyphs) return keys_px(e.keys);
    var w: u16 = 0;
    for (pad.binds.get(ctx).get(a), 0..) |c, i| {
        w += pad_widths.get(c) + @as(u16, if (i > 0) key_gap else 0);
    }

    const note = pad_notes.get(a);
    if (note.len > 0) w += note_gap + text.layout.line_px(note);
    return w;
}

fn keys_px(keys: []const []const u8) u16 {
    var w: u16 = 0;
    for (keys) |k| w += key_w(k) + key_gap;
    return w - key_gap;
}

fn key_w(name: []const u8) u16 {
    const P = art_hud.plate;
    return @max(2 * P.end_px + P.mid_px, text.layout.line_px(name) + 2 * key_pad);
}

pub fn caps(
    out: []engine.layout.Sprite,
    e: controls.Entry,
    ctx: pad.Context,
    glyphs: bool,
    x: f32,
    y: f32,
) usize {
    if (!glyphs or e.act == null) return keycaps(out, e.keys, x, y);
    var n: usize = 0;
    var gx = x;
    for (pad.binds.get(ctx).get(e.act.?)) |c| {
        out[n] = engine.cell.hud(gx, y, pad_cells.get(c));
        n += 1;
        gx += @floatFromInt(pad_widths.get(c) + key_gap);
    }

    const note = pad_notes.get(e.act.?);
    if (note.len > 0) n += lettering.text_at(out[n..], note, gx - key_gap + note_gap, y + 1, .{});
    return n;
}

fn keycaps(out: []engine.layout.Sprite, keys: []const []const u8, x0: f32, y: f32) usize {
    var n: usize = 0;
    var x = x0;
    for (keys) |k| {
        const w = key_w(k);
        n += plate.strip(out[n..], art_hud.plate.key, x, y, w);
        const space: text.layout.Space = .{ .w = w };
        const look: text.Look = .{ .plain = .dark };
        const in: f32 = @floatFromInt(space.x_of(k, look, .center));
        n += lettering.text_at(out[n..], k, x + in, y + 1, .{ .plain = look.plain });
        x += @floatFromInt(w + key_gap);
    }

    return n;
}

comptime {
    @setEvalBranchQuota(1_000_000);
    const look: text.Look = .{ .plain = .dark };
    for (text.languages) |l| {
        for (controls.menu_groups_of(l)) |group| for (group.entries) |e| for (e.keys) |k| {
            const space: text.layout.Space = .{ .w = key_w(k) - key_rim };
            space.require(k, look, .center, "keycap " ++ k);
        };
        for (controls.menu_footer_of(l)) |e| for (e.keys) |k| {
            const space: text.layout.Space = .{ .w = key_w(k) - key_rim };
            space.require(k, look, .center, "keycap " ++ k);
        };
    }
}
