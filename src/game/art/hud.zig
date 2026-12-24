//! sheet cells of the hud: hearts, gauges, hand signs and the menu pieces

const layout = @import("engine:shader/layout.zig");

const cell = @import("engine:sheet/cell.zig");
const std = @import("std");
const base_sheet = @import("base/sheet.zig");
const art_font = @import("font.zig");
const font_face = @import("base/font_face.zig");

const base_ink = @import("base/ink.zig");

pub const heart_full = cell.at(0, 22);
pub const heart_half = cell.at(1, 22);
pub const heart_empty = cell.at(2, 22);
pub const heart_full_cracked = cell.at(3, 22);
pub const heart_cracked = cell.at(7, 22);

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
            cell.at(tx, 45),
            cell.at(tx + 1, 45),
            cell.at(tx + 2, 45),
        };
    }
};
pub const cursor = [4]u32{
    cell.at(71, 45),
    cell.at(72, 45),
    cell.at(73, 45),
    cell.at(74, 45),
};
pub const cursor_px = 5;
pub const static = [4]u32{
    cell.at(75, 45),
    cell.at(76, 45),
    cell.at(77, 45),
    cell.at(78, 45),
};
pub const separator = cell.at(79, 45);
pub const heart_flash = cell.at(80, 45);
pub const heart_chips = [2]u32{ cell.at(81, 45), cell.at(82, 45) };
// a sign per class the bag holds, by its tag (view/ui/hud.zig signs): full, half and edge on;
// one for every level, or a sign per level
pub const weapon_sign = .{
    .hedgecutter = sign_at(83),
    .bridgebreaker = sign_at(86),
    .glowy = sign_at(89),
    .moon = sign_at(98),
    .fallow = sign_at(101),
    .dreck = sign_at(104),
    .reach = sign_at(107),
    .shears = sign_at(110),
    .boulderhead = sign_at(113),
    .wellchain = sign_at(116),
    // the cat each level carries: the black tom, the ginger, the snow kitten
    .kittygun = [3][3]u32{ sign_at(119), sign_at(122), sign_at(125) },
    // the bow each level draws: ivory, the ember vein, the bow of light
    .ebur = [3][3]u32{ sign_at(131), sign_at(134), sign_at(137) },
    .thunder = sign_at(92),
    .fire = sign_at(95),
    // the glove itself, turning (a scroll by kind, its own sign: the user 2026-12-17)
    .glove = sign_at(128),
};

// the vampire's weapon sets, the cyborg's arms and the pirate's weapons by their class, one sign
// each at every level
pub const set_sign = .{
    .talons = sign_at(20),
    .bats = sign_at(23),
    .vein = sign_at(26),
    .shadow = sign_at(29),
    .bloodslash = sign_at(32),
    .saber = sign_at(140),
    .buster = sign_at(143),
    .punch = sign_at(146),
    .staff = sign_at(149),
    .fangs = sign_at(152),
    .iron = sign_at(155),
    .wheel = sign_at(158),
    .umbrella = sign_at(161),
    .thrower = sign_at(164),
    .pipe = sign_at(167),
    .drill = sign_at(170),
    .fork = sign_at(173),
    .flag = sign_at(176),
    .gun = sign_at(179),
    .anchor = sign_at(182),
    .cutlass = sign_at(185),
    .captain = sign_at(188),
};

// a sign's three cells side by side on row 45 from column `x`
fn sign_at(x: u8) [3]u32 {
    return .{
        cell.at(x, 45),
        cell.at(x + 1, 45),
        cell.at(x + 2, 45),
    };
}
pub const pad = struct {
    pub const cross = cell.at(90, 84);
    pub const circle = cell.at(91, 84);
    pub const square = cell.at(92, 84);
    pub const triangle = cell.at(93, 84);
    pub const l1 = cell.at(94, 84);
    pub const r1 = cell.at(95, 84);
    pub const l2 = cell.at(96, 84);
    pub const r2 = cell.at(97, 84);
    pub const share = cell.at(90, 85);
    pub const options = cell.at(91, 85);
    pub const stick = cell.at(92, 85);
    pub const dpad_up = cell.at(93, 85);
    pub const dpad_down = cell.at(94, 85);
    pub const dpad_left = cell.at(95, 85);
    pub const dpad_right = cell.at(96, 85);

    pub fn width(cell_bits: u32) u8 {
        const sheet_cell: layout.Cell = @bitCast(cell_bits);
        return base_ink.tile(sheet_cell.tx, sheet_cell.ty).x1;
    }
};

pub const stamina = struct {
    pub const box = [3]u32{
        cell.at(5, 42),
        cell.at(6, 42),
        cell.at(7, 42),
    };
    pub const fill = [3]u32{
        cell.at(8, 42),
        cell.at(9, 42),
        cell.at(10, 42),
    };
    pub const mana_fill = [3]u32{
        cell.at(11, 42),
        cell.at(12, 42),
        cell.at(13, 42),
    };
    pub const form_box = [3]u32{
        cell.at(18, 42),
        cell.at(19, 42),
        cell.at(20, 42),
    };
    pub const form_fill = [3]u32{
        cell.at(21, 42),
        cell.at(22, 42),
        cell.at(23, 42),
    };
    pub const width = [3]u8{ 5, 3, 5 };
    pub const fill_px = [3]u8{ 4, 3, 4 };
    pub const fill_cut = cuts(70);
    pub const mana_cut = cuts(92);
    pub const trail = [3]u32{
        cell.at(78, 44),
        cell.at(79, 44),
        cell.at(80, 44),
    };
    pub const trail_cut = cuts(81);
    pub const red_box = [3]u32{
        cell.at(89, 44),
        cell.at(90, 44),
        cell.at(91, 44),
    };

    fn cuts(tx: u8) [3][3]u32 {
        var out: [3][3]u32 = @splat(@splat(cell.empty));
        var next_tx = tx;
        for (&out, fill_px) |*kind, n| for (kind[0 .. n - 1]) |*sheet_cell| {
            sheet_cell.* = cell.at(next_tx, 44);
            next_tx += 1;
        };
        return out;
    }
};

pub const ground_shadow = [2]u32{ cell.at(0, 45), cell.at(1, 45) };
pub const next_arrow = cell.at(10, 45);
pub const talk_bubble = cell.glowing(cell.at(9, 45));

test "every face draws every glyph, every ui piece is drawn" {
    @setEvalBranchQuota(1_000_000);
    for (std.enums.values(font_face.Face)) |f| for (0..art_font.chars.len) |i| {
        try std.testing.expect(!base_sheet.tile_empty(i, art_font.rows.get(f)));
    };
    for (41..92) |tx| try std.testing.expect(!base_sheet.tile_empty(tx, 45));
    for (70..100) |tx| try std.testing.expect(!base_sheet.tile_empty(tx, 44));
    for ([_]u8{ 0, 1, 2, 3, 7 }) |tx| try std.testing.expect(!base_sheet.tile_empty(tx, 22));
    inline for (comptime std.meta.declarations(pad)) |d| {
        const v = @field(pad, d);
        if (@TypeOf(v) == u32) try std.testing.expect(pad.width(v) >= 9);
    }
    for (art_font.upright, art_font.bold) |u, b| {
        try std.testing.expect(u >= 1 and u <= 5 and b > u and b <= 7);
    }
}
