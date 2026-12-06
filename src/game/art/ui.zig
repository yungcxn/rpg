//! sheet cells of the hud: hearts, the font and the menu pieces

const std = @import("std");
const engine = @import("engine");

const cell_file = @import("cell.zig");
const sheet_file = @import("sheet.zig");

const cell = cell_file.cell;
const glowing = cell_file.glowing;
const empty = cell_file.empty;
const pixel = sheet_file.pixel;
const tile_px = engine.Renderer.tile_px;
const Cell = engine.Renderer.Cell;

pub const heart_full = cell(0, 22);
pub const heart_half = cell(1, 22);
pub const heart_empty = cell(2, 22);

pub const font = struct {
    pub const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,!?'-:+";
    pub const Face = enum { plain, bold, cursive, gild, dark };
    pub const rows = std.enums.EnumArray(Face, u8).init(.{
        .plain = 44,
        .bold = 19,
        .cursive = 20,
        .gild = 95,
        .dark = 94,
    });
    pub const line = 10;
    pub const cap = 7;
    pub const descender = 2;
    pub const space = 2;
    pub const cursive_lead = 1;
    pub const upright = widths(.plain);
    pub const cursive = widths(.cursive);
    pub const bold = widths(.bold);

    fn widths(face: Face) [chars.len]u8 {
        @setEvalBranchQuota(1_000_000);
        var out: [chars.len]u8 = undefined;
        for (&out, 0..) |*w, i| {
            w.* = 0;
            for (0..tile_px) |y| for (0..tile_px) |x| {
                const p = pixel(i * tile_px + x, @as(usize, rows.get(face)) * tile_px + y);
                if (p > 1) w.* = @max(w.*, x + 1);
            };
        }
        return out;
    }
};

pub fn glyph_index(ch: u8) ?u8 {
    const i = std.mem.indexOfScalar(u8, font.chars, ch) orelse return null;
    return @intCast(i);
}

pub fn glyph(i: u8, face: font.Face) u32 {
    return cell(i, font.rows.get(face));
}

pub fn is_glyph(c: u32) bool {
    const at: Cell = @bitCast(c);
    for (font.rows.values) |row| if (at.ty == row and at.tx < font.chars.len) return true;
    return false;
}

pub const plate = struct {
    pub const top = row3(41);
    pub const glint = row3(44);
    pub const bottom = row3(47);
    pub const middle_px = [3]u8{ 16, 4, 2 };
    pub const middle = [3][3]u32{ row3(50), row3(53), row3(56) };
    pub const band = 6;
    pub const right_in = 14;
    pub const min_h = 2 * band;
    pub const line = row3(59);
    pub const tab = row3(62);
    pub const tab_red = row3(65);
    pub const key = row3(68);
    pub const end_px = 4;
    pub const mid_px = 8;
    pub const tab_h = 15;
    pub const key_h = 10;

    fn row3(tx: u8) [3]u32 {
        return .{ cell(tx, 45), cell(tx + 1, 45), cell(tx + 2, 45) };
    }
};
pub const cursor = [4]u32{ cell(71, 45), cell(72, 45), cell(73, 45), cell(74, 45) };
pub const cursor_px = 5;
pub const static = [4]u32{ cell(75, 45), cell(76, 45), cell(77, 45), cell(78, 45) };
pub const separator = cell(79, 45);
pub const heart_flash = cell(80, 45);
pub const heart_chips = [2]u32{ cell(81, 45), cell(82, 45) };
pub const weapon_sign = [5][3]u32{
    .{ cell(83, 45), cell(84, 45), cell(85, 45) },
    .{ cell(86, 45), cell(87, 45), cell(88, 45) },
    .{ cell(89, 45), cell(90, 45), cell(91, 45) },
    .{ cell(92, 45), cell(93, 45), cell(94, 45) },
    .{ cell(95, 45), cell(96, 45), cell(97, 45) },
};
pub const pad = struct {
    pub const cross = cell(90, 84);
    pub const circle = cell(91, 84);
    pub const square = cell(92, 84);
    pub const triangle = cell(93, 84);
    pub const l1 = cell(94, 84);
    pub const r1 = cell(95, 84);
    pub const l2 = cell(96, 84);
    pub const r2 = cell(97, 84);
    pub const share = cell(90, 85);
    pub const options = cell(91, 85);
    pub const stick = cell(92, 85);
    pub const dpad_up = cell(93, 85);
    pub const dpad_down = cell(94, 85);
    pub const dpad_left = cell(95, 85);
    pub const dpad_right = cell(96, 85);

    pub fn width(c: u32) u8 {
        @setEvalBranchQuota(100_000);
        const at: Cell = @bitCast(c);
        var w: u8 = 0;
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const p = pixel(@as(usize, at.tx) * tile_px + x, @as(usize, at.ty) * tile_px + y);
            if (p != 0) w = @max(w, @as(u8, @intCast(x + 1)));
        };
        return w;
    }
};

pub const stamina = struct {
    pub const box = [3]u32{ cell(5, 42), cell(6, 42), cell(7, 42) };
    pub const fill = [3]u32{ cell(8, 42), cell(9, 42), cell(10, 42) };
    pub const mana_fill = [3]u32{ cell(11, 42), cell(12, 42), cell(13, 42) };
    pub const wolf_box = [3]u32{ cell(18, 42), cell(19, 42), cell(20, 42) };
    pub const wolf_fill = [3]u32{ cell(21, 42), cell(22, 42), cell(23, 42) };
    pub const width = [3]u8{ 5, 3, 5 };
    pub const middles = 8;
    pub const pieces = middles + 2;
    pub const fill_px = [3]u8{ 4, 3, 4 };
    pub const fill_in = [3]u8{ 1, 0, 0 };
    pub const fill_total = fill_px[0] + middles * fill_px[1] + fill_px[2];
    pub const fill_cut = cuts(70);
    pub const trail = [3]u32{ cell(78, 44), cell(79, 44), cell(80, 44) };
    pub const trail_cut = cuts(81);
    pub const red_box = [3]u32{ cell(89, 44), cell(90, 44), cell(91, 44) };

    fn cuts(tx: u8) [3][3]u32 {
        var out: [3][3]u32 = @splat(@splat(empty));
        var at = tx;
        for (&out, fill_px) |*kind, n| for (kind[0 .. n - 1]) |*c| {
            c.* = cell(at, 44);
            at += 1;
        };
        return out;
    }
};

pub const ground_shadow = [2]u32{ cell(0, 45), cell(1, 45) };
pub const next_arrow = cell(10, 45);
pub const talk_bubble = glowing(cell(9, 45));
