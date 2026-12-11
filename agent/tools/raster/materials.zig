//! the material table of the rasterizer: ink, snow and the shaded ramps

const std = @import("std");

pub const ink = 1;
pub const snow = 15;

const inked = [_][2][]const u8{
    .{ "skin", "cape" },  .{ "skin", "tunic" }, .{ "hair", "cape" },     .{ "hair", "tunic" },
    .{ "cape", "tunic" }, .{ "cape", "strap" }, .{ "cape", "trousers" }, .{ "tunic", "boots" },
    .{ "plate", "cape" }, .{ "plate", "skin" }, .{ "plate", "tunic" },   .{ "plate", "trousers" },
};
const inked_vampire = [_][2][]const u8{
    .{ "vampire_hair", "vampire_coat" },           .{ "vampire_skin", "vampire_coat" },
    .{ "vampire_hair", "vampire_lining" },         .{ "vampire_skin", "vampire_lining" },
    .{ "vampire_hair_dim", "vampire_coat" },       .{ "vampire_hair_dim", "vampire_lining" },
    .{ "vampire_hair_dim", "vampire_collar_red" }, .{ "vampire_skin", "vampire_collar_red" },
};

fn same_material(listed: []const u8, name: []const u8) bool {
    if (std.mem.eql(u8, listed, name)) return true;
    const stem = "vampire_";
    if (!std.mem.startsWith(u8, listed, stem)) return false;
    for ([_][]const u8{ "vampire_cold_", "vampire_dusk_" }) |look| {
        if (std.mem.startsWith(u8, name, look) and
            std.mem.eql(u8, listed[stem.len..], name[look.len..])) return true;
    }
    return false;
}

pub fn is_inked(first: u8, second: u8) bool {
    const name_a = materials[first].name;
    const name_b = materials[second].name;
    for (inked ++ inked_vampire) |pair| {
        const fwd = same_material(pair[0], name_a) and same_material(pair[1], name_b);
        const back = same_material(pair[0], name_b) and same_material(pair[1], name_a);
        if (fwd or back) return true;
    }
    return false;
}

pub const Material = struct {
    name: []const u8,
    ramp: []const u8,
    base: f32 = 0.55,
    detail: bool = false,
    recolors: ?[]const u8 = null,
    seam: bool = false,
    bare: bool = false,
    free: bool = false,
    clumps: bool = false,
    wood: bool = false,
};

pub const materials = [_]Material{
    .{ .name = "skin", .ramp = &.{ 2, 5, 7, 7 }, .base = 0.5 },
    .{ .name = "hair", .ramp = &.{ 1, 2, 5, 7 }, .base = 0.4 },
    .{ .name = "cape", .ramp = &.{ 2, 4, 4, 4, 12 }, .base = 0.38 },
    .{ .name = "tunic", .ramp = &.{ 2, 5, 5 }, .base = 0.55 },
    .{ .name = "trousers", .ramp = &.{ 1, 2, 5 }, .base = 0.5 },
    .{ .name = "boots", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "strap", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "eye_white", .ramp = &.{15}, .detail = true },
    .{ .name = "pupil", .ramp = &.{1}, .detail = true },
    .{ .name = "metal", .ramp = &.{ 1, 3, 11, 13, 15 }, .base = 0.55 },
    .{ .name = "fur", .ramp = &.{ 2, 10, 4, 4, 4, 12 }, .base = 0.42 },
    .{ .name = "mane", .ramp = &.{ 2, 10, 10, 10, 12 }, .base = 0.4 },
    .{ .name = "snout", .ramp = &.{ 2, 5, 7 }, .base = 0.45 },
    .{ .name = "claw", .ramp = &.{ 12, 14, 15 }, .base = 0.55 },
    .{ .name = "wolf_eye", .ramp = &.{ 7, 9 }, .base = 0.8, .detail = true },
    .{ .name = "fang", .ramp = &.{15}, .detail = true },
    .{ .name = "wolf_fur_umber", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.4 },
    .{ .name = "wolf_ruff_umber", .ramp = &.{ 1, 3, 3 }, .base = 0.45 },
    .{ .name = "wolf_tip_umber", .ramp = &.{ 10, 12 }, .base = 0.5 },
    .{ .name = "wolf_paw_umber", .ramp = &.{ 1, 3 }, .base = 0.4 },
    .{ .name = "wolf_brown_umber", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "shell", .ramp = &.{ 3, 11, 11, 13 }, .base = 0.5 },
    .{ .name = "moss", .ramp = &.{ 3, 6, 8 }, .base = 0.5 },
    .{ .name = "rust", .ramp = &.{ 2, 5, 7 }, .base = 0.3 },
    .{ .name = "joint", .ramp = &.{ 1, 3, 11 }, .base = 0.4 },
    .{ .name = "plate", .ramp = &.{ 2, 5, 7, 9 }, .base = 0.45 },
    .{ .name = "lamp", .ramp = &.{ 7, 9, 15 }, .base = 0.7, .detail = true },
    .{ .name = "lamp_hot", .ramp = &.{ 4, 7, 9 }, .base = 0.6, .detail = true },
    .{ .name = "lamp_off", .ramp = &.{ 1, 3 }, .base = 0.5, .detail = true },
    .{ .name = "armor_night", .ramp = &.{ 1, 3, 10 }, .base = 0.45 },
    .{ .name = "armor_plum", .ramp = &.{ 1, 2, 10 }, .base = 0.45 },
    .{ .name = "armor_orchid", .ramp = &.{ 1, 10, 12 }, .base = 0.45 },
    .{ .name = "plate_violet", .ramp = &.{ 2, 10, 12, 15 }, .recolors = "plate" },
    .{ .name = "plate_venom", .ramp = &.{ 2, 10, 8, 15 }, .recolors = "plate" },
    .{ .name = "plate_dawn", .ramp = &.{ 2, 10, 12, 9 }, .recolors = "plate" },
    .{ .name = "joint_violet", .ramp = &.{ 1, 2, 10 }, .recolors = "boots" },
    .{ .name = "collie_coat", .ramp = &.{ 1, 3, 3 }, .base = 0.5 },
    .{ .name = "collie_patch", .ramp = &.{ 5, 9, 9 }, .base = 0.5 },
    .{ .name = "aerial", .ramp = &.{ 5, 9 }, .base = 0.6, .detail = true },
    .{ .name = "bottle", .ramp = &.{ 2, 5, 5, 7 }, .base = 0.45 },
    .{ .name = "bottle_band", .ramp = &.{ 5, 7, 9 }, .base = 0.5 },
    .{ .name = "brass", .ramp = &.{ 5, 7, 9, 9 }, .base = 0.55 },
    .{ .name = "iron", .ramp = &.{ 1, 3, 3 }, .base = 0.45 },
    .{ .name = "flash", .ramp = &.{ 4, 7, 7, 9 }, .base = 0.6, .free = true },
    .{ .name = "flash_core", .ramp = &.{ 9, 15, 15 }, .base = 0.7, .free = true },
    .{ .name = "puff", .ramp = &.{ 13, 15 }, .base = 0.6, .free = true },
    .{ .name = "lamp_snow", .ramp = &.{ 13, 15, 15 }, .base = 0.8, .detail = true },
    .{ .name = "kite_canvas", .ramp = &.{ 5, 7, 9 }, .base = 0.55 },
    .{ .name = "kite_strut", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "kite_ribbon", .ramp = &.{ 2, 4, 4 }, .base = 0.5 },
    .{ .name = "reel_coil", .ramp = &.{ 3, 13, 13, 15 }, .base = 0.5 },
    .{ .name = "sorter_wood", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.5 },
    .{ .name = "sorter_shutter", .ramp = &.{ 1, 3, 3, 11 }, .base = 0.45 },
    .{ .name = "sorter_hole", .ramp = &.{ 1, 1, 3 }, .base = 0.45 },
    .{ .name = "sorter_lamp", .ramp = &.{ 7, 9 }, .base = 0.8, .detail = true },
    .{ .name = "thatch", .ramp = &.{ 2, 5, 7, 9 }, .base = 0.36, .seam = true },
    .{ .name = "plaster", .ramp = &.{ 11, 13, 15 }, .base = 0.5 },
    .{ .name = "timber", .ramp = &.{ 1, 2, 5 }, .base = 0.5, .seam = true },
    .{ .name = "stone", .ramp = &.{ 1, 2, 5, 7 }, .base = 0.4, .seam = true },
    .{ .name = "stone_dark", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.4, .seam = true },
    .{ .name = "slate", .ramp = &.{ 1, 3, 3, 11, 13 }, .base = 0.2, .seam = true },
    .{ .name = "glass", .ramp = &.{ 1, 3, 13 }, .base = 0.2 },
    .{ .name = "paint_blue", .ramp = &.{ 3, 11, 13 }, .base = 0.45, .seam = true },
    .{ .name = "paint_red", .ramp = &.{ 2, 4, 12 }, .base = 0.45, .seam = true },
    .{ .name = "paint_snow", .ramp = &.{ 13, 15 }, .base = 0.5, .seam = true },
    .{ .name = "sheet", .ramp = &.{ 3, 11, 13, 15 }, .base = 0.35, .seam = true },
    .{ .name = "sheet_rust", .ramp = &.{ 2, 5, 7 }, .base = 0.3, .seam = true },
    .{ .name = "solar", .ramp = &.{ 1, 3, 11 }, .base = 0.25 },
    .{ .name = "glint", .ramp = &.{13}, .detail = true },
    .{ .name = "flower", .ramp = &.{ 4, 12 }, .detail = true },
    .{ .name = "wood_end", .ramp = &.{ 2, 5, 7 }, .base = 0.55, .seam = true },
    .{ .name = "vampire_coat", .ramp = &.{ 1, 3, 3, 3, 11 }, .base = 0.4 },
    .{ .name = "vampire_lining", .ramp = &.{ 1, 2, 2, 2, 4 }, .base = 0.4 },
    .{ .name = "vampire_skin", .ramp = &.{ 13, 15, 15 }, .base = 0.55 },
    .{ .name = "vampire_hair", .ramp = &.{ 1, 3, 11 }, .base = 0.45 },
    .{ .name = "vampire_ink", .ramp = &.{ 1, 1, 3 }, .base = 0.45 },
    .{ .name = "vampire_hair_dim", .ramp = &.{ 1, 3, 3, 11 }, .base = 0.5 },
    .{ .name = "vampire_collar_red", .ramp = &.{ 1, 2, 4, 4 }, .base = 0.5 },
    .{ .name = "thatch_rust", .ramp = &.{ 2, 5, 7 }, .base = 0.2, .seam = true },
    .{ .name = "thatch_old", .ramp = &.{ 2, 5, 5, 7 }, .base = 0.15, .seam = true },
    .{ .name = "thatch_dark", .ramp = &.{ 1, 2, 5 }, .base = 0.35, .seam = true },
    .{ .name = "glass_lit", .ramp = &.{ 7, 9 }, .base = 0.25 },
    .{ .name = "hole", .ramp = &.{0}, .base = 0 },
    .{ .name = "slate_side", .ramp = &.{ 1, 3, 3, 11, 13 }, .base = 0.45, .seam = true },
    .{ .name = "tripod_leg", .ramp = &.{ 2, 5, 5 }, .base = 0.2 },
    .{ .name = "tripod_brass", .ramp = &.{ 2, 5, 7, 9 }, .base = 0.52 },
    .{ .name = "tripod_band", .ramp = &.{9}, .detail = true },
    .{ .name = "tripod_shoe", .ramp = &.{1}, .base = 0.5 },
    .{ .name = "tripod_crack", .ramp = &.{15}, .detail = true },
    .{ .name = "tripod_lens", .ramp = &.{3}, .detail = true },
    .{ .name = "tripod_bob", .ramp = &.{ 7, 9 }, .base = 0.55 },
    .{ .name = "tripod_string", .ramp = &.{1}, .detail = true, .bare = true },
    .{ .name = "tripod_bubble", .ramp = &.{15}, .detail = true, .free = true },
    .{ .name = "tripod_vial", .ramp = &.{13}, .detail = true },
    .{ .name = "wolf_l1_tip", .ramp = &.{ 1, 2, 5 }, .base = 0.5 },
    .{ .name = "wolf_l1_fur", .ramp = &.{ 1, 2, 2, 5, 5, 7 }, .base = 0.4 },
    .{ .name = "wolf_l1_eye", .ramp = &.{ 7, 9 }, .base = 0.8, .detail = true },
    .{ .name = "wolf_l1_spike", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.5 },
    .{ .name = "wolf_l1_scar", .ramp = &.{ 7, 9 }, .base = 0.7, .detail = true },
    .{ .name = "wolf_dusk2_eye", .ramp = &.{ 9, 15 }, .base = 0.85, .detail = true },
    .{ .name = "wolf_dusk2_scar", .ramp = &.{ 1, 2 }, .base = 0.7, .detail = true },
    .{ .name = "wolf_dusk2_bone", .ramp = &.{ 1, 3, 13 }, .base = 0.55 },
    .{
        .name = "wolf_dusk2_fur",
        .ramp = &.{ 1, 2, 2, 2, 2, 3, 3, 3, 3, 3, 5, 5, 10, 10, 10 },
        .base = 0.4,
    },
    .{ .name = "wolf_dusk2_tip", .ramp = &.{ 1, 2, 5, 10 }, .base = 0.5 },
    .{ .name = "wolf_dusk2_muzzle", .ramp = &.{ 1, 2, 5, 5 }, .base = 0.45 },
    .{ .name = "wolf_dusk2_paw", .ramp = &.{ 1, 2, 2 }, .base = 0.4 },
    .{ .name = "wolf_dusk3_eye", .ramp = &.{ 9, 15 }, .base = 0.9, .detail = true },
    .{ .name = "wolf_dusk3_scar", .ramp = &.{ 1, 2 }, .base = 0.75, .detail = true },
    .{ .name = "wolf_dusk3_bone", .ramp = &.{ 1, 1, 15 }, .base = 0.55 },
    .{ .name = "wolf_dusk3_gash", .ramp = &.{4}, .base = 0.8, .detail = true },
    .{
        .name = "wolf_dusk3_fur",
        .ramp = &.{ 1, 1, 1, 1, 1, 1, 2, 3, 3, 3, 5, 5, 10, 10, 10 },
        .base = 0.42,
    },
    .{ .name = "wolf_dusk3_tip", .ramp = &.{ 1, 1, 2, 10 }, .base = 0.5 },
    .{ .name = "wolf_dusk3_muzzle", .ramp = &.{ 1, 1, 2, 5 }, .base = 0.45 },
    .{ .name = "wolf_dusk3_paw", .ramp = &.{ 1, 1, 2 }, .base = 0.4 },
    .{ .name = "vampire_cold_coat", .ramp = &.{ 1, 1, 1, 3 }, .base = 0.4 },
    .{ .name = "vampire_cold_lining", .ramp = &.{ 3, 13, 15, 15 }, .base = 0.5 },
    .{ .name = "vampire_cold_skin", .ramp = &.{ 13, 15, 15 }, .base = 0.55 },
    .{ .name = "vampire_cold_hair", .ramp = &.{ 3, 13, 15 }, .base = 0.45 },
    .{ .name = "vampire_cold_ink", .ramp = &.{ 1, 1, 3 }, .base = 0.45 },
    .{ .name = "vampire_cold_hair_dim", .ramp = &.{ 3, 3, 13, 15 }, .base = 0.5 },
    .{ .name = "vampire_cold_collar_red", .ramp = &.{ 1, 3, 13, 15 }, .base = 0.5 },
    .{ .name = "vampire_dusk_coat", .ramp = &.{ 1, 1, 3, 10 }, .base = 0.4 },
    .{ .name = "vampire_dusk_lining", .ramp = &.{ 2, 10, 10, 12 }, .base = 0.45 },
    .{ .name = "vampire_dusk_skin", .ramp = &.{ 13, 15, 15 }, .base = 0.55 },
    .{ .name = "vampire_dusk_hair", .ramp = &.{ 1, 1, 3 }, .base = 0.45 },
    .{ .name = "vampire_dusk_ink", .ramp = &.{ 1, 1, 1 }, .base = 0.45 },
    .{ .name = "vampire_dusk_hair_dim", .ramp = &.{ 1, 1, 3, 10 }, .base = 0.5 },
    .{ .name = "vampire_dusk_collar_red", .ramp = &.{ 2, 10, 10, 9 }, .base = 0.5 },
    .{ .name = "pet_blade", .ramp = &.{ 13, 15, 15 }, .base = 0.6 },
    .{ .name = "pet_body", .ramp = &.{ 7, 14, 14 }, .base = 0.6 },
    .{ .name = "pet_signal", .ramp = &.{ 3, 11, 11 }, .base = 0.6 },
    .{ .name = "pet_hands", .ramp = &.{ 7, 9, 9 }, .base = 0.6 },
    .{ .name = "pet_forms", .ramp = &.{ 12, 14, 15 }, .base = 0.6 },
    .{ .name = "pet_cyborg", .ramp = &.{ 3, 13, 15 }, .base = 0.6 },
    .{ .name = "pet_vampire", .ramp = &.{ 2, 4, 4 }, .base = 0.6 },
    .{ .name = "pet_werewolf", .ramp = &.{ 10, 12, 14 }, .base = 0.6 },
    .{ .name = "bk_blade", .ramp = &.{ 11, 13, 13 }, .base = 0.6 },
    .{ .name = "bk_body", .ramp = &.{ 5, 7, 7 }, .base = 0.6 },
    .{ .name = "bk_signal", .ramp = &.{ 1, 3, 3 }, .base = 0.6 },
    .{ .name = "bk_hands", .ramp = &.{ 5, 7, 7 }, .base = 0.6 },
    .{ .name = "bk_forms", .ramp = &.{ 10, 12, 12 }, .base = 0.6 },
    .{ .name = "bk_cyborg", .ramp = &.{ 3, 11, 11 }, .base = 0.6 },
    .{ .name = "bk_vampire", .ramp = &.{ 2, 5, 5 }, .base = 0.6 },
    .{ .name = "bk_werewolf", .ramp = &.{ 3, 10, 10 }, .base = 0.6 },
    .{ .name = "pet_snow", .ramp = &.{ 13, 15, 15 }, .base = 0.6 },
    .{ .name = "pet_sand", .ramp = &.{ 7, 9, 9 }, .base = 0.6 },
    .{ .name = "hub_blade", .ramp = &.{ 7, 9 }, .base = 0.6, .detail = true },
    .{ .name = "hub_body", .ramp = &.{ 5, 7 }, .base = 0.6, .detail = true },
    .{ .name = "hub_signal", .ramp = &.{ 15, 15 }, .base = 0.6, .detail = true },
    .{ .name = "hub_hands", .ramp = &.{ 2, 5 }, .base = 0.5, .detail = true },
    .{ .name = "hub_forms", .ramp = &.{ 7, 9 }, .base = 0.6, .detail = true },
    .{ .name = "hub_cyborg", .ramp = &.{ 12, 14 }, .base = 0.6, .detail = true },
    .{ .name = "hub_vampire", .ramp = &.{ 1, 2 }, .base = 0.5, .detail = true },
    .{ .name = "hub_werewolf", .ramp = &.{ 9, 15 }, .base = 0.6, .detail = true },
    .{ .name = "sepal", .ramp = &.{ 3, 6, 6, 8 }, .base = 0.5 },
    .{ .name = "budscale", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "stem", .ramp = &.{ 3, 6, 6 }, .base = 0.5 },
    .{ .name = "ball", .ramp = &.{ 3, 6, 6, 8 }, .base = 0.5 },
    .{ .name = "pod", .ramp = &.{ 3, 10, 10, 12 }, .base = 0.45 },
    .{ .name = "bark", .ramp = &.{ 3, 2, 5, 5 }, .base = 0.42, .wood = true },
    .{ .name = "bark_root", .ramp = &.{ 3, 2, 2, 5 }, .base = 0.4, .wood = true },
    .{ .name = "bark_dark", .ramp = &.{ 1, 3, 3, 2, 5 }, .base = 0.4, .wood = true },
    .{ .name = "bark_fur", .ramp = &.{ 1, 3, 2, 2, 5 }, .base = 0.42, .wood = true },
    .{ .name = "leaf", .ramp = &.{ 3, 6, 6, 6, 8, 9 }, .base = 0.42, .clumps = true },
    .{ .name = "leaf_deep", .ramp = &.{ 3, 3, 6, 6, 8 }, .base = 0.42, .clumps = true },
    .{ .name = "leaf_red", .ramp = &.{ 1, 3, 2, 2, 4 }, .base = 0.45, .clumps = true },
    .{ .name = "leaf_gold", .ramp = &.{ 2, 5, 7, 9, 9 }, .base = 0.5, .clumps = true },
    .{ .name = "tuft", .ramp = &.{ 1, 3, 3, 10 }, .base = 0.42 },
    .{ .name = "gouge", .ramp = &.{ 1, 2, 14 }, .base = 0.5 },
    .{ .name = "cable", .ramp = &.{ 1, 3, 11, 13 }, .base = 0.45 },
    .{ .name = "cable_pink", .ramp = &.{ 2, 10, 12 }, .base = 0.5 },
    .{ .name = "thorn", .ramp = &.{ 1, 2, 14 }, .base = 0.5 },
    .{ .name = "wire", .ramp = &.{ 1, 3, 13 }, .base = 0.5 },
    .{ .name = "petal", .ramp = &.{ 10, 12, 14, 15 }, .base = 0.55, .seam = true },
    .{ .name = "pistil", .ramp = &.{ 7, 9 }, .base = 0.6, .detail = true },
    .{ .name = "plank", .ramp = &.{ 2, 5, 5, 7 }, .base = 0.5, .seam = true },
    .{ .name = "rope", .ramp = &.{ 2, 5, 9 }, .base = 0.5 },
    .{ .name = "bark_h", .ramp = &.{ 3, 2, 5, 5 }, .base = 0.42, .wood = true },
    .{ .name = "band_metal", .ramp = &.{ 1, 3, 3, 11, 13 }, .base = 0.5 },
    .{ .name = "scar", .ramp = &.{ 2, 13, 15 }, .base = 0.55 },
    .{ .name = "apple", .ramp = &.{ 2, 4, 4, 7 }, .base = 0.5 },
    .{ .name = "moss_ground", .ramp = &.{ 3, 6, 6, 8 }, .base = 0.5 },
    // a scroll's roll and sheet (the casting kits), and a sheet lit by thunder
    .{ .name = "paper", .ramp = &.{ 9, 9, 15 }, .base = 0.55 },
    .{ .name = "spark_cold", .ramp = &.{ 11, 13, 15 }, .base = 0.7, .free = true },
};

// FIXME: a linear name search over ~190 materials for every tri parsed: a comptime
// std.StaticStringMap; ramps are bare palette numbers and ink 1, snow 15 by hand
pub fn material_index(name: []const u8) ?u8 {
    for (materials, 0..) |m, i| if (std.mem.eql(u8, m.name, name)) return @intCast(i);
    return null;
}

pub const renders_as = blk: {
    @setEvalBranchQuota(100_000);
    var r: [materials.len]u8 = undefined;
    for (materials, &r, 0..) |m, *as, i| as.* = if (m.recolors) |n| material_index(n).? else i;
    break :blk r;
};

// FIXME: five tests (with a pinned list of every name) guard the table order only because
// raster ties go by the lowest index: a tie rule that does not depend on the index (part order,
// or an explicit priority field) frees the order and these tests go
test "new materials sit after every older one: older exports render the same" {
    try std.testing.expectEqual(@as(?u8, 28), material_index("lamp_off"));
    try std.testing.expectEqual(@as(?u8, 29), material_index("armor_night"));
    try std.testing.expectEqual(@as(?u8, 31), material_index("armor_orchid"));
    for (materials[0..32]) |m| try std.testing.expect(m.recolors == null);
}

test "the collie and banger materials sit after the armor schemes" {
    const last_older = material_index("armor_orchid").?;
    for ([_][]const u8{ "collie_coat", "aerial", "bottle", "brass", "flash", "lamp_snow" }) |n|
        try std.testing.expect(material_index(n).? > last_older);
}

test "the vampire's materials come after the older ones, dark ramps on the palette" {
    const t = std.testing;
    const names = [_][]const u8{
        "vampire_coat",       "vampire_lining", "vampire_skin",
        "vampire_hair",       "vampire_ink",    "vampire_hair_dim",
        "vampire_collar_red",
    };
    for (names) |n| {
        const i = material_index(n).?;
        try t.expect(i > material_index("armor_orchid").?);
        const m = materials[i];
        try t.expect(!m.detail);
        for (m.ramp) |c| try t.expect(c >= 1 and c <= snow);
        if (!std.mem.eql(u8, n, "vampire_skin")) try t.expectEqual(@as(u8, ink), m.ramp[0]);
    }
    const hair = material_index("vampire_hair").?;
    try t.expect(is_inked(hair, material_index("vampire_coat").?));
    try t.expect(!is_inked(hair, material_index("vampire_ink").?));
    try t.expect(is_inked(material_index("vampire_hair_dim").?, material_index("vampire_coat").?));
    const red = material_index("vampire_collar_red").?;
    try t.expect(is_inked(material_index("vampire_skin").?, red));
}

test "the vampire's cold and dusk looks keep the base look's inked pairs" {
    for ([_][]const u8{ "cold", "dusk" }) |look| {
        var buf: [3][48]u8 = undefined;
        const hair = try std.fmt.bufPrint(&buf[0], "vampire_{s}_hair", .{look});
        const coat = try std.fmt.bufPrint(&buf[1], "vampire_{s}_coat", .{look});
        const plain = try std.fmt.bufPrint(&buf[2], "vampire_{s}_ink", .{look});
        try std.testing.expect(is_inked(material_index(hair).?, material_index(coat).?));
        try std.testing.expect(!is_inked(material_index(hair).?, material_index(plain).?));
    }
}

test "the order of the existing materials never changes: raster ties go by lowest index" {
    const pinned =
        \\ skin hair cape tunic trousers boots strap eye_white pupil metal fur mane snout
        \\ claw wolf_eye fang wolf_fur_umber wolf_ruff_umber wolf_tip_umber wolf_paw_umber
        \\ wolf_brown_umber shell moss rust joint plate lamp lamp_hot lamp_off armor_night
        \\ armor_plum armor_orchid plate_violet plate_venom plate_dawn joint_violet
        \\ collie_coat collie_patch aerial bottle bottle_band brass iron flash flash_core
        \\ puff lamp_snow kite_canvas kite_strut kite_ribbon reel_coil sorter_wood
        \\ sorter_shutter sorter_hole sorter_lamp thatch plaster timber stone stone_dark
        \\ slate glass paint_blue paint_red paint_snow sheet sheet_rust solar glint flower
        \\ wood_end vampire_coat vampire_lining vampire_skin vampire_hair vampire_ink
        \\ vampire_hair_dim vampire_collar_red thatch_rust thatch_old thatch_dark glass_lit
        \\ hole slate_side tripod_leg tripod_brass tripod_band tripod_shoe tripod_crack
        \\ tripod_lens tripod_bob tripod_string tripod_bubble tripod_vial wolf_l1_tip
        \\ wolf_l1_fur wolf_l1_eye wolf_l1_spike wolf_l1_scar wolf_dusk2_eye
        \\ wolf_dusk2_scar wolf_dusk2_bone wolf_dusk2_fur wolf_dusk2_tip wolf_dusk2_muzzle
        \\ wolf_dusk2_paw wolf_dusk3_eye wolf_dusk3_scar wolf_dusk3_bone wolf_dusk3_gash
        \\ wolf_dusk3_fur wolf_dusk3_tip wolf_dusk3_muzzle wolf_dusk3_paw vampire_cold_coat
        \\ vampire_cold_lining vampire_cold_skin vampire_cold_hair vampire_cold_ink
        \\ vampire_cold_hair_dim vampire_cold_collar_red vampire_dusk_coat
        \\ vampire_dusk_lining vampire_dusk_skin vampire_dusk_hair vampire_dusk_ink
        \\ vampire_dusk_hair_dim vampire_dusk_collar_red
    ;
    var names = std.mem.tokenizeAny(u8, pinned, " \n");
    var i: usize = 0;
    while (names.next()) |name| : (i += 1) {
        try std.testing.expect(i < materials.len);
        std.testing.expectEqualStrings(name, materials[i].name) catch |err| {
            std.debug.print("material {d}: {s} became {s}\n", .{ i, name, materials[i].name });
            return err;
        };
    }
    try std.testing.expectEqual(@as(usize, 128), i);
}
