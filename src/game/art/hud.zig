//! sheet cells of the hud: hearts, gauges, hand signs and the menu pieces

const engine_shaders_layout = @import("engine:shaders/layout.zig");

const engine_sheet_cell = @import("engine:sheet/cell.zig");
const std = @import("std");
const base_sheet = @import("base/sheet.zig");
const font = @import("font.zig");
const base_font_faces = @import("base/font_faces.zig");

const base_ink = @import("base/ink.zig");

pub const heart_full = engine_sheet_cell.at(0, 22);
pub const heart_half = engine_sheet_cell.at(1, 22);
pub const heart_empty = engine_sheet_cell.at(2, 22);
pub const heart_full_cracked = engine_sheet_cell.at(3, 22);
pub const heart_cracked = engine_sheet_cell.at(7, 22);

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
        return .{
            engine_sheet_cell.at(tx, 45),
            engine_sheet_cell.at(tx + 1, 45),
            engine_sheet_cell.at(tx + 2, 45),
        };
    }
};
pub const cursor = [4]u32{
    engine_sheet_cell.at(71, 45),
    engine_sheet_cell.at(72, 45),
    engine_sheet_cell.at(73, 45),
    engine_sheet_cell.at(74, 45),
};
pub const cursor_px = 5;
pub const static = [4]u32{
    engine_sheet_cell.at(75, 45),
    engine_sheet_cell.at(76, 45),
    engine_sheet_cell.at(77, 45),
    engine_sheet_cell.at(78, 45),
};
pub const separator = engine_sheet_cell.at(79, 45);
pub const heart_flash = engine_sheet_cell.at(80, 45);
pub const heart_chips = [2]u32{ engine_sheet_cell.at(81, 45), engine_sheet_cell.at(82, 45) };
// a sign per class the bag holds, in the classes' order (the blades, then the scrolls): full,
// half and edge on
pub const weapon_sign = [12][3]u32{
    .{ engine_sheet_cell.at(83, 45), engine_sheet_cell.at(84, 45), engine_sheet_cell.at(85, 45) },
    .{ engine_sheet_cell.at(86, 45), engine_sheet_cell.at(87, 45), engine_sheet_cell.at(88, 45) },
    .{ engine_sheet_cell.at(89, 45), engine_sheet_cell.at(90, 45), engine_sheet_cell.at(91, 45) },
    .{ engine_sheet_cell.at(98, 45), engine_sheet_cell.at(99, 45), engine_sheet_cell.at(100, 45) },
    .{
        engine_sheet_cell.at(101, 45),
        engine_sheet_cell.at(102, 45),
        engine_sheet_cell.at(103, 45),
    },
    .{
        engine_sheet_cell.at(104, 45),
        engine_sheet_cell.at(105, 45),
        engine_sheet_cell.at(106, 45),
    },
    .{
        engine_sheet_cell.at(107, 45),
        engine_sheet_cell.at(108, 45),
        engine_sheet_cell.at(109, 45),
    },
    .{
        engine_sheet_cell.at(110, 45),
        engine_sheet_cell.at(111, 45),
        engine_sheet_cell.at(112, 45),
    },
    .{
        engine_sheet_cell.at(113, 45),
        engine_sheet_cell.at(114, 45),
        engine_sheet_cell.at(115, 45),
    },
    .{
        engine_sheet_cell.at(116, 45),
        engine_sheet_cell.at(117, 45),
        engine_sheet_cell.at(118, 45),
    },
    .{ engine_sheet_cell.at(92, 45), engine_sheet_cell.at(93, 45), engine_sheet_cell.at(94, 45) },
    .{ engine_sheet_cell.at(95, 45), engine_sheet_cell.at(96, 45), engine_sheet_cell.at(97, 45) },
};
pub const pad = struct {
    pub const cross = engine_sheet_cell.at(90, 84);
    pub const circle = engine_sheet_cell.at(91, 84);
    pub const square = engine_sheet_cell.at(92, 84);
    pub const triangle = engine_sheet_cell.at(93, 84);
    pub const l1 = engine_sheet_cell.at(94, 84);
    pub const r1 = engine_sheet_cell.at(95, 84);
    pub const l2 = engine_sheet_cell.at(96, 84);
    pub const r2 = engine_sheet_cell.at(97, 84);
    pub const share = engine_sheet_cell.at(90, 85);
    pub const options = engine_sheet_cell.at(91, 85);
    pub const stick = engine_sheet_cell.at(92, 85);
    pub const dpad_up = engine_sheet_cell.at(93, 85);
    pub const dpad_down = engine_sheet_cell.at(94, 85);
    pub const dpad_left = engine_sheet_cell.at(95, 85);
    pub const dpad_right = engine_sheet_cell.at(96, 85);

    pub fn width(cell_bits: u32) u8 {
        const cell: engine_shaders_layout.Cell = @bitCast(cell_bits);
        return base_ink.tile(cell.tx, cell.ty).x1;
    }
};

pub const stamina = struct {
    pub const box = [3]u32{
        engine_sheet_cell.at(5, 42),
        engine_sheet_cell.at(6, 42),
        engine_sheet_cell.at(7, 42),
    };
    pub const fill = [3]u32{
        engine_sheet_cell.at(8, 42),
        engine_sheet_cell.at(9, 42),
        engine_sheet_cell.at(10, 42),
    };
    pub const mana_fill = [3]u32{
        engine_sheet_cell.at(11, 42),
        engine_sheet_cell.at(12, 42),
        engine_sheet_cell.at(13, 42),
    };
    pub const wolf_box = [3]u32{
        engine_sheet_cell.at(18, 42),
        engine_sheet_cell.at(19, 42),
        engine_sheet_cell.at(20, 42),
    };
    pub const wolf_fill = [3]u32{
        engine_sheet_cell.at(21, 42),
        engine_sheet_cell.at(22, 42),
        engine_sheet_cell.at(23, 42),
    };
    pub const width = [3]u8{ 5, 3, 5 };
    pub const fill_px = [3]u8{ 4, 3, 4 };
    pub const fill_in = [3]u8{ 1, 0, 0 };
    pub const fill_cut = cuts(70);
    pub const mana_cut = cuts(92);
    pub const trail = [3]u32{
        engine_sheet_cell.at(78, 44),
        engine_sheet_cell.at(79, 44),
        engine_sheet_cell.at(80, 44),
    };
    pub const trail_cut = cuts(81);
    pub const red_box = [3]u32{
        engine_sheet_cell.at(89, 44),
        engine_sheet_cell.at(90, 44),
        engine_sheet_cell.at(91, 44),
    };

    fn cuts(tx: u8) [3][3]u32 {
        var out: [3][3]u32 = @splat(@splat(engine_sheet_cell.empty));
        var next_tx = tx;
        for (&out, fill_px) |*kind, n| for (kind[0 .. n - 1]) |*cell| {
            cell.* = engine_sheet_cell.at(next_tx, 44);
            next_tx += 1;
        };
        return out;
    }
};

pub const ground_shadow = [2]u32{ engine_sheet_cell.at(0, 45), engine_sheet_cell.at(1, 45) };
pub const next_arrow = engine_sheet_cell.at(10, 45);
pub const talk_bubble = engine_sheet_cell.glowing(engine_sheet_cell.at(9, 45));

test "every face draws every glyph, every ui piece is drawn" {
    @setEvalBranchQuota(1_000_000);
    for (std.enums.values(base_font_faces.Face)) |f| for (0..font.chars.len) |i| {
        try std.testing.expect(!base_sheet.tile_empty(i, font.rows.get(f)));
    };
    for (41..92) |tx| try std.testing.expect(!base_sheet.tile_empty(tx, 45));
    for (70..100) |tx| try std.testing.expect(!base_sheet.tile_empty(tx, 44));
    for ([_]u8{ 0, 1, 2, 3, 7 }) |tx| try std.testing.expect(!base_sheet.tile_empty(tx, 22));
    inline for (comptime std.meta.declarations(pad)) |d| {
        const v = @field(pad, d);
        if (@TypeOf(v) == u32) try std.testing.expect(pad.width(v) >= 9);
    }
    for (font.upright, font.bold) |u, b| {
        try std.testing.expect(u >= 1 and u <= 5 and b > u and b <= 7);
    }
}
