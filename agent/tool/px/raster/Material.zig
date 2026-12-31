//! a material of the rasterizer and their table: ink, snow and the shaded ramps
const Material = @This();

const std = @import("std");
const palette = @import("palette");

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
/// it shines by itself: the color `raster burning` gives its px, null: it does not
burns: ?palette.Color = null,

pub const ink = @backingInt(palette.Color.ink);
pub const snow = @backingInt(palette.Color.snow);

/// a ramp as the palette indices the rasterizer writes, darkest first
pub fn tones(comptime colors: []const palette.Color) []const u8 {
    comptime {
        var out: [colors.len]u8 = undefined;
        for (&out, colors) |*o, c| o.* = @backingInt(c);
        const final = out;
        return &final;
    }
}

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
    for ([_][]const u8{ "vampire_cold_", "vampire_dusk_", "vampire_count_" }) |look| {
        if (std.mem.startsWith(u8, name, look) and
            std.mem.eql(u8, listed[stem.len..], name[look.len..])) return true;
    }
    return false;
}

pub fn is_inked(first: u8, second: u8) bool {
    const name_a = table[first].name;
    const name_b = table[second].name;
    for (inked ++ inked_vampire ++ body_set.inked) |pair| {
        const fwd = same_material(pair[0], name_a) and same_material(pair[1], name_b);
        const back = same_material(pair[0], name_b) and same_material(pair[1], name_a);
        if (fwd or back) return true;
    }
    return false;
}

pub const table = settled ++ body_set.materials;

// the morphs' body sets on review: a file an artist, gone once the user has picked; zig build px
// -Darsenal=<artist> compiles that one alone, all of them together pass the u8 index
const body_set = blk: {
    if (is_artist("wolf")) break :blk @import("Material/wolf.zig");
    if (is_artist("dragon")) break :blk @import("Material/dragon.zig");
    if (is_artist("spider")) break :blk @import("Material/spider.zig");
    if (is_artist("alien")) break :blk @import("Material/alien.zig");
    if (is_artist("dragon_ae")) break :blk @import("Material/dragon_ae.zig");
    if (is_artist("r5_dragon")) break :blk @import("Material/r5_dragon.zig");
    if (is_artist("dragon_fj")) break :blk @import("Material/dragon_fj.zig");
    if (is_artist("dragon_ce")) break :blk @import("Material/dragon_ce.zig");
    break :blk struct {
        pub const materials = [_]Material{};
        pub const inked = [_][2][]const u8{};
    };
};

fn is_artist(name: []const u8) bool {
    return std.mem.eql(u8, @import("arsenal_options").arsenal, name);
}

const settled = [_]Material{
    .{ .name = "skin", .ramp = tones(&.{ .wine, .rust, .orange, .orange }), .base = 0.5 },
    .{ .name = "hair", .ramp = tones(&.{ .ink, .wine, .rust, .orange }), .base = 0.4 },
    .{ .name = "cape", .ramp = tones(&.{ .wine, .red, .red, .red, .pink }), .base = 0.38 },
    .{ .name = "tunic", .ramp = tones(&.{ .wine, .rust, .rust }), .base = 0.55 },
    .{ .name = "trousers", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.5 },
    .{ .name = "boots", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.45 },
    .{ .name = "strap", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.45 },
    .{ .name = "eye_white", .ramp = tones(&.{.snow}), .detail = true },
    .{ .name = "pupil", .ramp = tones(&.{.ink}), .detail = true },
    .{ .name = "metal", .ramp = tones(&.{ .ink, .navy, .blue, .sky, .snow }), .base = 0.55 },
    .{ .name = "fur", .ramp = tones(&.{ .wine, .purple, .red, .red, .red, .pink }), .base = 0.42 },
    .{ .name = "mane", .ramp = tones(&.{ .wine, .purple, .purple, .purple, .pink }), .base = 0.4 },
    .{ .name = "snout", .ramp = tones(&.{ .wine, .rust, .orange }), .base = 0.45 },
    .{ .name = "claw", .ramp = tones(&.{ .pink, .peach, .snow }), .base = 0.55 },
    .{ .name = "wolf_eye", .ramp = tones(&.{ .orange, .sand }), .base = 0.8, .detail = true },
    .{ .name = "fang", .ramp = tones(&.{.snow}), .detail = true },
    .{ .name = "wolf_fur_umber", .ramp = tones(&.{ .ink, .wine, .wine, .rust }), .base = 0.4 },
    .{ .name = "wolf_ruff_umber", .ramp = tones(&.{ .ink, .navy, .navy }), .base = 0.45 },
    .{ .name = "wolf_tip_umber", .ramp = tones(&.{ .purple, .pink }), .base = 0.5 },
    .{ .name = "wolf_paw_umber", .ramp = tones(&.{ .ink, .navy }), .base = 0.4 },
    .{ .name = "wolf_brown_umber", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.45 },
    .{ .name = "shell", .ramp = tones(&.{ .navy, .blue, .blue, .sky }), .base = 0.5 },
    .{ .name = "moss", .ramp = tones(&.{ .navy, .green, .lime }), .base = 0.5 },
    .{ .name = "rust", .ramp = tones(&.{ .wine, .rust, .orange }), .base = 0.3 },
    .{ .name = "joint", .ramp = tones(&.{ .ink, .navy, .blue }), .base = 0.4 },
    .{ .name = "plate", .ramp = tones(&.{ .wine, .rust, .orange, .sand }), .base = 0.45 },
    .{ .name = "lamp", .ramp = tones(&.{ .orange, .sand, .snow }), .base = 0.7, .detail = true },
    .{ .name = "lamp_hot", .ramp = tones(&.{ .red, .orange, .sand }), .base = 0.6, .detail = true },
    .{ .name = "lamp_off", .ramp = tones(&.{ .ink, .navy }), .base = 0.5, .detail = true },
    .{ .name = "armor_night", .ramp = tones(&.{ .ink, .navy, .purple }), .base = 0.45 },
    .{ .name = "armor_plum", .ramp = tones(&.{ .ink, .wine, .purple }), .base = 0.45 },
    .{ .name = "armor_orchid", .ramp = tones(&.{ .ink, .purple, .pink }), .base = 0.45 },
    .{
        .name = "plate_violet",
        .ramp = tones(&.{ .wine, .purple, .pink, .snow }),
        .recolors = "plate",
    },
    .{
        .name = "plate_venom",
        .ramp = tones(&.{ .wine, .purple, .lime, .snow }),
        .recolors = "plate",
    },
    .{
        .name = "plate_dawn",
        .ramp = tones(&.{ .wine, .purple, .pink, .sand }),
        .recolors = "plate",
    },
    .{ .name = "joint_violet", .ramp = tones(&.{ .ink, .wine, .purple }), .recolors = "boots" },
    .{ .name = "collie_coat", .ramp = tones(&.{ .ink, .navy, .navy }), .base = 0.5 },
    .{ .name = "collie_patch", .ramp = tones(&.{ .rust, .sand, .sand }), .base = 0.5 },
    .{ .name = "aerial", .ramp = tones(&.{ .rust, .sand }), .base = 0.6, .detail = true },
    .{ .name = "bottle", .ramp = tones(&.{ .wine, .rust, .rust, .orange }), .base = 0.45 },
    .{ .name = "bottle_band", .ramp = tones(&.{ .rust, .orange, .sand }), .base = 0.5 },
    .{ .name = "brass", .ramp = tones(&.{ .rust, .orange, .sand, .sand }), .base = 0.55 },
    .{ .name = "iron", .ramp = tones(&.{ .ink, .navy, .navy }), .base = 0.45 },
    .{
        .name = "flash",
        .ramp = tones(&.{ .red, .orange, .orange, .sand }),
        .base = 0.6,
        .free = true,
    },
    .{ .name = "flash_core", .ramp = tones(&.{ .sand, .snow, .snow }), .base = 0.7, .free = true },
    .{ .name = "puff", .ramp = tones(&.{ .sky, .snow }), .base = 0.6, .free = true },
    .{ .name = "lamp_snow", .ramp = tones(&.{ .sky, .snow, .snow }), .base = 0.8, .detail = true },
    .{ .name = "kite_canvas", .ramp = tones(&.{ .rust, .orange, .sand }), .base = 0.55 },
    .{ .name = "kite_strut", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.45 },
    .{ .name = "kite_ribbon", .ramp = tones(&.{ .wine, .red, .red }), .base = 0.5 },
    .{ .name = "reel_coil", .ramp = tones(&.{ .navy, .sky, .sky, .snow }), .base = 0.5 },
    .{ .name = "sorter_wood", .ramp = tones(&.{ .ink, .wine, .wine, .rust }), .base = 0.5 },
    .{ .name = "sorter_shutter", .ramp = tones(&.{ .ink, .navy, .navy, .blue }), .base = 0.45 },
    .{ .name = "sorter_hole", .ramp = tones(&.{ .ink, .ink, .navy }), .base = 0.45 },
    .{ .name = "sorter_lamp", .ramp = tones(&.{ .orange, .sand }), .base = 0.8, .detail = true },
    .{
        .name = "thatch",
        .ramp = tones(&.{ .wine, .rust, .orange, .sand }),
        .base = 0.36,
        .seam = true,
    },
    .{ .name = "plaster", .ramp = tones(&.{ .blue, .sky, .snow }), .base = 0.5 },
    .{ .name = "timber", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.5, .seam = true },
    .{
        .name = "stone",
        .ramp = tones(&.{ .ink, .wine, .rust, .orange }),
        .base = 0.4,
        .seam = true,
    },
    .{
        .name = "stone_dark",
        .ramp = tones(&.{ .ink, .wine, .wine, .rust }),
        .base = 0.4,
        .seam = true,
    },
    .{
        .name = "slate",
        .ramp = tones(&.{ .ink, .navy, .navy, .blue, .sky }),
        .base = 0.2,
        .seam = true,
    },
    .{ .name = "glass", .ramp = tones(&.{ .ink, .navy, .sky }), .base = 0.2 },
    .{ .name = "paint_blue", .ramp = tones(&.{ .navy, .blue, .sky }), .base = 0.45, .seam = true },
    .{ .name = "paint_red", .ramp = tones(&.{ .wine, .red, .pink }), .base = 0.45, .seam = true },
    .{ .name = "paint_snow", .ramp = tones(&.{ .sky, .snow }), .base = 0.5, .seam = true },
    .{
        .name = "sheet",
        .ramp = tones(&.{ .navy, .blue, .sky, .snow }),
        .base = 0.35,
        .seam = true,
    },
    .{
        .name = "sheet_rust",
        .ramp = tones(&.{ .wine, .rust, .orange }),
        .base = 0.3,
        .seam = true,
    },
    .{ .name = "solar", .ramp = tones(&.{ .ink, .navy, .blue }), .base = 0.25 },
    .{ .name = "glint", .ramp = tones(&.{.sky}), .detail = true },
    .{ .name = "flower", .ramp = tones(&.{ .red, .pink }), .detail = true },
    .{ .name = "wood_end", .ramp = tones(&.{ .wine, .rust, .orange }), .base = 0.55, .seam = true },
    .{ .name = "vampire_coat", .ramp = tones(&.{ .ink, .navy, .navy, .navy, .blue }), .base = 0.4 },
    .{
        .name = "vampire_lining",
        .ramp = tones(&.{ .ink, .wine, .wine, .wine, .red }),
        .base = 0.4,
    },
    .{ .name = "vampire_skin", .ramp = tones(&.{ .sky, .snow, .snow }), .base = 0.55 },
    .{ .name = "vampire_hair", .ramp = tones(&.{ .ink, .navy, .blue }), .base = 0.45 },
    .{ .name = "vampire_ink", .ramp = tones(&.{ .ink, .ink, .navy }), .base = 0.45 },
    .{ .name = "vampire_hair_dim", .ramp = tones(&.{ .ink, .navy, .navy, .blue }), .base = 0.5 },
    .{ .name = "vampire_collar_red", .ramp = tones(&.{ .ink, .wine, .red, .red }), .base = 0.5 },
    .{
        .name = "thatch_rust",
        .ramp = tones(&.{ .wine, .rust, .orange }),
        .base = 0.2,
        .seam = true,
    },
    .{
        .name = "thatch_old",
        .ramp = tones(&.{ .wine, .rust, .rust, .orange }),
        .base = 0.15,
        .seam = true,
    },
    .{ .name = "thatch_dark", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.35, .seam = true },
    .{ .name = "glass_lit", .ramp = tones(&.{ .orange, .sand }), .base = 0.25 },
    .{ .name = "hole", .ramp = tones(&.{.clear}), .base = 0 },
    .{
        .name = "slate_side",
        .ramp = tones(&.{ .ink, .navy, .navy, .blue, .sky }),
        .base = 0.45,
        .seam = true,
    },
    .{ .name = "tripod_leg", .ramp = tones(&.{ .wine, .rust, .rust }), .base = 0.2 },
    .{ .name = "tripod_brass", .ramp = tones(&.{ .wine, .rust, .orange, .sand }), .base = 0.52 },
    .{ .name = "tripod_band", .ramp = tones(&.{.sand}), .detail = true },
    .{ .name = "tripod_shoe", .ramp = tones(&.{.ink}), .base = 0.5 },
    .{ .name = "tripod_crack", .ramp = tones(&.{.snow}), .detail = true },
    .{ .name = "tripod_lens", .ramp = tones(&.{.navy}), .detail = true },
    .{ .name = "tripod_bob", .ramp = tones(&.{ .orange, .sand }), .base = 0.55 },
    .{ .name = "tripod_string", .ramp = tones(&.{.ink}), .detail = true, .bare = true },
    .{ .name = "tripod_bubble", .ramp = tones(&.{.snow}), .detail = true, .free = true },
    .{ .name = "tripod_vial", .ramp = tones(&.{.sky}), .detail = true },
    .{ .name = "wolf_l1_tip", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.5 },
    .{
        .name = "wolf_l1_fur",
        .ramp = tones(&.{ .ink, .wine, .wine, .rust, .rust, .orange }),
        .base = 0.4,
    },
    .{ .name = "wolf_l1_eye", .ramp = tones(&.{ .orange, .sand }), .base = 0.8, .detail = true },
    .{ .name = "wolf_l1_spike", .ramp = tones(&.{ .ink, .wine, .wine, .rust }), .base = 0.5 },
    .{ .name = "wolf_l1_scar", .ramp = tones(&.{ .orange, .sand }), .base = 0.7, .detail = true },
    .{ .name = "wolf_dusk2_eye", .ramp = tones(&.{ .sand, .snow }), .base = 0.85, .detail = true },
    .{ .name = "wolf_dusk2_scar", .ramp = tones(&.{ .ink, .wine }), .base = 0.7, .detail = true },
    .{ .name = "wolf_dusk2_bone", .ramp = tones(&.{ .ink, .navy, .sky }), .base = 0.55 },
    .{
        .name = "wolf_dusk2_fur",
        .ramp = tones(&.{
            .ink,
            .wine,
            .wine,
            .wine,
            .wine,
            .navy,
            .navy,
            .navy,
            .navy,
            .navy,
            .rust,
            .rust,
            .purple,
            .purple,
            .purple,
        }),
        .base = 0.4,
    },
    .{ .name = "wolf_dusk2_tip", .ramp = tones(&.{ .ink, .wine, .rust, .purple }), .base = 0.5 },
    .{ .name = "wolf_dusk2_muzzle", .ramp = tones(&.{ .ink, .wine, .rust, .rust }), .base = 0.45 },
    .{ .name = "wolf_dusk2_paw", .ramp = tones(&.{ .ink, .wine, .wine }), .base = 0.4 },
    .{ .name = "wolf_dusk3_eye", .ramp = tones(&.{ .sand, .snow }), .base = 0.9, .detail = true },
    .{ .name = "wolf_dusk3_scar", .ramp = tones(&.{ .ink, .wine }), .base = 0.75, .detail = true },
    .{ .name = "wolf_dusk3_bone", .ramp = tones(&.{ .ink, .ink, .snow }), .base = 0.55 },
    .{ .name = "wolf_dusk3_gash", .ramp = tones(&.{.red}), .base = 0.8, .detail = true },
    .{
        .name = "wolf_dusk3_fur",
        .ramp = tones(&.{
            .ink,
            .ink,
            .ink,
            .ink,
            .ink,
            .ink,
            .wine,
            .navy,
            .navy,
            .navy,
            .rust,
            .rust,
            .purple,
            .purple,
            .purple,
        }),
        .base = 0.42,
    },
    .{ .name = "wolf_dusk3_tip", .ramp = tones(&.{ .ink, .ink, .wine, .purple }), .base = 0.5 },
    .{ .name = "wolf_dusk3_muzzle", .ramp = tones(&.{ .ink, .ink, .wine, .rust }), .base = 0.45 },
    .{ .name = "wolf_dusk3_paw", .ramp = tones(&.{ .ink, .ink, .wine }), .base = 0.4 },
    .{ .name = "vampire_cold_coat", .ramp = tones(&.{ .ink, .ink, .ink, .navy }), .base = 0.4 },
    .{ .name = "vampire_cold_lining", .ramp = tones(&.{ .navy, .sky, .snow, .snow }), .base = 0.5 },
    .{ .name = "vampire_cold_skin", .ramp = tones(&.{ .sky, .snow, .snow }), .base = 0.55 },
    .{ .name = "vampire_cold_hair", .ramp = tones(&.{ .navy, .sky, .snow }), .base = 0.45 },
    .{ .name = "vampire_cold_ink", .ramp = tones(&.{ .ink, .ink, .navy }), .base = 0.45 },
    .{
        .name = "vampire_cold_hair_dim",
        .ramp = tones(&.{ .navy, .navy, .sky, .snow }),
        .base = 0.5,
    },
    .{
        .name = "vampire_cold_collar_red",
        .ramp = tones(&.{ .ink, .navy, .sky, .snow }),
        .base = 0.5,
    },
    .{ .name = "vampire_dusk_coat", .ramp = tones(&.{ .ink, .ink, .navy, .purple }), .base = 0.4 },
    .{
        .name = "vampire_dusk_lining",
        .ramp = tones(&.{ .wine, .purple, .purple, .pink }),
        .base = 0.45,
    },
    .{ .name = "vampire_dusk_skin", .ramp = tones(&.{ .sky, .snow, .snow }), .base = 0.55 },
    .{ .name = "vampire_dusk_hair", .ramp = tones(&.{ .ink, .ink, .navy }), .base = 0.45 },
    .{ .name = "vampire_dusk_ink", .ramp = tones(&.{ .ink, .ink, .ink }), .base = 0.45 },
    .{
        .name = "vampire_dusk_hair_dim",
        .ramp = tones(&.{ .ink, .ink, .navy, .purple }),
        .base = 0.5,
    },
    .{
        .name = "vampire_dusk_collar_red",
        .ramp = tones(&.{ .wine, .purple, .purple, .sand }),
        .base = 0.5,
    },
    .{ .name = "pet_blade", .ramp = tones(&.{ .sky, .snow, .snow }), .base = 0.6 },
    .{ .name = "pet_body", .ramp = tones(&.{ .orange, .peach, .peach }), .base = 0.6 },
    .{ .name = "pet_signal", .ramp = tones(&.{ .navy, .blue, .blue }), .base = 0.6 },
    .{ .name = "pet_hands", .ramp = tones(&.{ .orange, .sand, .sand }), .base = 0.6 },
    .{ .name = "pet_forms", .ramp = tones(&.{ .pink, .peach, .snow }), .base = 0.6 },
    .{ .name = "pet_cyborg", .ramp = tones(&.{ .navy, .sky, .snow }), .base = 0.6 },
    .{ .name = "pet_vampire", .ramp = tones(&.{ .wine, .red, .red }), .base = 0.6 },
    .{ .name = "pet_wolf", .ramp = tones(&.{ .purple, .pink, .peach }), .base = 0.6 },
    .{ .name = "pet_pirate", .ramp = tones(&.{ .ink, .ink, .navy }), .base = 0.5 },
    .{ .name = "pet_zombie", .ramp = tones(&.{ .pink, .snow, .snow }), .base = 0.6 },
    .{ .name = "bk_blade", .ramp = tones(&.{ .blue, .sky, .sky }), .base = 0.6 },
    .{ .name = "bk_body", .ramp = tones(&.{ .rust, .orange, .orange }), .base = 0.6 },
    .{ .name = "bk_signal", .ramp = tones(&.{ .ink, .navy, .navy }), .base = 0.6 },
    .{ .name = "bk_hands", .ramp = tones(&.{ .rust, .orange, .orange }), .base = 0.6 },
    .{ .name = "bk_forms", .ramp = tones(&.{ .purple, .pink, .pink }), .base = 0.6 },
    .{ .name = "bk_cyborg", .ramp = tones(&.{ .navy, .blue, .blue }), .base = 0.6 },
    .{ .name = "bk_vampire", .ramp = tones(&.{ .wine, .rust, .rust }), .base = 0.6 },
    .{ .name = "bk_wolf", .ramp = tones(&.{ .navy, .purple, .purple }), .base = 0.6 },
    .{ .name = "bk_pirate", .ramp = tones(&.{ .orange, .sand, .sand }), .base = 0.6 },
    .{ .name = "bk_zombie", .ramp = tones(&.{ .wine, .purple, .purple }), .base = 0.6 },
    .{ .name = "pet_snow", .ramp = tones(&.{ .sky, .snow, .snow }), .base = 0.6 },
    .{ .name = "pet_sand", .ramp = tones(&.{ .orange, .sand, .sand }), .base = 0.6 },
    .{ .name = "hub_blade", .ramp = tones(&.{ .orange, .sand }), .base = 0.6, .detail = true },
    .{ .name = "hub_body", .ramp = tones(&.{ .rust, .orange }), .base = 0.6, .detail = true },
    .{ .name = "hub_signal", .ramp = tones(&.{ .snow, .snow }), .base = 0.6, .detail = true },
    .{ .name = "hub_hands", .ramp = tones(&.{ .wine, .rust }), .base = 0.5, .detail = true },
    .{ .name = "hub_forms", .ramp = tones(&.{ .orange, .sand }), .base = 0.6, .detail = true },
    .{ .name = "hub_cyborg", .ramp = tones(&.{ .pink, .peach }), .base = 0.6, .detail = true },
    .{ .name = "hub_vampire", .ramp = tones(&.{ .ink, .wine }), .base = 0.5, .detail = true },
    .{ .name = "hub_wolf", .ramp = tones(&.{ .sand, .snow }), .base = 0.6, .detail = true },
    .{ .name = "hub_pirate", .ramp = tones(&.{ .orange, .sand }), .base = 0.6, .detail = true },
    .{ .name = "hub_zombie", .ramp = tones(&.{ .wine, .rust }), .base = 0.6, .detail = true },
    .{ .name = "sepal", .ramp = tones(&.{ .navy, .green, .green, .lime }), .base = 0.5 },
    .{ .name = "budscale", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.45 },
    .{ .name = "stem", .ramp = tones(&.{ .navy, .green, .green }), .base = 0.5 },
    .{ .name = "ball", .ramp = tones(&.{ .navy, .green, .green, .lime }), .base = 0.5 },
    .{ .name = "pod", .ramp = tones(&.{ .navy, .purple, .purple, .pink }), .base = 0.45 },
    .{
        .name = "bark",
        .ramp = tones(&.{ .navy, .wine, .rust, .rust }),
        .base = 0.42,
        .wood = true,
    },
    .{
        .name = "bark_root",
        .ramp = tones(&.{ .navy, .wine, .wine, .rust }),
        .base = 0.4,
        .wood = true,
    },
    .{
        .name = "bark_dark",
        .ramp = tones(&.{ .ink, .navy, .navy, .wine, .rust }),
        .base = 0.4,
        .wood = true,
    },
    .{
        .name = "bark_fur",
        .ramp = tones(&.{ .ink, .navy, .wine, .wine, .rust }),
        .base = 0.42,
        .wood = true,
    },
    .{
        .name = "leaf",
        .ramp = tones(&.{ .navy, .green, .green, .green, .lime, .sand }),
        .base = 0.42,
        .clumps = true,
    },
    .{
        .name = "leaf_deep",
        .ramp = tones(&.{ .navy, .navy, .green, .green, .lime }),
        .base = 0.42,
        .clumps = true,
    },
    .{
        .name = "leaf_red",
        .ramp = tones(&.{ .ink, .navy, .wine, .wine, .red }),
        .base = 0.45,
        .clumps = true,
    },
    .{
        .name = "leaf_gold",
        .ramp = tones(&.{ .wine, .rust, .orange, .sand, .sand }),
        .base = 0.5,
        .clumps = true,
    },
    .{ .name = "tuft", .ramp = tones(&.{ .ink, .navy, .navy, .purple }), .base = 0.42 },
    .{ .name = "gouge", .ramp = tones(&.{ .ink, .wine, .peach }), .base = 0.5 },
    .{ .name = "cable", .ramp = tones(&.{ .ink, .navy, .blue, .sky }), .base = 0.45 },
    .{ .name = "cable_pink", .ramp = tones(&.{ .wine, .purple, .pink }), .base = 0.5 },
    .{ .name = "thorn", .ramp = tones(&.{ .ink, .wine, .peach }), .base = 0.5 },
    .{ .name = "wire", .ramp = tones(&.{ .ink, .navy, .sky }), .base = 0.5 },
    .{
        .name = "petal",
        .ramp = tones(&.{ .purple, .pink, .peach, .snow }),
        .base = 0.55,
        .seam = true,
    },
    .{ .name = "pistil", .ramp = tones(&.{ .orange, .sand }), .base = 0.6, .detail = true },
    .{
        .name = "plank",
        .ramp = tones(&.{ .wine, .rust, .rust, .orange }),
        .base = 0.5,
        .seam = true,
    },
    .{ .name = "rope", .ramp = tones(&.{ .wine, .rust, .sand }), .base = 0.5 },
    .{
        .name = "bark_h",
        .ramp = tones(&.{ .navy, .wine, .rust, .rust }),
        .base = 0.42,
        .wood = true,
    },
    .{ .name = "band_metal", .ramp = tones(&.{ .ink, .navy, .navy, .blue, .sky }), .base = 0.5 },
    .{ .name = "scar", .ramp = tones(&.{ .wine, .sky, .snow }), .base = 0.55 },
    .{ .name = "apple", .ramp = tones(&.{ .wine, .red, .red, .orange }), .base = 0.5 },
    .{ .name = "moss_ground", .ramp = tones(&.{ .navy, .green, .green, .lime }), .base = 0.5 },
    // a scroll's roll and sheet (the casting kits), and a sheet lit by thunder
    .{ .name = "paper", .ramp = tones(&.{ .sand, .sand, .snow }), .base = 0.55 },
    .{ .name = "spark_cold", .ramp = tones(&.{ .blue, .sky, .snow }), .base = 0.7, .free = true },
    // Kittygun's coats (kb/design/weapons.txt Kittygun), its eyes, nose and open mouth
    .{ .name = "cat_blue", .ramp = tones(&.{ .navy, .blue, .blue, .sky }), .base = 0.5 },
    .{ .name = "cat_ginger", .ramp = tones(&.{ .wine, .rust, .orange, .sand }), .base = 0.5 },
    .{ .name = "cat_black", .ramp = tones(&.{ .ink, .ink, .navy, .blue }), .base = 0.45 },
    .{ .name = "cat_snow", .ramp = tones(&.{ .sky, .sky, .sky, .snow, .snow }), .base = 0.5 },
    .{ .name = "cat_eye", .ramp = tones(&.{.lime}), .detail = true },
    .{ .name = "cat_nose", .ramp = tones(&.{.pink}), .detail = true },
    .{ .name = "cat_mouth", .ramp = tones(&.{ .ink, .wine }), .base = 0.5, .detail = true },
    // the hands scroll's glove: its fingers apart by blue seams, the cuff's red band
    .{ .name = "glove", .ramp = tones(&.{ .blue, .sky, .sky, .snow, .snow }), .seam = true },
    .{ .name = "glove_band", .ramp = tones(&.{ .wine, .red, .red }), .base = 0.5 },
    // Ebur's bow (kb/design/weapons.txt Ebur): ivory turning to light, its string and arrows
    .{ .name = "ivory", .ramp = tones(&.{ .rust, .sand, .snow }), .base = 0.5 },
    .{ .name = "ivory_grip", .ramp = tones(&.{ .wine, .rust, .sand }), .base = 0.5 },
    .{
        .name = "light_warm",
        .ramp = tones(&.{ .sand, .snow, .snow }),
        .base = 0.8,
        .detail = true,
        .free = true,
    },
    .{
        .name = "ember",
        .ramp = tones(&.{ .red, .orange, .orange }),
        .base = 0.7,
        .detail = true,
        .free = true,
    },
    .{ .name = "bow_string", .ramp = tones(&.{.ink}), .detail = true, .bare = true },
    .{ .name = "arrow_shaft", .ramp = tones(&.{ .wine, .rust }), .detail = true },
    .{ .name = "arrow_head", .ramp = tones(&.{ .navy, .sky }), .detail = true },
    .{ .name = "arrow_fletch", .ramp = tones(&.{ .red, .snow }), .detail = true },
    .{ .name = "arrow_light", .ramp = tones(&.{ .sky, .snow }), .detail = true, .free = true },
    .{ .name = "vampire_count_coat", .ramp = tones(&.{ .ink, .ink, .ink, .wine }), .base = 0.42 },
    .{ .name = "vampire_count_lining", .ramp = tones(&.{ .wine, .red, .red, .red }), .base = 0.5 },
    .{ .name = "vampire_count_skin", .ramp = tones(&.{ .sky, .snow, .snow }), .base = 0.55 },
    .{ .name = "vampire_count_hair", .ramp = tones(&.{ .navy, .sky, .snow }), .base = 0.45 },
    .{ .name = "vampire_count_ink", .ramp = tones(&.{ .ink, .ink, .wine }), .base = 0.45 },
    // the cyborg's levels 2 and 3 (kb/design/forms.txt the violet furnace)
    .{
        .name = "plate_furnace",
        .ramp = tones(&.{ .navy, .purple, .purple, .pink }),
        .recolors = "plate",
    },
    .{ .name = "furnace_iron", .ramp = tones(&.{ .ink, .navy, .navy }), .recolors = "boots" },
    .{ .name = "furnace_slot", .ramp = tones(&.{.orange}), .detail = true, .burns = .orange },
    .{
        .name = "furnace_fire",
        .ramp = tones(&.{ .orange, .sand }),
        .detail = true,
        // a fire apart from what only glows: the game lets it lick (view/form/cyborg/furnace.zig)
        .burns = .peach,
    },
    .{ .name = "furnace_edge", .ramp = tones(&.{.pink}), .detail = true },
    .{ .name = "furnace_buckle", .ramp = tones(&.{.sand}), .detail = true },
    .{ .name = "coat_brown", .ramp = tones(&.{ .ink, .wine, .rust }), .base = 0.42 },
    .{ .name = "coat_black", .ramp = tones(&.{ .ink, .ink, .wine }), .base = 0.35 },
};

const by_name = blk: {
    @setEvalBranchQuota(100_000);
    var entries: [table.len]struct { []const u8, u8 } = undefined;
    for (&entries, table, 0..) |*e, m, i| e.* = .{ m.name, i };
    break :blk std.StaticStringMap(u8).initComptime(entries);
};

pub fn index_of(name: []const u8) ?u8 {
    return by_name.get(name);
}

pub const renders_as = blk: {
    @setEvalBranchQuota(100_000);
    var r: [table.len]u8 = undefined;
    for (table, &r, 0..) |m, *as, i| as.* = if (m.recolors) |n| index_of(n).? else i;
    break :blk r;
};

test "the vampire's materials: dark ramps on the palette, their inked pairs" {
    const t = std.testing;
    const names = [_][]const u8{
        "vampire_coat",       "vampire_lining", "vampire_skin",
        "vampire_hair",       "vampire_ink",    "vampire_hair_dim",
        "vampire_collar_red",
    };
    for (names) |n| {
        const m = table[index_of(n).?];
        try t.expect(!m.detail);
        for (m.ramp) |c| try t.expect(c >= 1 and c <= snow);
        if (!std.mem.eql(u8, n, "vampire_skin")) try t.expectEqual(@as(u8, ink), m.ramp[0]);
    }
    const hair = index_of("vampire_hair").?;
    try t.expect(is_inked(hair, index_of("vampire_coat").?));
    try t.expect(!is_inked(hair, index_of("vampire_ink").?));
    try t.expect(is_inked(index_of("vampire_hair_dim").?, index_of("vampire_coat").?));
    const red = index_of("vampire_collar_red").?;
    try t.expect(is_inked(index_of("vampire_skin").?, red));
}

test "the vampire's cold and dusk looks keep the base look's inked pairs" {
    for ([_][]const u8{ "cold", "dusk" }) |look| {
        var buf: [3][48]u8 = undefined;
        const hair = try std.fmt.bufPrint(&buf[0], "vampire_{s}_hair", .{look});
        const coat = try std.fmt.bufPrint(&buf[1], "vampire_{s}_coat", .{look});
        const plain = try std.fmt.bufPrint(&buf[2], "vampire_{s}_ink", .{look});
        try std.testing.expect(is_inked(index_of(hair).?, index_of(coat).?));
        try std.testing.expect(!is_inked(index_of(hair).?, index_of(plain).?));
    }
}

// raster ties go by the lowest index, so the table is append only: another tie rule would move
// every older export's px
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
        try std.testing.expect(i < table.len);
        std.testing.expectEqualStrings(name, table[i].name) catch |err| {
            std.debug.print("material {d}: {s} became {s}\n", .{ i, name, table[i].name });
            return err;
        };
    }
    try std.testing.expectEqual(@as(usize, 128), i);
    for (table[0..32]) |m| try std.testing.expect(m.recolors == null);
}
