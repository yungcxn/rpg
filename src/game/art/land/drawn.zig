//! the pieces of the land page, a set each: where they lie on assets/land.png, and their paints

const Piece = @import("Piece.zig");

pub const land = struct {
    pub const lime: Piece = .{ .tx = 5, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const mid0: Piece = .{ .tx = 5, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const mid2: Piece = .{ .tx = 6, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const green: Piece.Paint = .{ .of = lime, .swaps = &.{.{ .lime, .green }} };
    pub const beach: Piece.Paint = .{ .of = lime, .swaps = &.{.{ .lime, .sand }} };
    pub const wet: Piece.Paint = .{ .of = lime, .swaps = &.{.{ .lime, .peach }} };
    pub const navy: Piece.Paint = .{ .of = lime, .swaps = &.{.{ .lime, .navy }} };
    pub const green_a: Piece = .{ .tx = 6, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const green_b: Piece = .{ .tx = 7, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const heath: Piece = .{ .tx = 7, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const heath_a: Piece = .{ .tx = 8, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const wet_a: Piece = .{ .tx = 8, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const wet_b: Piece = .{ .tx = 9, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const beach_a: Piece = .{ .tx = 9, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const heap: Piece = .{ .tx = 10, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const heap_a: Piece = .{ .tx = 10, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const heap_b: Piece = .{ .tx = 11, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const heap_c: Piece = .{ .tx = 11, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const heap_d: Piece = .{ .tx = 12, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const navy_a: Piece = .{ .tx = 12, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const water: Piece = .{ .tx = 13, .ty = 0, .w = 1, .h = 1, .flat = true };
    pub const water_b: Piece = .{ .tx = 13, .ty = 1, .w = 1, .h = 1, .flat = true };
    pub const edge1: Piece = .{ .tx = 13, .ty = 2, .w = 1, .h = 1, .flat = true };
    pub const edge2: Piece = .{ .tx = 13, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const edge3: Piece = .{ .tx = 13, .ty = 4, .w = 1, .h = 1, .flat = true };
    pub const edge3b: Piece = .{ .tx = 13, .ty = 5, .w = 1, .h = 1, .flat = true };
    pub const edge4: Piece = .{ .tx = 13, .ty = 10, .w = 1, .h = 1, .flat = true };
    pub const edge5: Piece = .{ .tx = 13, .ty = 11, .w = 1, .h = 1, .flat = true };
    pub const edge6: Piece = .{ .tx = 13, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const edge7: Piece = .{ .tx = 13, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const edge8: Piece = .{ .tx = 14, .ty = 0, .w = 1, .h = 1, .flat = true };
    pub const edge9: Piece = .{ .tx = 14, .ty = 1, .w = 1, .h = 1, .flat = true };
    pub const edge10: Piece = .{ .tx = 14, .ty = 2, .w = 1, .h = 1, .flat = true };
    pub const edge11: Piece = .{ .tx = 14, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const edge12: Piece = .{ .tx = 14, .ty = 4, .w = 1, .h = 1, .flat = true };
    pub const edge12b: Piece = .{ .tx = 14, .ty = 5, .w = 1, .h = 1, .flat = true };
    pub const edge13: Piece = .{ .tx = 14, .ty = 8, .w = 1, .h = 1, .flat = true };
    pub const edge14: Piece = .{ .tx = 14, .ty = 9, .w = 1, .h = 1, .flat = true };
    pub const c_his: Piece = .{ .tx = 11, .ty = 10, .w = 2, .h = 2 };
    pub const c_linden: Piece = .{ .tx = 0, .ty = 10, .w = 3, .h = 4 };
    pub const c_oak: Piece = .{ .tx = 3, .ty = 10, .w = 4, .h = 3 };
    pub const c_rowan: Piece = .{ .tx = 8, .ty = 0, .w = 3, .h = 3 };
    pub const c_poplar: Piece = .{ .tx = 1, .ty = 0, .w = 2, .h = 4 };
    pub const c_chestnut: Piece = .{ .tx = 8, .ty = 7, .w = 3, .h = 3 };
    pub const c_shorepine: Piece = .{ .tx = 3, .ty = 0, .w = 5, .h = 3 };
    pub const t_his: Piece = .{ .tx = 11, .ty = 0, .w = 2, .h = 3, .stands = 47 };
    pub const t_stout: Piece = .{ .tx = 7, .ty = 10, .w = 4, .h = 3, .stands = 47 };
    pub const t_thin: Piece = .{ .tx = 11, .ty = 8, .w = 3, .h = 2, .stands = 31 };
    pub const t_red: Piece = .{ .tx = 10, .ty = 3, .w = 3, .h = 3, .stands = 47 };
    pub const t_birch: Piece = .{ .tx = 1, .ty = 8, .w = 1, .h = 2, .stands = 31 };
    pub const c_his_gold: Piece.Paint = .{
        .of = c_his,
        .swaps = &.{
            .{ .sand, .orange }, .{ .lime, .sand }, .{ .green, .lime }, .{ .navy, .green },
        },
    };
    pub const c_his_cool: Piece.Paint = .{
        .of = c_his,
        .swaps = &.{ .{ .sand, .lime }, .{ .lime, .green }, .{ .green, .navy }, .{ .navy, .ink } },
    };
    pub const c_linden_silver: Piece.Paint = .{
        .of = c_linden,
        .swaps = &.{ .{ .sand, .snow }, .{ .lime, .sky } },
    };
    pub const c_oak_copper: Piece.Paint = .{
        .of = c_oak,
        .swaps = &.{ .{ .lime, .orange }, .{ .green, .rust }, .{ .navy, .wine } },
    };
    pub const c_rowan_maple: Piece.Paint = .{
        .of = c_rowan,
        .swaps = &.{ .{ .lime, .orange }, .{ .green, .red }, .{ .navy, .wine } },
    };
    pub const c_poplar_autumn: Piece.Paint = .{
        .of = c_poplar,
        .swaps = &.{ .{ .lime, .orange }, .{ .green, .rust }, .{ .navy, .wine } },
    };
    pub const c_chestnut_cool: Piece.Paint = .{
        .of = c_chestnut,
        .swaps = &.{ .{ .sand, .lime }, .{ .lime, .green }, .{ .green, .navy }, .{ .navy, .ink } },
    };
    pub const c_shorepine_own: Piece.Paint = .{
        .of = c_shorepine,
        .swaps = &.{ .{ .lime, .sand }, .{ .green, .lime }, .{ .navy, .green }, .{ .ink, .navy } },
        .outline = true,
    };
    pub const root_red: Piece = .{ .tx = 2, .ty = 4, .w = 8, .h = 3, .stands = 47 };
    pub const mid_red: Piece = .{ .tx = 2, .ty = 7, .w = 6, .h = 3 };
    pub const disc: Piece = .{ .tx = 11, .ty = 6, .w = 6, .h = 2 };
    pub const band_a: Piece = .{ .tx = 3, .ty = 3, .w = 2, .h = 1 };
    pub const band_b: Piece = .{ .tx = 3, .ty = 13, .w = 2, .h = 1 };
    pub const root_red_far: Piece.Paint = .{
        .of = root_red,
        .swaps = &.{ .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy }, .{ .navy, .ink } },
    };
    pub const mid_red_far: Piece.Paint = .{
        .of = mid_red,
        .swaps = &.{ .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy }, .{ .navy, .ink } },
    };
    pub const root_cherry: Piece.Paint = .{
        .of = root_red,
        .swaps = &.{ .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy }, .{ .navy, .wine } },
    };
    pub const root_cherry_far: Piece.Paint = .{
        .of = root_red,
        .swaps = &.{ .{ .orange, .wine }, .{ .rust, .navy }, .{ .wine, .ink } },
    };
    pub const mid_cherry: Piece.Paint = .{
        .of = mid_red,
        .swaps = &.{ .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy }, .{ .navy, .wine } },
    };
    pub const mid_cherry_far: Piece.Paint = .{
        .of = mid_red,
        .swaps = &.{ .{ .orange, .wine }, .{ .rust, .navy }, .{ .wine, .ink } },
    };
    pub const root_drowned: Piece.Paint = .{
        .of = root_red,
        .swaps = &.{ .{ .orange, .blue }, .{ .rust, .navy }, .{ .wine, .navy }, .{ .navy, .ink } },
    };
    pub const root_drowned_far: Piece.Paint = .{
        .of = root_red,
        .swaps = &.{ .{ .orange, .navy }, .{ .rust, .ink }, .{ .wine, .ink }, .{ .navy, .ink } },
    };
    pub const mid_drowned: Piece.Paint = .{
        .of = mid_red,
        .swaps = &.{ .{ .orange, .blue }, .{ .rust, .navy }, .{ .wine, .navy }, .{ .navy, .ink } },
    };
    pub const mid_drowned_far: Piece.Paint = .{
        .of = mid_red,
        .swaps = &.{ .{ .orange, .navy }, .{ .rust, .ink }, .{ .wine, .ink }, .{ .navy, .ink } },
    };
    pub const strand0: Piece = .{ .tx = 0, .ty = 0, .w = 1, .h = 5 };
    pub const strand0_far: Piece.Paint = .{
        .of = strand0,
        .swaps = &.{
            .{ .wine, .navy },    .{ .orange, .rust }, .{ .purple, .navy }, .{ .pink, .purple },
            .{ .peach, .purple }, .{ .snow, .pink },
        },
    };
    pub const strand1: Piece = .{ .tx = 0, .ty = 5, .w = 1, .h = 5 };
    pub const strand1_far: Piece.Paint = .{
        .of = strand1,
        .swaps = &.{
            .{ .wine, .navy },    .{ .orange, .rust }, .{ .purple, .navy }, .{ .pink, .purple },
            .{ .peach, .purple }, .{ .snow, .pink },
        },
    };
    pub const strand2: Piece = .{ .tx = 1, .ty = 4, .w = 1, .h = 4 };
    pub const strand2_far: Piece.Paint = .{
        .of = strand2,
        .swaps = &.{
            .{ .wine, .navy },    .{ .orange, .rust }, .{ .purple, .navy }, .{ .pink, .purple },
            .{ .peach, .purple }, .{ .snow, .pink },
        },
    };
    pub const hatch: Piece = .{ .tx = 14, .ty = 10, .w = 1, .h = 1, .flat = true };
    pub const litter: Piece = .{ .tx = 14, .ty = 11, .w = 1, .h = 1, .flat = true };
    pub const stones: Piece = .{ .tx = 14, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const petal: Piece = .{ .tx = 14, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const tufts: Piece = .{ .tx = 15, .ty = 0, .w = 1, .h = 1, .flat = true };
    pub const tuftg: Piece = .{ .tx = 15, .ty = 1, .w = 1, .h = 1, .flat = true };
    pub const falling: Piece = .{ .tx = 15, .ty = 2, .w = 1, .h = 1 };
};

pub const cherry = struct {
    pub const weeping: Piece = .{ .tx = 17, .ty = 0, .w = 7, .h = 8, .stands = 123 };
    pub const tail0: Piece = .{ .tx = 15, .ty = 8, .w = 1, .h = 5, .stands = 90 };
    pub const tail1: Piece = .{ .tx = 16, .ty = 8, .w = 1, .h = 4, .stands = 94 };
    pub const tail2: Piece = .{ .tx = 16, .ty = 12, .w = 1, .h = 2, .stands = 78 };
    pub const tail3: Piece = .{ .tx = 17, .ty = 8, .w = 1, .h = 2, .stands = 81 };
    pub const tail4: Piece = .{ .tx = 15, .ty = 13, .w = 1, .h = 1, .stands = 64 };
    pub const tail5: Piece = .{ .tx = 17, .ty = 10, .w = 1, .h = 2, .stands = 80 };
    pub const tail6: Piece = .{ .tx = 17, .ty = 12, .w = 1, .h = 2, .stands = 72 };
    pub const tail7: Piece = .{ .tx = 15, .ty = 3, .w = 1, .h = 3, .stands = 82 };
    pub const tail8: Piece = .{ .tx = 16, .ty = 0, .w = 1, .h = 5, .stands = 96 };
};

pub const iron = struct {
    pub const base: Piece = .{ .tx = 49, .ty = 11, .w = 6, .h = 3, .stands = 40 };
    pub const seg: Piece = .{ .tx = 59, .ty = 4, .w = 2, .h = 2, .stands = 31 };
    pub const seg_white: Piece.Paint = .{
        .of = seg,
        .swaps = &.{ .{ .orange, .snow }, .{ .red, .sky }, .{ .wine, .blue } },
    };
    pub const climb_front: Piece = .{ .tx = 55, .ty = 5, .w = 4, .h = 4, .stands = 63 };
    pub const climb_back: Piece = .{ .tx = 56, .ty = 0, .w = 4, .h = 2, .stands = 47 };
    pub const mast_crown: Piece = .{ .tx = 49, .ty = 6, .w = 6, .h = 5, .stands = 79 };
    pub const rings: Piece = .{ .tx = 38, .ty = 0, .w = 6, .h = 7, .stands = 103 };
    pub const lamp: Piece = .{ .tx = 38, .ty = 13, .w = 2, .h = 1, .stands = 8 };
    pub const lamp_lit: Piece.Paint = .{ .of = lamp, .swaps = &.{.{ .red, .orange }} };
    pub const pylon: Piece = .{ .tx = 32, .ty = 0, .w = 6, .h = 10, .stands = 150 };
    pub const pylon_white: Piece.Paint = .{
        .of = pylon,
        .swaps = &.{ .{ .orange, .snow }, .{ .red, .sky }, .{ .wine, .blue } },
    };
    pub const pylon_blue: Piece.Paint = .{
        .of = pylon,
        .swaps = &.{ .{ .orange, .sky }, .{ .red, .blue }, .{ .wine, .navy } },
    };
    pub const pylon_rust: Piece.Paint = .{ .of = pylon, .swaps = &.{.{ .red, .rust }} };
    pub const foot: Piece = .{ .tx = 55, .ty = 9, .w = 4, .h = 4, .stands = 63 };
    pub const foot_red: Piece.Paint = .{ .of = foot, .swaps = &.{.{ .rust, .red }} };
    pub const foot_white: Piece.Paint = .{
        .of = foot,
        .swaps = &.{ .{ .orange, .snow }, .{ .rust, .sky }, .{ .wine, .blue } },
    };
    pub const foot_blue: Piece.Paint = .{
        .of = foot,
        .swaps = &.{ .{ .orange, .sky }, .{ .rust, .blue }, .{ .wine, .navy } },
    };
    pub const neck: Piece = .{ .tx = 59, .ty = 6, .w = 2, .h = 2, .stands = 31 };
    pub const neck_red: Piece.Paint = .{ .of = neck, .swaps = &.{.{ .rust, .red }} };
    pub const neck_white: Piece.Paint = .{
        .of = neck,
        .swaps = &.{ .{ .orange, .snow }, .{ .rust, .sky }, .{ .wine, .blue } },
    };
    pub const neck_blue: Piece.Paint = .{
        .of = neck,
        .swaps = &.{ .{ .orange, .sky }, .{ .rust, .blue }, .{ .wine, .navy } },
    };
    pub const arms: Piece = .{ .tx = 32, .ty = 10, .w = 6, .h = 4, .stands = 51 };
    pub const arms_red: Piece.Paint = .{ .of = arms, .swaps = &.{.{ .rust, .red }} };
    pub const arms_white: Piece.Paint = .{
        .of = arms,
        .swaps = &.{ .{ .orange, .snow }, .{ .rust, .sky }, .{ .wine, .blue } },
    };
    pub const arms_blue: Piece.Paint = .{
        .of = arms,
        .swaps = &.{ .{ .orange, .sky }, .{ .rust, .blue }, .{ .wine, .navy } },
    };
    pub const cabin: Piece = .{ .tx = 18, .ty = 8, .w = 4, .h = 6, .stands = 84 };
    pub const reef0: Piece = .{ .tx = 40, .ty = 13, .w = 2, .h = 1, .stands = 13 };
    pub const reef1: Piece = .{ .tx = 46, .ty = 6, .w = 1, .h = 1, .stands = 8 };
    pub const reef2: Piece = .{ .tx = 42, .ty = 13, .w = 2, .h = 1, .stands = 11 };
    pub const tower: Piece = .{ .tx = 24, .ty = 0, .w = 8, .h = 14, .stands = 215 };
    pub const pave: Piece = .{ .tx = 22, .ty = 11, .w = 1, .h = 3, .flat = true };
    pub const pave_worn: Piece = .{ .tx = 46, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const pave_worn2: Piece = .{ .tx = 59, .ty = 8, .w = 1, .h = 2, .flat = true };
    pub const rails: Piece = .{ .tx = 23, .ty = 11, .w = 1, .h = 3, .flat = true };
    pub const kerb_side: Piece = .{ .tx = 47, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const kerb_side_drop: Piece = .{ .tx = 47, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const kerb_front: Piece = .{ .tx = 48, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const kerb_corner: Piece = .{ .tx = 48, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const wall: Piece = .{ .tx = 56, .ty = 2, .w = 3, .h = 2, .stands = 31 };
    pub const wall_end: Piece = .{ .tx = 59, .ty = 10, .w = 1, .h = 2, .stands = 31 };
    pub const bank: Piece = .{ .tx = 59, .ty = 2, .w = 3, .h = 2, .stands = 31 };
    pub const steps: Piece = .{ .tx = 53, .ty = 0, .w = 3, .h = 5, .stands = 74 };
    pub const crane: Piece = .{ .tx = 44, .ty = 0, .w = 9, .h = 6, .stands = 95 };
    pub const hook: Piece = .{ .tx = 53, .ty = 5, .w = 1, .h = 1, .stands = 6 };
    pub const wreck: Piece = .{ .tx = 38, .ty = 7, .w = 11, .h = 6, .stands = 67 };
    pub const stone0: Piece = .{ .tx = 44, .ty = 6, .w = 2, .h = 1, .stands = 14 };
    pub const stone1: Piece = .{ .tx = 54, .ty = 5, .w = 1, .h = 1, .stands = 13 };
    pub const stone2: Piece = .{ .tx = 55, .ty = 13, .w = 1, .h = 1, .stands = 10 };
    pub const stone3: Piece = .{ .tx = 44, .ty = 13, .w = 2, .h = 1, .stands = 15 };
    pub const stone4: Piece = .{ .tx = 56, .ty = 4, .w = 1, .h = 1, .stands = 13 };
    pub const stone5: Piece = .{ .tx = 56, .ty = 13, .w = 1, .h = 1, .stands = 10 };
    pub const stake_low: Piece = .{ .tx = 59, .ty = 12, .w = 1, .h = 2, .stands = 19 };
    pub const stake: Piece = .{ .tx = 60, .ty = 0, .w = 1, .h = 2, .stands = 24 };
    pub const buoy: Piece = .{ .tx = 22, .ty = 8, .w = 2, .h = 3, .stands = 47 };
};

pub const rock = struct {
    pub const cut_way_left: Piece = .{ .tx = 60, .ty = 11, .w = 1, .h = 2, .flat = true };
    pub const cut_way_right: Piece = .{ .tx = 72, .ty = 2, .w = 1, .h = 2, .flat = true };
    pub const cut_way: Piece = .{ .tx = 70, .ty = 2, .w = 2, .h = 2, .flat = true };
    pub const cut_grass: Piece = .{ .tx = 75, .ty = 8, .w = 1, .h = 2, .flat = true };
    pub const cut_shade: Piece = .{ .tx = 75, .ty = 10, .w = 1, .h = 2, .flat = true };
    pub const cut_left_foot_high: Piece = .{ .tx = 66, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_right_foot_high: Piece = .{ .tx = 67, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_left_foot_low: Piece = .{ .tx = 68, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_dark: Piece = .{ .tx = 69, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_right_foot_low: Piece = .{ .tx = 70, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_lit: Piece = .{ .tx = 71, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_left_under: Piece = .{ .tx = 72, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_right_under: Piece = .{ .tx = 76, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const cut_left_foot_high_lip: Piece = .{ .tx = 76, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const cut_left_lip: Piece = .{ .tx = 77, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const cut_right_foot_high_lip: Piece = .{ .tx = 77, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const cut_right_lip: Piece = .{ .tx = 77, .ty = 8, .w = 1, .h = 1, .flat = true };
    pub const cut_left_end_foot: Piece = .{ .tx = 77, .ty = 9, .w = 1, .h = 1, .flat = true };
    pub const cut_right_end_foot: Piece = .{ .tx = 77, .ty = 10, .w = 1, .h = 1, .flat = true };
    pub const cut_left_end: Piece = .{ .tx = 77, .ty = 11, .w = 1, .h = 1, .flat = true };
    pub const cut_right_end: Piece = .{ .tx = 77, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const lip: Piece = .{ .tx = 61, .ty = 0, .w = 4, .h = 2, .flat = true };
    pub const face: Piece = .{ .tx = 62, .ty = 2, .w = 4, .h = 2, .flat = true };
    pub const foot: Piece = .{ .tx = 65, .ty = 0, .w = 4, .h = 2, .flat = true };
    pub const shade: Piece = .{ .tx = 77, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const along_way: Piece = .{ .tx = 73, .ty = 8, .w = 2, .h = 2, .flat = true };
    pub const along_north: Piece = .{ .tx = 73, .ty = 10, .w = 2, .h = 2, .flat = true };
    pub const along_south: Piece = .{ .tx = 73, .ty = 12, .w = 2, .h = 2, .flat = true };
    pub const along_shade: Piece = .{ .tx = 78, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const far_foot_a: Piece = .{ .tx = 78, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const own_lip_a_end: Piece = .{ .tx = 78, .ty = 8, .w = 1, .h = 1, .flat = true };
    pub const shade_end: Piece = .{ .tx = 78, .ty = 9, .w = 1, .h = 1, .flat = true };
    pub const along_way_top: Piece = .{ .tx = 75, .ty = 12, .w = 1, .h = 2, .flat = true };
    pub const along_grass: Piece = .{ .tx = 78, .ty = 10, .w = 1, .h = 1, .flat = true };
    pub const far_foot_b: Piece = .{ .tx = 78, .ty = 11, .w = 1, .h = 1, .flat = true };
    pub const far_over: Piece = .{ .tx = 78, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const own_lip_b_end: Piece = .{ .tx = 78, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const own_lip_a: Piece = .{ .tx = 79, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const own_under_foot: Piece = .{ .tx = 79, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const own_lip_b: Piece = .{ .tx = 79, .ty = 8, .w = 1, .h = 1, .flat = true };
    pub const own_under: Piece = .{ .tx = 79, .ty = 9, .w = 1, .h = 1, .flat = true };
    pub const far_over_lip: Piece = .{ .tx = 79, .ty = 10, .w = 1, .h = 1, .flat = true };
    pub const far_foot_a_end: Piece = .{ .tx = 79, .ty = 11, .w = 1, .h = 1, .flat = true };
    pub const far_foot_b_end: Piece = .{ .tx = 79, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const turn_tip: Piece = .{ .tx = 76, .ty = 8, .w = 1, .h = 2, .flat = true };
    pub const bend_lip: Piece = .{ .tx = 79, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const bend_line_one: Piece = .{ .tx = 80, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const bend_foot: Piece = .{ .tx = 80, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const bend_shade: Piece = .{ .tx = 80, .ty = 8, .w = 1, .h = 1, .flat = true };
    pub const bend_lip_top: Piece = .{ .tx = 80, .ty = 9, .w = 1, .h = 1, .flat = true };
    pub const bend_lip_end: Piece = .{ .tx = 80, .ty = 10, .w = 1, .h = 1, .flat = true };
    pub const bend_foot_top_lip: Piece = .{ .tx = 80, .ty = 11, .w = 1, .h = 1, .flat = true };
    pub const bend_foot_low: Piece = .{ .tx = 80, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const bend_lip_foot: Piece = .{ .tx = 80, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const bend_side_one: Piece = .{ .tx = 81, .ty = 0, .w = 1, .h = 1, .flat = true };
    pub const bend_foot_lip: Piece = .{ .tx = 81, .ty = 1, .w = 1, .h = 1, .flat = true };
    pub const bend_side_top: Piece = .{ .tx = 81, .ty = 2, .w = 1, .h = 1, .flat = true };
    pub const bend_side_low: Piece = .{ .tx = 81, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const bend_side: Piece = .{ .tx = 81, .ty = 4, .w = 1, .h = 1, .flat = true };
    pub const lip_wave: Piece = .{ .tx = 66, .ty = 2, .w = 4, .h = 2, .flat = true };
    pub const foot_wave: Piece = .{ .tx = 69, .ty = 0, .w = 4, .h = 2, .flat = true };
    pub const shade_wave: Piece = .{ .tx = 60, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const bend_line_top: Piece = .{ .tx = 81, .ty = 5, .w = 1, .h = 1, .flat = true };
    pub const bend_line_low: Piece = .{ .tx = 81, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const bend_lip_low: Piece = .{ .tx = 81, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const bend_foot_top: Piece = .{ .tx = 81, .ty = 8, .w = 1, .h = 1, .flat = true };
    pub const bend_lip_mid: Piece = .{ .tx = 81, .ty = 9, .w = 1, .h = 1, .flat = true };
    pub const bend_foot_mid: Piece = .{ .tx = 81, .ty = 10, .w = 1, .h = 1, .flat = true };
    pub const bend_line: Piece = .{ .tx = 81, .ty = 11, .w = 1, .h = 1, .flat = true };
    pub const dark_wall: Piece = .{ .tx = 73, .ty = 6, .w = 4, .h = 2, .flat = true };
    pub const night: Piece = .{ .tx = 81, .ty = 12, .w = 1, .h = 1, .flat = true };
    pub const mouth: Piece = .{ .tx = 73, .ty = 0, .w = 8, .h = 6, .stands = 88 };
    pub const hill: Piece = .{ .tx = 61, .ty = 4, .w = 12, .h = 9, .stands = 136 };
    pub const root_long: Piece = .{ .tx = 60, .ty = 8, .w = 1, .h = 3 };
    pub const root_short: Piece = .{ .tx = 76, .ty = 10, .w = 1, .h = 2 };
    pub const ledge: Piece = .{ .tx = 62, .ty = 13, .w = 2, .h = 1 };
    pub const scree: Piece = .{ .tx = 64, .ty = 13, .w = 2, .h = 1, .stands = 12 };
};

pub const bridge = struct {
    const we_red_left: []const Piece.Swap = &.{
        .{ .pink, .orange }, .{ .rust, .orange }, .{ .navy, .wine },  .{ .purple, .wine },
        .{ .blue, .red },    .{ .lime, .sand },   .{ .sky, .orange },
    };
    const we_red_right: []const Piece.Swap = &.{
        .{ .pink, .orange }, .{ .rust, .wine },   .{ .navy, .orange }, .{ .purple, .red },
        .{ .blue, .wine },   .{ .lime, .orange }, .{ .sky, .sand },
    };
    const ns_red_left: []const Piece.Swap = &.{
        .{ .navy, .wine }, .{ .pink, .orange }, .{ .rust, .orange }, .{ .lime, .sand },
    };
    const ns_red_right: []const Piece.Swap = &.{
        .{ .navy, .orange }, .{ .pink, .wine }, .{ .rust, .sand }, .{ .lime, .orange },
    };
    const we_stone: []const Piece.Swap = &.{ .{ .peach, .snow }, .{ .pink, .sky } };
    const we_sandstone: []const Piece.Swap = &.{
        .{ .sky, .sand }, .{ .blue, .orange }, .{ .snow, .sand }, .{ .pink, .peach },
    };
    const we_stone_left: []const Piece.Swap = &.{
        .{ .peach, .snow }, .{ .pink, .sky },  .{ .purple, .blue }, .{ .wine, .navy },
        .{ .green, .sky },  .{ .rust, .blue }, .{ .red, .navy },
    };
    const we_stone_right: []const Piece.Swap = &.{
        .{ .peach, .snow }, .{ .pink, .navy }, .{ .purple, .sky }, .{ .wine, .sky },
        .{ .green, .blue }, .{ .rust, .navy }, .{ .red, .blue },
    };
    const we_sandstone_left: []const Piece.Swap = &.{
        .{ .blue, .rust },  .{ .snow, .sand },   .{ .navy, .wine },   .{ .sky, .orange },
        .{ .peach, .sand }, .{ .pink, .orange }, .{ .purple, .rust }, .{ .green, .orange },
        .{ .red, .wine },
    };
    const we_sandstone_right: []const Piece.Swap = &.{
        .{ .blue, .rust },  .{ .snow, .sand }, .{ .navy, .wine },     .{ .sky, .orange },
        .{ .peach, .sand }, .{ .pink, .wine }, .{ .purple, .orange }, .{ .wine, .orange },
        .{ .green, .rust }, .{ .rust, .wine }, .{ .red, .rust },
    };
    const we_stone_left_far: []const Piece.Swap = &.{
        .{ .peach, .navy }, .{ .pink, .sky },  .{ .purple, .blue }, .{ .wine, .navy },
        .{ .green, .sky },  .{ .rust, .blue }, .{ .red, .navy },
    };
    const we_stone_right_far: []const Piece.Swap = &.{
        .{ .peach, .navy }, .{ .pink, .navy }, .{ .purple, .sky }, .{ .wine, .sky },
        .{ .green, .blue }, .{ .rust, .navy }, .{ .red, .blue },
    };
    const we_sandstone_left_far: []const Piece.Swap = &.{
        .{ .blue, .rust },  .{ .snow, .sand },   .{ .navy, .wine },   .{ .sky, .orange },
        .{ .peach, .wine }, .{ .pink, .orange }, .{ .purple, .rust }, .{ .green, .orange },
        .{ .red, .wine },
    };
    const we_sandstone_right_far: []const Piece.Swap = &.{
        .{ .blue, .rust },  .{ .snow, .sand }, .{ .navy, .wine },     .{ .sky, .orange },
        .{ .peach, .wine }, .{ .pink, .wine }, .{ .purple, .orange }, .{ .wine, .orange },
        .{ .green, .rust }, .{ .rust, .wine }, .{ .red, .rust },
    };
    const ns_stone: []const Piece.Swap = &.{.{ .peach, .snow }};
    const ns_sandstone: []const Piece.Swap = &.{
        .{ .sky, .sand }, .{ .blue, .orange }, .{ .snow, .sand }, .{ .navy, .wine },
    };
    const ns_stone_left: []const Piece.Swap = &.{ .{ .pink, .sky }, .{ .wine, .navy } };
    const ns_stone_right: []const Piece.Swap = &.{
        .{ .navy, .sky }, .{ .sky, .navy }, .{ .pink, .sky }, .{ .wine, .navy },
    };
    const ns_sandstone_left: []const Piece.Swap = &.{
        .{ .snow, .sand },   .{ .navy, .wine }, .{ .sky, .orange }, .{ .blue, .rust },
        .{ .pink, .orange },
    };
    const ns_sandstone_right: []const Piece.Swap = &.{
        .{ .snow, .sand },   .{ .navy, .orange }, .{ .sky, .wine }, .{ .blue, .rust },
        .{ .pink, .orange },
    };

    pub const bow_we_deck_right: Piece = .{ .tx = 82, .ty = 0, .w = 6, .h = 8, .flat = true };
    pub const bow_we_deck_left: Piece = .{ .tx = 88, .ty = 0, .w = 6, .h = 8, .flat = true };
    pub const bow_we_deck_more: Piece = .{ .tx = 98, .ty = 8, .w = 2, .h = 6, .flat = true };
    pub const bow_we_near: Piece = .{ .tx = 112, .ty = 0, .w = 6, .h = 4, .stands = 59 };
    pub const bow_we_near_red_left: Piece.Paint = .{ .of = bow_we_near, .swaps = we_red_left };
    pub const bow_we_near_red_right: Piece.Paint = .{ .of = bow_we_near, .swaps = we_red_right };
    pub const bow_we_near_more: Piece = .{ .tx = 110, .ty = 5, .w = 2, .h = 2, .stands = 59 };
    pub const bow_we_near_more_red_left: Piece.Paint = .{
        .of = bow_we_near_more,
        .swaps = we_red_left,
    };
    pub const bow_we_near_more_red_right: Piece.Paint = .{
        .of = bow_we_near_more,
        .swaps = we_red_right,
    };
    pub const bow_ns_deck_side_far: Piece = .{ .tx = 112, .ty = 4, .w = 1, .h = 3, .flat = true };
    pub const bow_ns_deck_side_more: Piece = .{ .tx = 127, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const bow_ns_deck_side: Piece = .{ .tx = 100, .ty = 8, .w = 1, .h = 6, .flat = true };
    pub const bow_ns_deck_mid_far: Piece = .{ .tx = 124, .ty = 11, .w = 1, .h = 3, .flat = true };
    pub const bow_ns_deck_mid_more: Piece = .{ .tx = 127, .ty = 8, .w = 1, .h = 1, .flat = true };
    pub const bow_ns_deck_mid: Piece = .{ .tx = 101, .ty = 8, .w = 1, .h = 6, .flat = true };
    pub const bow_ns_deck_one_far: Piece = .{ .tx = 125, .ty = 11, .w = 1, .h = 3, .flat = true };
    pub const bow_ns_deck_one_more: Piece = .{ .tx = 127, .ty = 9, .w = 1, .h = 1, .flat = true };
    pub const bow_ns_deck_one: Piece = .{ .tx = 102, .ty = 8, .w = 1, .h = 6, .flat = true };
    pub const bow_ns_bar_far: Piece = .{ .tx = 120, .ty = 12, .w = 1, .h = 2, .stands = 62 };
    pub const bow_ns_bar_far_red_left: Piece.Paint = .{
        .of = bow_ns_bar_far,
        .swaps = ns_red_left,
    };
    pub const bow_ns_bar_far_red_right: Piece.Paint = .{
        .of = bow_ns_bar_far,
        .swaps = ns_red_right,
    };
    pub const bow_ns_bar_more: Piece = .{ .tx = 121, .ty = 12, .w = 1, .h = 2, .stands = 66 };
    pub const bow_ns_bar_more_red_left: Piece.Paint = .{
        .of = bow_ns_bar_more,
        .swaps = ns_red_left,
    };
    pub const bow_ns_bar_more_red_right: Piece.Paint = .{
        .of = bow_ns_bar_more,
        .swaps = ns_red_right,
    };
    pub const bow_ns_bar: Piece = .{ .tx = 103, .ty = 8, .w = 1, .h = 6, .stands = 111 };
    pub const bow_ns_bar_red_left: Piece.Paint = .{ .of = bow_ns_bar, .swaps = ns_red_left };
    pub const bow_ns_bar_red_right: Piece.Paint = .{ .of = bow_ns_bar, .swaps = ns_red_right };
    pub const bow_ns_end_far: Piece = .{ .tx = 127, .ty = 10, .w = 1, .h = 1, .stands = 49 };
    pub const bow_ns_end_far_red_left: Piece.Paint = .{
        .of = bow_ns_end_far,
        .swaps = ns_red_left,
    };
    pub const bow_ns_end_far_red_right: Piece.Paint = .{
        .of = bow_ns_end_far,
        .swaps = ns_red_right,
    };
    pub const bow_ns_post_a: Piece = .{ .tx = 127, .ty = 11, .w = 1, .h = 1, .stands = 63 };
    pub const bow_ns_post_a_red_left: Piece.Paint = .{ .of = bow_ns_post_a, .swaps = ns_red_left };
    pub const bow_ns_post_a_red_right: Piece.Paint = .{
        .of = bow_ns_post_a,
        .swaps = ns_red_right,
    };
    pub const bow_ns_post_b: Piece = .{ .tx = 127, .ty = 12, .w = 1, .h = 1, .stands = 50 };
    pub const bow_ns_post_b_red_left: Piece.Paint = .{ .of = bow_ns_post_b, .swaps = ns_red_left };
    pub const bow_ns_post_b_red_right: Piece.Paint = .{
        .of = bow_ns_post_b,
        .swaps = ns_red_right,
    };
    pub const bow_ns_cap_more: Piece = .{ .tx = 128, .ty = 4, .w = 1, .h = 1, .stands = 53 };
    pub const bow_ns_cap_more_red_left: Piece.Paint = .{
        .of = bow_ns_cap_more,
        .swaps = ns_red_left,
    };
    pub const bow_ns_cap_more_red_right: Piece.Paint = .{
        .of = bow_ns_cap_more,
        .swaps = ns_red_right,
    };
    pub const bow_ns_cap: Piece = .{ .tx = 128, .ty = 5, .w = 1, .h = 1, .stands = 53 };
    pub const bow_ns_cap_red_left: Piece.Paint = .{ .of = bow_ns_cap, .swaps = ns_red_left };
    pub const bow_ns_cap_red_right: Piece.Paint = .{ .of = bow_ns_cap, .swaps = ns_red_right };
    pub const bow_ns_post_c: Piece = .{ .tx = 128, .ty = 7, .w = 1, .h = 1, .stands = 50 };
    pub const bow_ns_post_c_red_left: Piece.Paint = .{ .of = bow_ns_post_c, .swaps = ns_red_left };
    pub const bow_ns_post_c_red_right: Piece.Paint = .{
        .of = bow_ns_post_c,
        .swaps = ns_red_right,
    };
    pub const bow_ns_post_d: Piece = .{ .tx = 128, .ty = 8, .w = 1, .h = 1, .stands = 41 };
    pub const bow_ns_post_d_red_left: Piece.Paint = .{ .of = bow_ns_post_d, .swaps = ns_red_left };
    pub const bow_ns_post_d_red_right: Piece.Paint = .{
        .of = bow_ns_post_d,
        .swaps = ns_red_right,
    };
    pub const bow_ns_end: Piece = .{ .tx = 122, .ty = 12, .w = 1, .h = 2, .stands = 30 };
    pub const bow_ns_end_red_left: Piece.Paint = .{ .of = bow_ns_end, .swaps = ns_red_left };
    pub const bow_ns_end_red_right: Piece.Paint = .{ .of = bow_ns_end, .swaps = ns_red_right };
    pub const moon_we_deck_right: Piece = .{ .tx = 94, .ty = 0, .w = 6, .h = 8, .flat = true };
    pub const moon_we_deck_right_stone: Piece.Paint = .{
        .of = moon_we_deck_right,
        .swaps = we_stone,
    };
    pub const moon_we_deck_right_sandstone: Piece.Paint = .{
        .of = moon_we_deck_right,
        .swaps = we_sandstone,
    };
    pub const moon_we_deck_left: Piece = .{ .tx = 100, .ty = 0, .w = 6, .h = 8, .flat = true };
    pub const moon_we_deck_left_stone: Piece.Paint = .{
        .of = moon_we_deck_left,
        .swaps = we_stone,
    };
    pub const moon_we_deck_left_sandstone: Piece.Paint = .{
        .of = moon_we_deck_left,
        .swaps = we_sandstone,
    };
    pub const moon_we_deck_more: Piece = .{ .tx = 104, .ty = 8, .w = 2, .h = 5, .flat = true };
    pub const moon_we_deck_more_stone: Piece.Paint = .{
        .of = moon_we_deck_more,
        .swaps = we_stone,
    };
    pub const moon_we_deck_more_sandstone: Piece.Paint = .{
        .of = moon_we_deck_more,
        .swaps = we_sandstone,
    };
    pub const moon_we_near: Piece = .{ .tx = 113, .ty = 4, .w = 6, .h = 4, .stands = 64 };
    pub const moon_we_near_stone_left: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_stone_left,
    };
    pub const moon_we_near_stone_right: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_stone_right,
    };
    pub const moon_we_near_sandstone_left: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_sandstone_left,
    };
    pub const moon_we_near_sandstone_right: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_sandstone_right,
    };
    pub const moon_we_near_stone_left_far: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_stone_left_far,
    };
    pub const moon_we_near_stone_right_far: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_stone_right_far,
    };
    pub const moon_we_near_sandstone_left_far: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_sandstone_left_far,
    };
    pub const moon_we_near_sandstone_right_far: Piece.Paint = .{
        .of = moon_we_near,
        .swaps = we_sandstone_right_far,
    };
    pub const moon_we_near_more: Piece = .{ .tx = 118, .ty = 12, .w = 2, .h = 2, .stands = 62 };
    pub const moon_we_near_more_stone_left: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_stone_left,
    };
    pub const moon_we_near_more_stone_right: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_stone_right,
    };
    pub const moon_we_near_more_sandstone_left: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_sandstone_left,
    };
    pub const moon_we_near_more_sandstone_right: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_sandstone_right,
    };
    pub const moon_we_near_more_stone_left_far: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_stone_left_far,
    };
    pub const moon_we_near_more_stone_right_far: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_stone_right_far,
    };
    pub const moon_we_near_more_sandstone_left_far: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_sandstone_left_far,
    };
    pub const moon_we_near_more_sandstone_right_far: Piece.Paint = .{
        .of = moon_we_near_more,
        .swaps = we_sandstone_right_far,
    };
    pub const moon_ns_deck_far: Piece = .{ .tx = 119, .ty = 4, .w = 5, .h = 4, .flat = true };
    pub const moon_ns_deck_far_stone: Piece.Paint = .{ .of = moon_ns_deck_far, .swaps = ns_stone };
    pub const moon_ns_deck_far_sandstone: Piece.Paint = .{
        .of = moon_ns_deck_far,
        .swaps = ns_sandstone,
    };
    pub const moon_ns_deck_more: Piece = .{ .tx = 126, .ty = 13, .w = 5, .h = 1, .flat = true };
    pub const moon_ns_deck_more_stone: Piece.Paint = .{
        .of = moon_ns_deck_more,
        .swaps = ns_stone,
    };
    pub const moon_ns_deck_more_sandstone: Piece.Paint = .{
        .of = moon_ns_deck_more,
        .swaps = ns_sandstone,
    };
    pub const moon_ns_deck: Piece = .{ .tx = 82, .ty = 8, .w = 5, .h = 6, .flat = true };
    pub const moon_ns_deck_stone: Piece.Paint = .{ .of = moon_ns_deck, .swaps = ns_stone };
    pub const moon_ns_deck_sandstone: Piece.Paint = .{ .of = moon_ns_deck, .swaps = ns_sandstone };
    pub const moon_ns_bar_far: Piece = .{ .tx = 128, .ty = 9, .w = 1, .h = 1, .stands = 48 };
    pub const moon_ns_bar_far_stone_left: Piece.Paint = .{
        .of = moon_ns_bar_far,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_bar_far_stone_right: Piece.Paint = .{
        .of = moon_ns_bar_far,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_bar_far_sandstone_left: Piece.Paint = .{
        .of = moon_ns_bar_far,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_bar_far_sandstone_right: Piece.Paint = .{
        .of = moon_ns_bar_far,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_bar_more: Piece = .{ .tx = 123, .ty = 12, .w = 1, .h = 2, .stands = 67 };
    pub const moon_ns_bar_more_stone_left: Piece.Paint = .{
        .of = moon_ns_bar_more,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_bar_more_stone_right: Piece.Paint = .{
        .of = moon_ns_bar_more,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_bar_more_sandstone_left: Piece.Paint = .{
        .of = moon_ns_bar_more,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_bar_more_sandstone_right: Piece.Paint = .{
        .of = moon_ns_bar_more,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_bar: Piece = .{ .tx = 106, .ty = 7, .w = 1, .h = 7, .stands = 126 };
    pub const moon_ns_bar_stone_left: Piece.Paint = .{ .of = moon_ns_bar, .swaps = ns_stone_left };
    pub const moon_ns_bar_stone_right: Piece.Paint = .{
        .of = moon_ns_bar,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_bar_sandstone_left: Piece.Paint = .{
        .of = moon_ns_bar,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_bar_sandstone_right: Piece.Paint = .{
        .of = moon_ns_bar,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_end_far: Piece = .{ .tx = 128, .ty = 10, .w = 1, .h = 1, .stands = 34 };
    pub const moon_ns_end_far_stone_left: Piece.Paint = .{
        .of = moon_ns_end_far,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_end_far_stone_right: Piece.Paint = .{
        .of = moon_ns_end_far,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_end_far_sandstone_left: Piece.Paint = .{
        .of = moon_ns_end_far,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_end_far_sandstone_right: Piece.Paint = .{
        .of = moon_ns_end_far,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_post_a: Piece = .{ .tx = 128, .ty = 11, .w = 1, .h = 1, .stands = 57 };
    pub const moon_ns_post_a_stone_left: Piece.Paint = .{
        .of = moon_ns_post_a,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_post_a_stone_right: Piece.Paint = .{
        .of = moon_ns_post_a,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_post_a_sandstone_left: Piece.Paint = .{
        .of = moon_ns_post_a,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_post_a_sandstone_right: Piece.Paint = .{
        .of = moon_ns_post_a,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_post_b: Piece = .{ .tx = 128, .ty = 12, .w = 1, .h = 1, .stands = 47 };
    pub const moon_ns_post_b_stone_left: Piece.Paint = .{
        .of = moon_ns_post_b,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_post_b_stone_right: Piece.Paint = .{
        .of = moon_ns_post_b,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_post_b_sandstone_left: Piece.Paint = .{
        .of = moon_ns_post_b,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_post_b_sandstone_right: Piece.Paint = .{
        .of = moon_ns_post_b,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_cap_more: Piece = .{ .tx = 129, .ty = 0, .w = 1, .h = 1, .stands = 49 };
    pub const moon_ns_cap_more_stone_left: Piece.Paint = .{
        .of = moon_ns_cap_more,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_cap_more_stone_right: Piece.Paint = .{
        .of = moon_ns_cap_more,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_cap_more_sandstone_left: Piece.Paint = .{
        .of = moon_ns_cap_more,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_cap_more_sandstone_right: Piece.Paint = .{
        .of = moon_ns_cap_more,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_cap: Piece = .{ .tx = 129, .ty = 1, .w = 1, .h = 1, .stands = 49 };
    pub const moon_ns_cap_stone_left: Piece.Paint = .{ .of = moon_ns_cap, .swaps = ns_stone_left };
    pub const moon_ns_cap_stone_right: Piece.Paint = .{
        .of = moon_ns_cap,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_cap_sandstone_left: Piece.Paint = .{
        .of = moon_ns_cap,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_cap_sandstone_right: Piece.Paint = .{
        .of = moon_ns_cap,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_post_c: Piece = .{ .tx = 129, .ty = 2, .w = 1, .h = 1, .stands = 46 };
    pub const moon_ns_post_c_stone_left: Piece.Paint = .{
        .of = moon_ns_post_c,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_post_c_stone_right: Piece.Paint = .{
        .of = moon_ns_post_c,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_post_c_sandstone_left: Piece.Paint = .{
        .of = moon_ns_post_c,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_post_c_sandstone_right: Piece.Paint = .{
        .of = moon_ns_post_c,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_post_d: Piece = .{ .tx = 129, .ty = 3, .w = 1, .h = 1, .stands = 36 };
    pub const moon_ns_post_d_stone_left: Piece.Paint = .{
        .of = moon_ns_post_d,
        .swaps = ns_stone_left,
    };
    pub const moon_ns_post_d_stone_right: Piece.Paint = .{
        .of = moon_ns_post_d,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_post_d_sandstone_left: Piece.Paint = .{
        .of = moon_ns_post_d,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_post_d_sandstone_right: Piece.Paint = .{
        .of = moon_ns_post_d,
        .swaps = ns_sandstone_right,
    };
    pub const moon_ns_end: Piece = .{ .tx = 126, .ty = 11, .w = 1, .h = 2, .stands = 25 };
    pub const moon_ns_end_stone_left: Piece.Paint = .{ .of = moon_ns_end, .swaps = ns_stone_left };
    pub const moon_ns_end_stone_right: Piece.Paint = .{
        .of = moon_ns_end,
        .swaps = ns_stone_right,
    };
    pub const moon_ns_end_sandstone_left: Piece.Paint = .{
        .of = moon_ns_end,
        .swaps = ns_sandstone_left,
    };
    pub const moon_ns_end_sandstone_right: Piece.Paint = .{
        .of = moon_ns_end,
        .swaps = ns_sandstone_right,
    };
    pub const planks_mid: Piece = .{ .tx = 107, .ty = 12, .w = 6, .h = 2, .flat = true };
    pub const planks_end: Piece = .{ .tx = 126, .ty = 8, .w = 1, .h = 3, .stands = 33 };
    pub const planks_over: Piece = .{ .tx = 124, .ty = 8, .w = 2, .h = 3, .flat = true };
    pub const planks_far: Piece = .{ .tx = 104, .ty = 13, .w = 2, .h = 1, .stands = 12 };
    pub const planks_fore: Piece = .{ .tx = 127, .ty = 6, .w = 2, .h = 1, .stands = 12 };
    pub const lantern: Piece = .{ .tx = 127, .ty = 4, .w = 1, .h = 2, .stands = 31 };
    pub const lantern_sandstone: Piece.Paint = .{
        .of = lantern,
        .swaps = &.{ .{ .sky, .sand }, .{ .blue, .orange }, .{ .navy, .wine } },
    };
    pub const iris: Piece = .{ .tx = 129, .ty = 4, .w = 1, .h = 1, .stands = 15 };
    pub const pad: Piece = .{ .tx = 129, .ty = 5, .w = 1, .h = 1, .flat = true };
    pub const koi_a: Piece = .{ .tx = 129, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const koi_b: Piece = .{ .tx = 129, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const giant_we_west: Piece = .{ .tx = 87, .ty = 8, .w = 5, .h = 6, .stands = 82 };
    pub const giant_we_more: Piece = .{ .tx = 92, .ty = 8, .w = 3, .h = 6, .stands = 82 };
    pub const giant_we_mid: Piece = .{ .tx = 95, .ty = 8, .w = 3, .h = 6, .stands = 82 };
    pub const giant_we_east: Piece = .{ .tx = 107, .ty = 7, .w = 6, .h = 5, .stands = 82 };
    pub const giant_we_root: Piece = .{ .tx = 113, .ty = 8, .w = 6, .h = 4, .stands = 83 };
    pub const giant_we_foot: Piece = .{ .tx = 118, .ty = 0, .w = 6, .h = 4, .stands = 63 };
    pub const giant_ns_far: Piece = .{ .tx = 119, .ty = 8, .w = 5, .h = 4, .stands = 66 };
    pub const giant_ns_more: Piece = .{ .tx = 113, .ty = 12, .w = 5, .h = 2, .stands = 34 };
    pub const giant_ns_near: Piece = .{ .tx = 124, .ty = 0, .w = 5, .h = 4, .stands = 63 };
    pub const giant_we_ramp: Piece = .{ .tx = 106, .ty = 0, .w = 4, .h = 7, .flat = true };
    pub const giant_ns_ramp_far: Piece = .{ .tx = 124, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const giant_ns_ramp: Piece = .{ .tx = 110, .ty = 0, .w = 2, .h = 5, .flat = true };
};

pub const weight = struct {
    pub const shaft: Piece = .{ .tx = 138, .ty = 6, .w = 4, .h = 3, .stands = 47 };
    pub const shaft_wet: Piece = .{ .tx = 138, .ty = 9, .w = 4, .h = 3, .stands = 47 };
    pub const frame: Piece = .{ .tx = 130, .ty = 0, .w = 9, .h = 6, .stands = 95 };
    pub const frame_back: Piece.Paint = .{
        .of = frame,
        .swaps = &.{ .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy } },
    };
    pub const beams: Piece = .{ .tx = 129, .ty = 8, .w = 6, .h = 4, .stands = 139 };
    pub const bearing: Piece = .{ .tx = 129, .ty = 12, .w = 1, .h = 1, .stands = 93 };
    pub const block: Piece = .{ .tx = 135, .ty = 6, .w = 3, .h = 4, .stands = 58 };
    pub const block_wet: Piece = .{ .tx = 135, .ty = 10, .w = 3, .h = 4, .stands = 58 };
    pub const wheel0: Piece = .{ .tx = 139, .ty = 0, .w = 2, .h = 3, .stands = 121 };
    pub const wheel1: Piece = .{ .tx = 139, .ty = 3, .w = 2, .h = 3, .stands = 121 };
    pub const wheel2: Piece = .{ .tx = 141, .ty = 0, .w = 2, .h = 3, .stands = 121 };
    pub const wheel3: Piece = .{ .tx = 141, .ty = 3, .w = 2, .h = 3, .stands = 121 };
};

pub const ends = struct {
    pub const ring: Piece = .{ .tx = 142, .ty = 10, .w = 6, .h = 4, .stands = 63 };
    pub const ring_red: Piece.Paint = .{
        .of = ring,
        .swaps = &.{ .{ .red, .orange }, .{ .purple, .rust } },
    };
    pub const ring_dark: Piece.Paint = .{
        .of = ring,
        .swaps = &.{
            .{ .orange, .blue }, .{ .rust, .navy }, .{ .wine, .navy }, .{ .red, .orange },
            .{ .purple, .rust },
        },
    };
    pub const ring_pink: Piece.Paint = .{
        .of = ring,
        .swaps = &.{
            .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy }, .{ .red, .orange },
            .{ .purple, .rust },
        },
    };
    pub const log: Piece = .{ .tx = 154, .ty = 8, .w = 6, .h = 3, .stands = 65 };
    pub const log_dark: Piece.Paint = .{
        .of = log,
        .swaps = &.{ .{ .orange, .blue }, .{ .rust, .navy }, .{ .wine, .navy }, .{ .navy, .ink } },
    };
    pub const log_pink: Piece.Paint = .{
        .of = log,
        .swaps = &.{ .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy }, .{ .navy, .wine } },
    };
    pub const log_moss: Piece = .{ .tx = 149, .ty = 0, .w = 3, .h = 7, .stands = 170 };
    pub const log_moss_red: Piece.Paint = .{ .of = log_moss, .swaps = &.{.{ .blue, .navy }} };
    pub const log_moss_dark: Piece.Paint = .{ .of = log_moss, .swaps = &.{.{ .blue, .ink }} };
    pub const log_moss_pink: Piece.Paint = .{
        .of = log_moss,
        .swaps = &.{ .{ .green, .pink }, .{ .lime, .peach }, .{ .blue, .purple } },
    };
    pub const log_end: Piece = .{ .tx = 148, .ty = 10, .w = 6, .h = 4, .stands = 63 };
    pub const log_end_red: Piece.Paint = .{
        .of = log_end,
        .swaps = &.{ .{ .red, .orange }, .{ .purple, .rust } },
    };
    pub const log_end_dark: Piece.Paint = .{
        .of = log_end,
        .swaps = &.{
            .{ .orange, .blue }, .{ .rust, .navy },   .{ .wine, .navy }, .{ .navy, .ink },
            .{ .red, .orange },  .{ .purple, .rust },
        },
    };
    pub const log_end_pink: Piece.Paint = .{
        .of = log_end,
        .swaps = &.{
            .{ .orange, .rust }, .{ .rust, .wine },   .{ .wine, .navy }, .{ .navy, .wine },
            .{ .red, .orange },  .{ .purple, .rust },
        },
    };
    pub const inside: Piece = .{ .tx = 152, .ty = 0, .w = 5, .h = 4, .flat = true };
    pub const dusk: Piece = .{ .tx = 152, .ty = 4, .w = 5, .h = 4, .flat = true };
    pub const trunk: Piece = .{ .tx = 143, .ty = 0, .w = 6, .h = 10, .stands = 184 };
    pub const trunk_red: Piece.Paint = .{
        .of = trunk,
        .swaps = &.{ .{ .red, .orange }, .{ .purple, .rust }, .{ .blue, .navy } },
    };
    pub const trunk_dark: Piece.Paint = .{
        .of = trunk,
        .swaps = &.{
            .{ .orange, .blue }, .{ .rust, .navy },   .{ .wine, .navy }, .{ .navy, .ink },
            .{ .red, .orange },  .{ .purple, .rust }, .{ .blue, .ink },
        },
    };
    pub const trunk_pink: Piece.Paint = .{
        .of = trunk,
        .swaps = &.{
            .{ .orange, .rust }, .{ .rust, .wine },  .{ .wine, .navy },  .{ .red, .orange },
            .{ .purple, .rust }, .{ .green, .pink }, .{ .lime, .peach }, .{ .blue, .purple },
        },
    };
    pub const drift: Piece = .{ .tx = 154, .ty = 11, .w = 7, .h = 2, .stands = 31 };
    pub const drift_grass: Piece.Paint = .{
        .of = drift,
        .swaps = &.{ .{ .sand, .lime }, .{ .orange, .green } },
    };
    pub const tuft: Piece = .{ .tx = 142, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const dune_steep: Piece = .{ .tx = 138, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const dune_slope: Piece = .{ .tx = 138, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const dune_bend: Piece = .{ .tx = 140, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const dune_flat: Piece = .{ .tx = 140, .ty = 13, .w = 2, .h = 1, .flat = true };
};

pub const rim = struct {
    pub const rim_a: Piece = .{ .tx = 157, .ty = 0, .w = 1, .h = 1, .flat = true };
    pub const rim_b: Piece = .{ .tx = 157, .ty = 1, .w = 1, .h = 1, .flat = true };
    pub const rim_c: Piece = .{ .tx = 157, .ty = 2, .w = 1, .h = 1, .flat = true };
    pub const rim_d: Piece = .{ .tx = 157, .ty = 3, .w = 1, .h = 1, .flat = true };
    pub const rim_corner: Piece = .{ .tx = 157, .ty = 4, .w = 1, .h = 1, .flat = true };
    pub const rim_corner_east: Piece = .{ .tx = 157, .ty = 5, .w = 1, .h = 1, .flat = true };
    pub const rim_inner: Piece = .{ .tx = 157, .ty = 6, .w = 1, .h = 1, .flat = true };
    pub const rim_inner_east: Piece = .{ .tx = 157, .ty = 7, .w = 1, .h = 1, .flat = true };
    pub const rim_side: Piece = .{ .tx = 157, .ty = 13, .w = 1, .h = 1, .flat = true };
    pub const rim_side_east: Piece = .{ .tx = 158, .ty = 0, .w = 1, .h = 1, .flat = true };
    pub const rim_side_low: Piece = .{ .tx = 158, .ty = 1, .w = 1, .h = 1, .flat = true };
    pub const rim_side_low_east: Piece = .{ .tx = 158, .ty = 2, .w = 1, .h = 1, .flat = true };
};

pub const falls = struct {
    pub const veil: Piece = .{ .tx = 162, .ty = 0, .w = 5, .h = 4, .flat = true };
    pub const brink: Piece = .{ .tx = 163, .ty = 4, .w = 5, .h = 4, .flat = true };
    pub const edge: Piece = .{ .tx = 158, .ty = 3, .w = 1, .h = 4, .flat = true };
    pub const brink_edge: Piece = .{ .tx = 160, .ty = 7, .w = 1, .h = 4, .flat = true };
    pub const pull: Piece = .{ .tx = 167, .ty = 8, .w = 2, .h = 4, .flat = true };
    pub const ring: Piece = .{ .tx = 168, .ty = 4, .w = 2, .h = 4, .flat = true };
    pub const foam: Piece = .{ .tx = 163, .ty = 8, .w = 4, .h = 4, .flat = true };
    pub const foam_end: Piece = .{ .tx = 169, .ty = 8, .w = 2, .h = 4, .flat = true };
    pub const drip: Piece = .{ .tx = 167, .ty = 0, .w = 4, .h = 4, .flat = true };
    pub const isle: Piece = .{ .tx = 159, .ty = 0, .w = 3, .h = 7, .flat = true };
    pub const slim: Piece = .{ .tx = 161, .ty = 7, .w = 2, .h = 7, .flat = true };
};

pub const water = struct {
    pub const strokes: Piece = .{ .tx = 170, .ty = 4, .w = 16, .h = 4, .flat = true };
};

pub const air_water = struct {
    pub const mist000: Piece = .{ .tx = 171, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist100: Piece = .{ .tx = 171, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist001: Piece = .{ .tx = 174, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist101: Piece = .{ .tx = 174, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist002: Piece = .{ .tx = 177, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist102: Piece = .{ .tx = 177, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist003: Piece = .{ .tx = 180, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist103: Piece = .{ .tx = 180, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist004: Piece = .{ .tx = 183, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist104: Piece = .{ .tx = 183, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist005: Piece = .{ .tx = 186, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist105: Piece = .{ .tx = 186, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const mist006: Piece = .{ .tx = 186, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist106: Piece = .{ .tx = 189, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist007: Piece = .{ .tx = 189, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const mist107: Piece = .{ .tx = 189, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist008: Piece = .{ .tx = 192, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist108: Piece = .{ .tx = 192, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const mist009: Piece = .{ .tx = 192, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist109: Piece = .{ .tx = 195, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist010: Piece = .{ .tx = 195, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const mist110: Piece = .{ .tx = 195, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist011: Piece = .{ .tx = 198, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist111: Piece = .{ .tx = 198, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const mist012: Piece = .{ .tx = 198, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist112: Piece = .{ .tx = 201, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist013: Piece = .{ .tx = 201, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const mist113: Piece = .{ .tx = 201, .ty = 8, .w = 3, .h = 4, .flat = true };
    pub const mist014: Piece = .{ .tx = 204, .ty = 0, .w = 3, .h = 4, .flat = true };
    pub const mist114: Piece = .{ .tx = 204, .ty = 4, .w = 3, .h = 4, .flat = true };
    pub const run_sand0: Piece = .{ .tx = 171, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const run_sand1: Piece = .{ .tx = 173, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const run_sand2: Piece = .{ .tx = 175, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const run_sand3: Piece = .{ .tx = 175, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const run_sand4: Piece = .{ .tx = 177, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const run_low0: Piece = .{ .tx = 177, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const run_low1: Piece = .{ .tx = 179, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const run_low2: Piece = .{ .tx = 179, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const run_low3: Piece = .{ .tx = 181, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const run_low4: Piece = .{ .tx = 181, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const paw0: Piece = .{ .tx = 163, .ty = 12, .w = 4, .h = 1, .flat = true };
    pub const paw1: Piece = .{ .tx = 163, .ty = 13, .w = 4, .h = 1, .flat = true };
    pub const paw2: Piece = .{ .tx = 167, .ty = 12, .w = 4, .h = 1, .flat = true };
    pub const paw3: Piece = .{ .tx = 167, .ty = 13, .w = 4, .h = 1, .flat = true };
    pub const paw4: Piece = .{ .tx = 171, .ty = 12, .w = 4, .h = 1, .flat = true };
    pub const barrel0: Piece = .{ .tx = 183, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const barrel1: Piece = .{ .tx = 183, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const barrel2: Piece = .{ .tx = 185, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const barrel3: Piece = .{ .tx = 185, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const barrel_swims0: Piece = .{ .tx = 187, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const barrel_swims1: Piece = .{ .tx = 187, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const barrel_swims2: Piece = .{ .tx = 189, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const plank_dry: Piece = .{ .tx = 189, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const plank_a: Piece = .{ .tx = 191, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const plank_b: Piece = .{ .tx = 191, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const plank_c: Piece = .{ .tx = 193, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const barrel_shade: Piece = .{ .tx = 193, .ty = 13, .w = 2, .h = 1, .flat = true };
    pub const plank_shade: Piece = .{ .tx = 195, .ty = 12, .w = 2, .h = 1, .flat = true };
    pub const dew0: Piece = .{ .tx = 162, .ty = 4, .w = 1, .h = 1, .flat = true };
    pub const dew1: Piece = .{ .tx = 162, .ty = 5, .w = 1, .h = 1, .flat = true };
};
