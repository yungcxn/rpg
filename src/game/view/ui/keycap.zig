//! keycaps and pad glyphs of an action, and their widths

const std = @import("std");
const ui_text = @import("../../ui/text.zig");
const UiTextStrings = @import("../../ui/text/Strings.zig");
const input_control = @import("../../input/control.zig");
const ui_controls_menu = @import("../../ui/controls_menu.zig");
const input_pad = @import("../../input/pad.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const art_hud = @import("../../art/hud.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

const key_pad = 2;
const key_rim = 2;
const key_gap = 2;

const pad_cells = blk: {
    var out: std.enums.EnumArray(input_pad.Control, u32) = undefined;
    for (std.enums.values(input_pad.Control)) |control| {
        out.set(control, @field(art_hud.pad, @tagName(control)));
    }
    break :blk out;
};

const pad_widths = blk: {
    var out: std.enums.EnumArray(input_pad.Control, u8) = undefined;
    for (std.enums.values(input_pad.Control)) |control| {
        out.set(control, art_hud.pad.width(pad_cells.get(control)));
    }
    break :blk out;
};

const pad_notes = pad_notes_of(ui_text.lang);

const PadNotes = std.enums.EnumArray(input_control.Action, []const u8);

fn pad_notes_of(comptime lang: *const UiTextStrings) PadNotes {
    return .initDefault("", .{ .run = lang.controls.hold, .roll = lang.controls.tap });
}

const note_gap = 3;

comptime {
    @setEvalBranchQuota(1_000_000);
    for (ui_text.languages) |lang| for (pad_notes_of(lang).values) |note| {
        if (note.len == 0) continue;
        const box: ui_text.layout.Space = .{
            .w = ui_text.layout.line_px(note) + 3,
            .h = art_hud.plate.key_h + 2,
        };
        box.require_at(1, 1, note, .{}, "pad note");
    };
}

pub fn caps_px(entry: ui_controls_menu.Entry, ctx: input_pad.Context, glyphs: bool) u16 {
    @setEvalBranchQuota(100_000);
    const action = entry.act orelse return keys_px(entry.keys);
    if (!glyphs) return keys_px(entry.keys);
    var width: u16 = 0;
    for (input_pad.binds.get(ctx).get(action), 0..) |control, i| {
        width += pad_widths.get(control) + @as(u16, if (i > 0) key_gap else 0);
    }

    const note = pad_notes.get(action);
    if (note.len > 0) width += note_gap + ui_text.layout.line_px(note);
    return width;
}

fn keys_px(keys: []const []const u8) u16 {
    var width: u16 = 0;
    for (keys) |key| width += key_w(key) + key_gap;
    return width - key_gap;
}

fn key_w(name: []const u8) u16 {
    const key_plate = art_hud.plate;
    return @max(
        2 * key_plate.end_px + key_plate.mid_px,
        ui_text.layout.line_px(name) + 2 * key_pad,
    );
}

pub fn caps(
    out: []engine_shader_layout.Sprite,
    entry: ui_controls_menu.Entry,
    ctx: input_pad.Context,
    glyphs: bool,
    x: f32,
    y: f32,
) usize {
    if (!glyphs or entry.act == null) return keycaps(out, entry.keys, x, y);
    var n: usize = 0;
    var glyph_x = x;
    for (input_pad.binds.get(ctx).get(entry.act.?)) |control| {
        out[n] = engine_sheet_cell.hud(glyph_x, y, pad_cells.get(control));
        n += 1;
        glyph_x += @floatFromInt(pad_widths.get(control) + key_gap);
    }

    const note = pad_notes.get(entry.act.?);
    const note_x = glyph_x - key_gap + note_gap;
    if (note.len > 0) n += lettering.text_at(out[n..], note, note_x, y + 1, .{});
    return n;
}

fn keycaps(
    out: []engine_shader_layout.Sprite,
    keys: []const []const u8,
    start_x: f32,
    y: f32,
) usize {
    var n: usize = 0;
    var x = start_x;
    for (keys) |key| {
        // FIXME perf: comptime constant strings (key names of menu_groups and menu_footer; card
        //   name_lines in binder.zig by card.Id) are walked three times a frame: width, indent,
        //   draw
        //   fix: comptime widths and indents next to where Entry and name_lines are built
        //   gain: debug ~40 us (controls menu) and ~25 us (binder), a quarter of that after the
        //   font table; release under 0.5 us
        const width = key_w(key);
        n += plate.strip(out[n..], art_hud.plate.key, x, y, width);
        const space: ui_text.layout.Space = .{ .w = width };
        const look: ui_text.Look = .{ .plain = .dark };
        const indent: f32 = @floatFromInt(space.x_of(key, look, .center));
        n += lettering.text_at(out[n..], key, x + indent, y + 1, .{ .plain = look.plain });
        x += @floatFromInt(width + key_gap);
    }

    return n;
}

comptime {
    @setEvalBranchQuota(1_000_000);
    for (ui_text.languages) |lang| {
        for (ui_controls_menu.menu_groups_of(lang)) |group| require_keycaps_fit(group.entries);
        require_keycaps_fit(&ui_controls_menu.menu_footer_of(lang));
    }
}

fn require_keycaps_fit(comptime entries: []const ui_controls_menu.Entry) void {
    const look: ui_text.Look = .{ .plain = .dark };
    for (entries) |entry| for (entry.keys) |key| {
        const space: ui_text.layout.Space = .{ .w = key_w(key) - key_rim };
        space.require(key, look, .center, "keycap " ++ key);
    };
}
