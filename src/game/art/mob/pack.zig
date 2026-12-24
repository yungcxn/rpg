//! the packed mobs: each png's cells and poses, and where the build put every frame on the sheet

// assets/mobs/<mob>.png is the source: a row of cells a facing (right, down, up; left mirrors
// right), a cell a pose, a last row for what flies or lies alone; tool/derive/mob_pack.zig trims
// each frame to whole tiles and lays it into `free`
const std = @import("std");
const blob = @import("blob");

pub const Facing = enum { right, down, up };
/// a png's rows: the facings, then what is loose
pub const rows = std.enums.values(Facing).len + 1;
pub const loose_row = rows - 1;

/// w, h: a cell in tiles; feet: the px in it the mob stands on
const Sheet = struct { w: u8, h: u8, feet: [2]u8, Pose: type, Loose: type };

const sheets = .{
    .beekeeper = .{
        .w = 4,
        .h = 3,
        .feet = .{ 20, 42 },
        .Pose = enum { walk1, walk2, wind, hit, open, dead, openhit },
        .Loose = enum {},
    },
    .berserker = .{
        .w = 5,
        .h = 4,
        .feet = .{ 36, 57 },
        .Pose = enum { walk1, walk2, wind, hit, hack1, hack2, hack3, one },
        .Loose = enum {},
    },
    .butcher = .{
        .w = 5,
        .h = 4,
        .feet = .{ 30, 52 },
        .Pose = enum { walk1, walk2, wind, throw, pull1, pull2, rear, gore },
        .Loose = enum { hook },
    },
    .cobra = .{
        .w = 5,
        .h = 4,
        .feet = .{ 31, 42 },
        .Pose = enum {
            walk1,
            walk2,
            wind,
            spit,
            low,
            hit,
            bare,
            dead,
        },
        .Loose = enum {
            glob,
            pool1,
            pool2,
            small,
            shrunk,
            big,
            blister1,
            blister2,
            blister3,
            pale1,
            pale2,
            rot1,
            rot2,
            skin1,
            skin2,
            press,
            skull,
            rib,
            coil,
            walk_r1,
            wind_r1,
            spit_r1,
            low_r1,
            hit_r1,
            walk_d1,
            wind_d1,
            spit_d1,
            low_d1,
            hit_d1,
            walk_u1,
            wind_u1,
            spit_u1,
            low_u1,
            hit_u1,
            walk_r2,
            wind_r2,
            spit_r2,
            low_r2,
            hit_r2,
            walk_d2,
            wind_d2,
            spit_d2,
            low_d2,
            hit_d2,
            walk_u2,
            wind_u2,
            spit_u2,
            low_u2,
            hit_u2,
        },
    },

    .cowboy = .{
        .w = 4,
        .h = 5,
        .feet = .{ 30, 60 },
        .Pose = enum {
            walk1,
            walk2,
            swing,
            throw,
            tow,
            off,
            turnd,
            turnu,
            bike,
            fall,
            crawl1,
            crawl2,
            call,
        },
        .Loose = enum { leg, trunk, arm, skull, hat },
    },
    .demon = .{
        .w = 6,
        .h = 5,
        .feet = .{ 44, 51 },
        .Pose = enum { walk1, walk2, wind, hit },
        .Loose = enum {
            flame1,
            flame2,
            flame3,
            lit,
            orb1,
            orb2,
            orb3,
            seed1,
            seed2,
            glow,
            blaze1_1,
            blaze1_2,
            blaze1_3,
            blaze2_1,
            blaze2_2,
            blaze2_3,
            blaze3_1,
            blaze3_2,
            blaze3_3,
            scorch,
            scorch_old,
            burst,
            burst_old,
            smear_r,
            torn_r,
            smear_d,
            torn_d,
            smear_u,
            torn_u,
            ring1,
            ring2,
            ring3,
            ring4,
            cold,
            spent,
            ash1,
            ash2,
            ash3,
            ash4,
            ash5,
            ash6,
            heap1,
            heap2,
            heap3,
            skull,
        },
    },
    .gunslinger = .{
        .w = 4,
        .h = 4,
        .feet = .{ 28, 51 },
        .Pose = enum { walk1, walk2, aim1, kick1, aim2, kick2, open, hit },
        .Loose = enum { shot, stone, split, coat, heap, hat, gun, eye },
    },
    .hag = .{
        .w = 4,
        .h = 4,
        .feet = .{ 24, 50 },
        .Pose = enum { walk1, walk2, wind, hit },
        .Loose = enum {},
    },
    .headless = .{
        .w = 4,
        .h = 5,
        .feet = .{ 30, 58 },
        .Pose = enum { walk1, walk2, wind, blind, dead, up, hit },
        .Loose = enum { head1, head2, head3, head4 },
    },
    .hellhound = .{
        .w = 4,
        .h = 4,
        .feet = .{ 29, 41 },
        .Pose = enum { walk1, run1, run2, run3, wind, shoot, fall, dead },
        .Loose = enum {
            open_r,
            shut_r,
            bud_r,
            open_d,
            shut_d,
            bud_d,
            shut_u,
            open_u,
            bud_u,
            glow1,
            glow2,
            scar,
            loose1_r,
            loose2_r,
            loose1_d,
            loose2_d,
            loose1_u,
            loose2_u,
            rest,
        },
    },
    .imp = .{
        .w = 3,
        .h = 3,
        .feet = .{ 21, 30 },
        .Pose = enum {
            walk1,
            wind,
            walk2,
            catch_,
            hit,
            taunt,
            burnt,
            fumble,
            offer,
            scream,
        },
        .Loose = enum {
            fire1,
            fire2,
            fire3,
            fire4,
            big1,
            big2,
            big3,
            big4,
            coal1,
            coal2,
            ash,
        },
    },
    .lumberjack = .{
        .w = 7,
        .h = 6,
        .feet = .{ 50, 58 },
        .Pose = enum { walk1, walk2, run1, run2, wind, saw, stuck, trip, bare, fear },
        .Loose = enum {
            pine,
            pine_stump,
            pine_0,
            pine_1,
            pine_2,
            pine_3,
            pine_4,
            pine_5,
            apple,
            apple_stump,
            apple_0,
            apple_1,
            apple_2,
            apple_3,
            apple_4,
            apple_5,
            birch,
            birch_stump,
            birch_0,
            birch_1,
            birch_2,
            birch_3,
            birch_4,
            birch_5,
            saw,
            sawup,
            legs,
            cab,
            cab_off,
            bird,
            birdup,
        },
    },
    .mecha = .{
        .w = 7,
        .h = 7,
        .feet = .{ 43, 78 },
        .Pose = enum {
            walk1,
            walk2,
            up1,
            cut1,
            up2,
            cut2,
            up3,
            cut3,
            up4,
            cut4,
            dash,
            white,
            vent,
            dead,
        },
        .Loose = enum {
            wreck,
            sword,
            cut4a_r,
            cut4b_r,
            cut3a_r,
            cut3b_r,
            cut2a_r,
            cut2b_r,
            cut1a_r,
            cut1b_r,
            cut4a_d,
            cut4b_d,
            cut3a_d,
            cut3b_d,
            cut2a_d,
            cut2b_d,
            cut1a_d,
            cut1b_d,
            cut4a_u,
            cut4b_u,
            cut3a_u,
            cut3b_u,
            cut2a_u,
            cut2b_u,
            cut1a_u,
            cut1b_u,
            glint,
        },
    },
    .ogre = .{
        .w = 6,
        .h = 6,
        .feet = .{ 39, 70 },
        .Pose = enum { walk1, walk2, wind, hit, toss },
        .Loose = enum {
            stump1,
            stump2,
            stump3,
            stump4,
            chip1,
            chip2,
            chip3,
            chip4,
            broken1,
            broken2,
            broken3,
            broken4,
            hole,
            grave,
            smear_r,
            torn_r,
            smear_d,
            torn_d,
            smear_u,
            torn_u,
            tear1_0,
            tear1_1,
            tear1_2,
            tear1_3,
            tear1_4,
            tear2_0,
            tear2_1,
            tear2_2,
            tear2_3,
            tear2_4,
            old1_0,
            old1_1,
            old1_2,
            old1_3,
            old1_4,
            old2_0,
            old2_1,
            old2_2,
            old2_3,
            old2_4,
        },
    },
    .sackman = .{
        .w = 5,
        .h = 5,
        .feet = .{ 37, 60 },
        .Pose = enum {
            walk1,
            walk2,
            run1,
            run2,
            wind,
            spin,
            stuck,
            spin_dr,
            spin_ur,
            reel,
        },
        .Loose = enum {
            tree,
            tree_cut,
            stone,
            stone_cut,
            stump,
            stump_cut,
            big,
            thin,
            braid,
            dog,
        },
    },
    .skeleton = .{
        .w = 4,
        .h = 4,
        .feet = .{ 28, 55 },
        .Pose = enum { walk1, walk2, wind, hit, barewalk1, barehit },
        .Loose = enum {},
    },
    .suit = .{
        .w = 5,
        .h = 5,
        .feet = .{ 39, 60 },
        .Pose = enum { walk1, walk2, open, gape, bite, choke },
        .Loose = enum {
            case,
            open,
            far1,
            far2,
            far3,
            far4,
            far5,
            near1,
            near2,
            near3,
            near4,
            near5,
            falls,
            gasps,
            curls,
            leaps,
            dead,
        },
    },
    .vultures = .{
        .w = 5,
        .h = 4,
        .feet = .{ 37, 54 },
        .Pose = enum { walk1, walk2, wind, hit, dive, land, flap },
        .Loose = enum { shade1, shade2 },
    },
    .wolves = .{
        .w = 3,
        .h = 2,
        .feet = .{ 21, 28 },
        .Pose = enum { walk1, walk2, wind, hit, dead, call, roll },
        .Loose = enum {},
    },
};

pub const Mob = std.meta.FieldEnum(@TypeOf(sheets));
pub const mobs = std.enums.values(Mob).len;

pub fn sheet(comptime mob: Mob) Sheet {
    const of = @field(sheets, @tagName(mob));
    return .{ .w = of.w, .h = of.h, .feet = of.feet, .Pose = of.Pose, .Loose = of.Loose };
}

/// what the build needs of a sheet at run time
pub const Cells = struct { w: u8, h: u8, feet: [2]u8, poses: u8, loose: u8 };

pub const cells: std.EnumArray(Mob, Cells) = blk: {
    var out: std.EnumArray(Mob, Cells) = .initUndefined();
    for (std.enums.values(Mob)) |mob| {
        const of = sheet(mob);
        out.set(mob, .{
            .w = of.w,
            .h = of.h,
            .feet = of.feet,
            .poses = std.enums.values(of.Pose).len,
            .loose = std.enums.values(of.Loose).len,
        });
    }
    break :blk out;
};

const max_poses = blk: {
    var most: usize = 0;
    for (cells.values) |of| most = @max(most, of.poses, of.loose);
    break :blk most;
};

/// the sheet's tiles the packs may fill (x, y, w, h), the vampire's first (tool/derive.zig), none
/// of them a drawn strip's cell; off the cyborg's rows 26 to 31
pub const free = [_][4]u8{
    .{ 21, 142, 67, 18 },
    .{ 170, 142, 38, 18 },
    .{ 154, 81, 15, 45 },
    .{ 0, 82, 48, 12 },
    .{ 143, 54, 65, 7 },
    .{ 163, 68, 45, 10 },
    .{ 0, 65, 46, 9 },
    .{ 36, 108, 68, 6 },
    .{ 104, 70, 47, 6 },
    .{ 97, 122, 57, 4 },
    .{ 88, 142, 16, 14 },
    .{ 169, 81, 11, 17 },
    .{ 52, 38, 30, 6 },
    .{ 200, 32, 8, 22 },
    .{ 48, 82, 42, 4 },
    .{ 56, 119, 41, 4 },
    .{ 0, 35, 41, 4 },
    .{ 200, 78, 8, 20 },
    .{ 0, 126, 168, 9 },
    .{ 0, 136, 104, 6 },
    .{ 120, 78, 71, 3 },
    .{ 40, 99, 57, 6 },
    .{ 40, 123, 57, 3 },
    .{ 150, 61, 54, 3 },
    .{ 100, 6, 36, 3 },
};

/// tiles tx, ty, w, h (w 0: the mob has no such frame); the feet px right of the box's middle and
/// px over its bottom, as the sprite's size takes them
pub const Frame = struct { tx: u8, ty: u8, w: u8, h: u8, feet_x: i8, feet_up: i8 };
pub const Table = [mobs][rows][max_poses]Frame;

// a lazy decl: the build imports this file for the cells and the layout alone
const table: Table = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Table, @embedFile("mob_pack"), null) catch |err|
        @compileError("mob_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};

/// tiles of the longest side a frame has
pub const widest: usize = blk: {
    @setEvalBranchQuota(100_000);
    var most: u8 = 0;
    for (table) |facings| for (facings) |poses| for (poses) |of| {
        most = @max(most, of.w, of.h);
    };
    break :blk most;
};

/// the frame of a pose the mob has in that facing
pub fn frame(comptime mob: Mob, facing: Facing, pose: sheet(mob).Pose) Frame {
    return table[@backingInt(mob)][@backingInt(facing)][@backingInt(pose)];
}

pub fn loose(comptime mob: Mob, what: sheet(mob).Loose) Frame {
    return table[@backingInt(mob)][loose_row][@backingInt(what)];
}
