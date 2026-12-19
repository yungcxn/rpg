//! sheet strips of the player and the sword

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");

const blade_room = @import("blade_room");
const base_blade_pack = @import("base/blade_pack.zig");
const base_sheet = @import("base/sheet.zig");

pub const idle = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = .{ .tx = 57, .ty = 0, .frames = 2 },
    .up = .{ .tx = 59, .ty = 0, .frames = 2 },
    .right = .{ .tx = 61, .ty = 0, .frames = 2 },
    .left = .{ .tx = 63, .ty = 0, .frames = 2 },
});
pub const move = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = .{ .tx = 33, .ty = 0, .frames = 6 },
    .up = .{ .tx = 39, .ty = 0, .frames = 6 },
    .right = .{ .tx = 45, .ty = 0, .frames = 6 },
    .left = .{ .tx = 51, .ty = 0, .frames = 6 },
});
pub const run = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = wide(10, 11, 6),
    .up = wide(28, 11, 6),
    .right = wide(46, 11, 6),
    .left = wide(64, 11, 6),
});
pub const swing = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = wide(0, 15, 4),
    .up = wide(12, 15, 4),
    .right = wide(24, 15, 4),
    .left = wide(36, 15, 4),
});
pub const hurt = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = .{ .tx = 65, .ty = 0, .frames = 1 },
    .up = .{ .tx = 66, .ty = 0, .frames = 1 },
    .right = .{ .tx = 67, .ty = 0, .frames = 1 },
    .left = .{ .tx = 68, .ty = 0, .frames = 1 },
});
pub const hurt_flash = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = .{ .tx = 69, .ty = 0, .frames = 1 },
    .up = .{ .tx = 70, .ty = 0, .frames = 1 },
    .right = .{ .tx = 71, .ty = 0, .frames = 1 },
    .left = .{ .tx = 72, .ty = 0, .frames = 1 },
});
pub const lift = sideways(carrying(48, 2), 104);
pub const carry = carrying(50, 6);
pub const throw = sideways(carrying(56, 2), 110);
pub const grip = cell.at(88, 15);
pub const roll = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = .{ .tx = 9, .ty = 39, .frames = 9 },
    .up = .{ .tx = 0, .ty = 39, .frames = 9 },
    .right = .{ .tx = 18, .ty = 39, .frames = 9 },
    .left = .{ .tx = 18, .ty = 39, .frames = 9, .flip = true },
});
pub const arcs = std.enums.EnumArray(SheetStrip.Arc, SheetStrip.Strips).init(.{
    .swing = swing,
    .back = .init(.{
        .down = wide(0, 17, 4),
        .up = wide(12, 17, 4),
        .right = row4(41),
        .left = row4(45),
    }),
    .chop = .init(.{
        .down = row4(49),
        .up = row4(53),
        .right = wide(24, 17, 4),
        .left = wide(36, 17, 4),
    }),
    .thrust = .init(.{
        .down = wide(48, 17, 4),
        .up = row4(69),
        .right = wide(60, 17, 4),
        .left = wide(72, 17, 4),
    }),
    .sweep = .init(.{
        .down = wide(8, 13, 4),
        .up = wide(20, 13, 4),
        .right = wide(32, 13, 4),
        .left = wide(44, 13, 4),
    }),
    .stab = .init(.{
        .down = wide(56, 13, 4),
        .up = wide(68, 13, 4),
        .right = wide(80, 13, 4),
        .left = wide(92, 13, 4),
    }),
    .back_cut = .init(.{
        .down = wide(164, 9, 4),
        .up = wide(176, 9, 4),
        .right = wide(188, 9, 4),
        .left = wide(104, 11, 4),
    }),
    .turn = .init(.{
        .down = wide(104, 9, 5),
        .up = wide(119, 9, 5),
        .right = wide(134, 9, 5),
        .left = wide(149, 9, 5),
    }),
    .long_lunge = .init(.{
        .down = wide(116, 11, 4),
        .up = wide(128, 11, 4),
        .right = wide(140, 11, 4),
        .left = wide(152, 11, 4),
    }),
    .cleave = .init(.{
        .down = wide(116, 13, 4),
        .up = wide(128, 13, 4),
        .right = wide(140, 13, 4),
        .left = wide(152, 13, 4),
    }),
    .broad_sweep = .init(.{
        .down = wide(164, 13, 4),
        .up = wide(176, 13, 4),
        .right = wide(188, 13, 4),
        .left = wide(104, 15, 4),
    }),
    // Fallow's own (kb/design/weapons.txt Fallow): the spin's frames are the held out pose of
    // each facing in turning order
    .reap = four(104, 17),
    .back_reap = four(152, 17),
    .hook = four(104, 19),
    .dash = four(152, 19),
    .spin = four(104, 21),
    // Dreck's own (kb/design/weapons.txt Dreck): one hand, close in
    .shiv = four(104, 23),
    .shiv_low = four(152, 23),
    .rip_back = four(104, 25),
    .twist = four(152, 25),
    .drag = four(104, 27),
    .plunge = four(104, 29),
    .clinch = four(152, 29),
    .hamstring = four(152, 27),
    .shiv_rise = four(152, 21),
    .shiv_run = four(152, 46),
    .shove_stab = four(152, 52),
    // Well Chain's own (kb/design/weapons.txt Well Chain moves): swung from the shoulder, whole
    // body
    .wellchain_lash = four(104, 64),
    .wellchain_back = four(152, 64),
    .wellchain_whirl = four(104, 66),
    .wellchain_cast = four(152, 66),
    .wellchain_slam = four(104, 68),
    // Shears' own (kb/design/weapons.txt Shears moves): a blade in each hand, arms wide, low
    .shears_cross = four(104, 32),
    .shears_back = four(152, 32),
    .shears_snap = four(104, 34),
    .shears_shear = four(152, 34),
    .shears_run = four(104, 36),
    // Boulderhead's own (kb/design/weapons.txt Boulderhead moves): both hands on the mast
    .boulderhead_swing = four(104, 48),
    .boulderhead_back = four(152, 48),
    .boulderhead_slam = four(104, 50),
    .boulderhead_spin = four(152, 50),
    .boulderhead_drop = four(104, 52),
    // Shepherd's Reach's own (kb/design/weapons.txt Shepherd's Reach moves): both hands on the
    // haft; the levelled stance then its run, the strike then its hop and landing
    .reach_jab = four(104, 38),
    .reach_thrust = four(152, 38),
    .reach_level = row(104, 40, 7),
    .reach_hook = row(104, 42, 5),
    .reach_rake = four(104, 46),
    // Glowy's own (kb/design/weapons.txt the boomerang throw): the sidearm throw, the catch's
    // jolt and the low guard it rolls into
    .glowy_throw = four(116, 15),
    .glowy_catch = row(164, 15, 2),
});
// the late chop: a held coil, then the chop's own frames (its blade is the chop's)
pub const held = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = wide(164, 11, 4),
    .up = wide(176, 11, 4),
    .right = wide(188, 11, 4),
    .left = wide(104, 13, 4),
});

// the scrolls' read aloud (agent/workfiles/art/player/cast.txt): hold, read, flare, flare
// out, settle; the left its own render (a mirrored lit strip reads dark)
pub const read_fire = read_at(0, 4);
pub const read_thunder = read_at(2, 6);
// the hands scroll's (agent/workfiles/art/player/cast_hands.txt): in the free rows beside them
pub const read_glove = std.enums.EnumArray(SheetStrip.Dir, SheetStrip).init(.{
    .down = wide(169, 4, 5),
    .up = wide(169, 6, 5),
    .right = wide(184, 4, 5),
    .left = wide(184, 6, 5),
});

fn read_at(ty: u8, left_ty: u8) std.enums.EnumArray(SheetStrip.Dir, SheetStrip) {
    return .init(.{
        .down = wide(154, ty, 5),
        .up = wide(184, ty, 5),
        .right = wide(169, ty, 5),
        .left = wide(154, left_ty, 5),
    });
}

// Kittygun (agent/workfiles/art/player/cat.txt): the bodies hold a hidden cat; the cat alone, a
// strip per level in 32 px cells on the body's ground point, nudged per body frame by the
// export's cat mark (the aim frames are the cat's own, no nudge)
pub const kitty = struct {
    pub const CatFrame = enum(u8) { aim, fire, kick, leap, rake };
    // a cat cell is square, its middle drawn over the body's
    pub const cell_tiles = 2;
    pub const cell_px = cell_tiles * layout.tile_px;
    pub const Held = struct { cat: CatFrame, nudge: [2]i8, flash: bool = false };

    pub const idle_body = narrow(0, 2);
    pub const move_body = narrow(8, 6);
    // aim, fire, kick, the release (the cat gone), aim again
    pub const aim_body = narrow(32, 5);
    pub const run_body = row(52, 76, 6);
    pub const cats = [3]SheetStrip.Strips{ cat_row(0), cat_row(40), cat_row(80) };

    const aim_cats = [5]?CatFrame{ .aim, .fire, .kick, null, .aim };
    const idle_nudge = [2][2]i8{ .{ 0, 0 }, .{ 0, 1 } };
    const move_nudge = strides(.{ 0, 0 }, .{ 0, 1 }, .{ 0, 0 });
    // the roll: the cat springs off the crouch, leaps over the tumbling body and drops back into
    // the arms as it stands; the flinch: the startled cat clings on, head thrown back
    const roll_cats = [9]CatFrame{ .aim, .leap, .leap, .leap, .leap, .leap, .leap, .leap, .aim };
    const roll_nudge = [9][2]i8{
        .{ 0, 3 },   .{ 0, -4 }, .{ 0, -8 }, .{ 0, -11 }, .{ 0, -12 },
        .{ 0, -11 }, .{ 0, -8 }, .{ 0, -4 }, .{ 0, 0 },
    };
    const hurt_nudge: [2]i8 = .{ 0, 1 };
    // per level the px of a cat's firing cell its muzzle flash leaves from: one past the mouth
    // (the cells' mouths, the left ones drawn on their own); from the back over the player's head
    pub const flash_at = [3]std.enums.EnumArray(SheetStrip.Dir, [2]i8){
        flashes(.{ 14, 25 }, .{ 18, 9 }, .{ 28, 22 }, .{ 3, 21 }),
        flashes(.{ 13, 26 }, .{ 18, 9 }, .{ 26, 22 }, .{ 5, 21 }),
        flashes(.{ 13, 24 }, .{ 18, 9 }, .{ 25, 22 }, .{ 6, 21 }),
    };
    // the kick frame's mouth off the firing frame's: thrown up and back (the export's marks)
    pub const kick_mouth = flashes(.{ 0, -3 }, .{ 0, -2 }, .{ -1, -2 }, .{ 1, -2 });

    fn flashes(
        down: [2]i8,
        up: [2]i8,
        right: [2]i8,
        left: [2]i8,
    ) std.enums.EnumArray(SheetStrip.Dir, [2]i8) {
        return .init(.{ .down = down, .up = up, .right = right, .left = left });
    }

    const run_nudge = std.enums.EnumArray(SheetStrip.Dir, [6][2]i8).init(.{
        .down = strides(.{ 0, 2 }, .{ 0, 1 }, .{ 0, -1 }),
        .up = strides(.{ 0, 1 }, .{ 0, 1 }, .{ 0, -1 }),
        .right = strides(.{ 1, 2 }, .{ 1, 1 }, .{ 0, -1 }),
        .left = strides(.{ -1, 2 }, .{ -1, 1 }, .{ 0, -1 }),
    });

    // the bodies stand in for the look's strips frame for frame
    comptime {
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            const same = idle_body.get(dir).frames == look.idle.get(dir).frames and
                move_body.get(dir).frames == look.move.get(dir).frames and
                run_body.get(dir).frames == look.run.get(dir).frames and
                look.roll.get(dir).frames == roll_cats.len;
            if (!same) @compileError("a Kittygun body's frames differ from the look's");
        }
    }

    /// the cat a Kittygun body frame holds and where, the roll's leap and the flinch's clinging
    /// too; none on another body or past the release
    pub fn carried(body: SheetStrip, frame: u32) ?Held {
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            if (std.meta.eql(body, look.roll.get(dir))) {
                return .{ .cat = roll_cats[frame], .nudge = roll_nudge[frame] };
            }
            if (std.meta.eql(body, look.hurt.get(dir))) {
                return .{ .cat = .kick, .nudge = hurt_nudge };
            }
            if (std.meta.eql(body, look.hurt_flash.get(dir))) {
                return .{ .cat = .kick, .nudge = hurt_nudge, .flash = true };
            }
            if (std.meta.eql(body, idle_body.get(dir))) {
                return .{ .cat = .aim, .nudge = idle_nudge[frame] };
            }
            if (std.meta.eql(body, move_body.get(dir))) {
                return .{ .cat = .aim, .nudge = move_nudge[frame] };
            }
            if (std.meta.eql(body, run_body.get(dir))) {
                return .{ .cat = .aim, .nudge = run_nudge.get(dir)[frame] };
            }
            if (std.meta.eql(body, aim_body.get(dir))) {
                return .{ .cat = aim_cats[frame] orelse return null, .nudge = .{ 0, 0 } };
            }
        }
        return null;
    }

    test "kitty.carried: the cat and its nudge per body frame, none past the release" {
        const t = std.testing;
        const step = carried(move_body.get(.left), 4).?;
        try t.expectEqual(Held{ .cat = .aim, .nudge = .{ 0, 1 } }, step);
        try t.expectEqual(CatFrame.kick, carried(aim_body.get(.up), 2).?.cat);
        try t.expectEqual(null, carried(aim_body.get(.right), 3));
        try t.expectEqual(null, carried(look.idle.get(.down), 0));
        try t.expectEqual(CatFrame.leap, carried(look.roll.get(.left), 4).?.cat);
        try t.expect(carried(look.hurt_flash.get(.up), 0).?.flash);
        try t.expect(!carried(look.hurt.get(.up), 0).?.flash);
    }

    // both feet's strides of a six frame step strip
    fn strides(plant: [2]i8, pass: [2]i8, rise: [2]i8) [6][2]i8 {
        const stride = [3][2]i8{ plant, pass, rise };
        return stride ++ stride;
    }

    fn narrow(tx: u8, frames: u8) SheetStrip.Strips {
        return .init(.{
            .down = .{ .tx = tx, .ty = 76, .frames = frames },
            .up = .{ .tx = tx + frames, .ty = 76, .frames = frames },
            .right = .{ .tx = tx + frames * 2, .ty = 76, .frames = frames },
            .left = .{ .tx = tx + frames * 3, .ty = 76, .frames = frames },
        });
    }

    fn cat_row(tx: u8) SheetStrip.Strips {
        const frames = std.enums.values(CatFrame).len;
        const down_strip: SheetStrip = .{ .tx = tx, .ty = 78, .frames = frames, .w = cell_tiles };
        return .init(.{
            .down = down_strip,
            .up = shifted(down_strip, 1),
            .right = shifted(down_strip, 2),
            .left = shifted(down_strip, 3),
        });
    }

    fn shifted(strip: SheetStrip, facings: u8) SheetStrip {
        var out = strip;
        out.tx += facings * strip.frames * strip.w;
        return out;
    }
};

// Ebur's bow is in the body (agent/workfiles/art/player/bow.txt): the loose (nock, half, full,
// loose, follow, rest) and the drawn walk (the full draw standing, six strides), a level's bodies
// `level_rows` under the one before; levels 2 and 3 light their bow by a glow strip `glow_rows`
// under the body, the light alone and its shimmer; out of its moves the bow is carried in hand
// (`in_hand`, the look's bodies frame for frame), over the drawn roll the bow alone (`roll_bow`)
pub const ebur = struct {
    pub const loose = bows(169, 98, 6, 3);
    pub const walk = bows(187, 98, walk_frames, 3);
    pub const level_rows = 8;
    pub const glow_rows = 2 * level_rows;
    pub const in_hand = [3]SheetStrip.Look{ carried(0), carried(1), carried(2) };
    pub const roll_bow = flipped_left(bows(136, carry_top, 9, 2));
    const carry_top = 82;
    /// the draw star's middle in the drawn walk's body cell per facing, its row per frame: a px
    /// past the arrow's head (its upper row facing a side), every level's arrow alike
    pub const star_at = std.EnumArray(SheetStrip.Dir, StarSpot).init(.{
        .down = .{ .x = 24, .y = .{ 29, 29, 30, 29, 29, 30, 29 } },
        .up = .{ .x = 23, .y = .{ 1, 1, 2, 0, 1, 2, 0 } },
        .right = .{ .x = 36, .y = .{ 20, 20, 21, 20, 20, 21, 20 } },
        .left = .{ .x = 11, .y = .{ 20, 20, 21, 20, 20, 21, 20 } },
    });
    const StarSpot = struct { x: u8, y: [walk_frames]u8 };
    const walk_frames = 7;

    /// the body of a level `gain` levels over the first, from the first's
    pub fn leveled(strip: SheetStrip, gain: u2) SheetStrip {
        var out = strip;
        out.ty += @as(u8, gain) * level_rows;
        return out;
    }

    fn carried(gain: u2) SheetStrip.Look {
        var out = look;
        out.idle = level_all(bows(104, carry_top, 2, 2), gain);
        out.move = level_all(bows(108, carry_top, 6, 2), gain);
        out.hurt = level_all(bows(120, carry_top, 1, 2), gain);
        out.hurt_flash = level_all(bows(122, carry_top, 1, 2), gain);
        out.run = level_all(bows(124, carry_top, 6, 2), gain);
        return out;
    }

    fn level_all(strips: SheetStrip.Strips, gain: u2) SheetStrip.Strips {
        var out = strips;
        for (&out.values) |*strip| strip.* = leveled(strip.*, gain);
        return out;
    }

    // the left is the right's flipped (as the drawn roll's)
    fn flipped_left(strips: SheetStrip.Strips) SheetStrip.Strips {
        var out = strips;
        var left = strips.get(.right);
        left.flip = true;
        out.set(.left, left);
        return out;
    }

    fn bows(tx: u8, top: u8, frames: u8, w: u8) SheetStrip.Strips {
        return .init(.{
            .down = .{ .tx = tx, .ty = top, .frames = frames, .w = w },
            .up = .{ .tx = tx, .ty = top + 2, .frames = frames, .w = w },
            .right = .{ .tx = tx, .ty = top + 4, .frames = frames, .w = w },
            .left = .{ .tx = tx, .ty = top + 6, .frames = frames, .w = w },
        });
    }

    // the carry stands in for the look's bodies frame for frame, the roll's bow over its body
    comptime {
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            const first = in_hand[0];
            const same = first.idle.get(dir).frames == idle.get(dir).frames and
                first.move.get(dir).frames == move.get(dir).frames and
                first.run.get(dir).frames == run.get(dir).frames and
                first.hurt.get(dir).frames == hurt.get(dir).frames and
                roll_bow.get(dir).frames == roll.get(dir).frames and
                roll_bow.get(dir).flip == roll.get(dir).flip;
            if (!same) @compileError("an Ebur carry strip's frames differ from the look's");
        }
    }
};

fn row4(tx: u8) SheetStrip {
    return .{ .tx = tx, .ty = 4, .frames = 4 };
}

// a 4 frame arc's facings side by side: down, up, right, left
fn four(tx: u8, ty: u8) std.enums.EnumArray(SheetStrip.Dir, SheetStrip) {
    return row(tx, ty, 4);
}

fn row(tx: u8, ty: u8, frames: u8) std.enums.EnumArray(SheetStrip.Dir, SheetStrip) {
    return .init(.{
        .down = wide(tx, ty, frames),
        .up = wide(tx + frames * 3, ty, frames),
        .right = wide(tx + frames * 6, ty, frames),
        .left = wide(tx + frames * 9, ty, frames),
    });
}

fn wide(tx: u8, ty: u8, frames: u8) SheetStrip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = 3 };
}

pub const look: SheetStrip.Look = .{
    .idle = idle,
    .move = move,
    .run = run,
    .roll = roll,
    .swing = swing,
    .hurt = hurt,
    .hurt_flash = hurt_flash,
    .steps = .{ 1, 4 },
};

pub const sword = struct {
    pub const frames = base_blade_pack.max_frames;
    pub const Source = base_blade_pack.Source;
    pub const BladeLook = blade_room.Look;
    pub const looks = blade_room.looks;
    // per class its weapon's spec names (blade_pack.zig names); the wolf claws every arc
    pub const weapons = [_][]const u8{
        "hedgecutter", "bridgebreaker", "glowy", "moon",        "fallow",
        "dreck",       "shears",        "reach", "boulderhead", "wellchain",
    };
    comptime {
        std.debug.assert(weapons.len == base_blade_pack.weapons);
    }
    pub const claws: u8 = weapons.len;
    pub const shears: u8 = weapons.len - 4;
    pub const reach: u8 = weapons.len - 3;
    pub const boulderhead: u8 = weapons.len - 2;
    pub const wellchain: u8 = weapons.len - 1;
    comptime {
        std.debug.assert(std.mem.eql(u8, weapons[wellchain], "wellchain"));
        std.debug.assert(std.mem.eql(u8, weapons[boulderhead], "boulderhead"));
        std.debug.assert(std.mem.eql(u8, weapons[reach], "reach"));
        std.debug.assert(std.mem.eql(u8, weapons[shears], "shears"));
    }
    const Blocks = std.enums.EnumArray(SheetStrip.Arc, Source);
    const classes = blk: {
        @setEvalBranchQuota(100_000);
        var out: [weapons.len + 1]Blocks = undefined;
        for (weapons, 0..) |weapon, i| out[i] = blocks_of(weapon);
        out[weapons.len] = .initFill(base_blade_pack.source("claws/swing"));
        break :blk out;
    };
    // Glowy thrown: twelve turns of the blade about its middle, four a facing
    pub const thrown = blk: {
        @setEvalBranchQuota(10_000);
        break :blk base_blade_pack.source("glowy/thrown");
    };
    // the same turns flown fast: the tip's path trails it
    pub const thrown_fast = blk: {
        @setEvalBranchQuota(10_000);
        break :blk base_blade_pack.source("glowy/thrown_fast");
    };
    pub const pounce = blk: {
        @setEvalBranchQuota(10_000);
        break :blk base_blade_pack.source("claws/pounce");
    };

    // a class never shows the branch arcs it has no move for: those point at its nearest arc
    const nearest = std.enums.EnumArray(SheetStrip.Arc, SheetStrip.Arc).init(.{
        .swing = .swing,
        .back = .swing,
        .chop = .swing,
        .thrust = .swing,
        .sweep = .swing,
        .stab = .thrust,
        .back_cut = .back,
        .turn = .sweep,
        .long_lunge = .thrust,
        .cleave = .chop,
        .broad_sweep = .sweep,
        .reap = .sweep,
        .back_reap = .back,
        .hook = .chop,
        .dash = .thrust,
        .spin = .sweep,
        .shiv = .stab,
        .shiv_low = .stab,
        .rip_back = .back,
        .twist = .thrust,
        .drag = .sweep,
        .plunge = .shiv,
        .clinch = .twist,
        .hamstring = .shiv_low,
        .shiv_rise = .shiv_low,
        .shiv_run = .shiv,
        .shove_stab = .twist,
        .wellchain_lash = .swing,
        .wellchain_back = .back,
        .wellchain_whirl = .sweep,
        .wellchain_cast = .thrust,
        .wellchain_slam = .chop,
        .shears_cross = .swing,
        .shears_back = .back,
        .shears_snap = .stab,
        .shears_shear = .sweep,
        .shears_run = .thrust,
        .boulderhead_swing = .swing,
        .boulderhead_back = .back,
        .boulderhead_slam = .chop,
        .boulderhead_spin = .sweep,
        .boulderhead_drop = .chop,
        .reach_jab = .thrust,
        .reach_thrust = .stab,
        .reach_level = .thrust,
        .reach_hook = .chop,
        .reach_rake = .sweep,
        .glowy_throw = .thrust,
        .glowy_catch = .thrust,
    });

    fn blocks_of(comptime weapon: []const u8) Blocks {
        var out = Blocks.initFill(base_blade_pack.source(weapon ++ "/swing"));
        for (std.enums.values(SheetStrip.Arc)) |a| {
            const name = weapon ++ "/" ++ @tagName(a);
            const own = base_blade_pack.has(name);
            out.set(a, if (own) base_blade_pack.source(name) else out.get(nearest.get(a)));
        }
        return out;
    }

    /// the wolf's claws
    pub const claws_class = weapons.len;

    pub fn block(class: u8, arc: SheetStrip.Arc) Source {
        return classes[class].get(arc);
    }

    // Shears' off hand: its own blade per arc (shears/<arc>_off), none where it holds no cut
    const off_blocks = blk: {
        @setEvalBranchQuota(20_000);
        var out = std.enums.EnumArray(SheetStrip.Arc, ?Source).initFill(null);
        for (std.enums.values(SheetStrip.Arc)) |a| {
            const name = "shears/" ++ @tagName(a) ++ "_off";
            if (base_blade_pack.has(name)) out.set(a, base_blade_pack.source(name));
        }
        break :blk out;
    };

    pub fn off_hand(arc: SheetStrip.Arc) ?Source {
        return off_blocks.get(arc);
    }

    test "Shears' off hand: a blade on each of its arcs, none on any other" {
        for (std.enums.values(SheetStrip.Arc)) |a| {
            const shears_arc = std.mem.startsWith(u8, @tagName(a), "shears_");
            try std.testing.expectEqual(shears_arc, off_hand(a) != null);
        }
    }

    // a whirling move's turns (combat Spec.whirling): <weapon>/whirl, by phase as its arc's
    const whirls = blk: {
        @setEvalBranchQuota(20_000);
        var out: [weapons.len]?Source = undefined;
        for (weapons, &out) |weapon, *w| {
            const name = weapon ++ "/whirl";
            w.* = if (base_blade_pack.has(name)) base_blade_pack.source(name) else null;
        }
        break :blk out;
    };

    pub fn whirl(class: u8) ?Source {
        if (class >= whirls.len) return null;
        return whirls[class];
    }

    // a move's own crescent redraws the slash and contact frames
    pub const smeared_phases = [2]u32{ 1, 2 };
    const Sets = std.enums.EnumArray(SheetStrip.Smear, ?Source);
    const sets = blk: {
        @setEvalBranchQuota(100_000);
        var out: [weapons.len]Sets = undefined;
        for (weapons, &out) |weapon, *set| {
            set.* = .initFill(null);
            for (std.enums.values(SheetStrip.Smear)) |m| {
                const name = weapon ++ "/smear_" ++ @tagName(m);
                if (base_blade_pack.has(name)) set.set(m, base_blade_pack.source(name));
            }
        }
        break :blk out;
    };

    pub fn smeared(class: u8, smear: SheetStrip.Smear) ?Source {
        if (class >= sets.len) return null;
        return sets[class].get(smear);
    }

    pub const hit_frames = blade_room.hit_frames;
    pub const hit_cell_px = blade_room.hit_cell_px;

    /// a look's hit frame f (tool/art/blade/look.zig hit): its box and the box's offset in the
    /// hit cell
    pub fn hit(weapon: u4, blade_look: BladeLook, frame_index: usize) Shown {
        return shown(base_blade_pack.hit(weapon, blade_look, frame_index));
    }

    fn shown(box: base_blade_pack.Frame) Shown {
        return .{
            .cell = cell.glowing(cell.at(box.tx, box.ty)),
            .w = box.w,
            .h = box.h,
            .at = .{
                @as(u32, box.cell_tx) * layout.tile_px,
                @as(u32, box.cell_ty) * layout.tile_px,
            },
        };
    }

    /// a frame as drawn: its packed box (cell bits, size in tiles), the box's px offset in
    /// the right facing blade cell and the blade's tip there (a hit has none: 0, 0)
    pub const Shown = struct { cell: u32, w: u8, h: u8, at: [2]u32, tip: [2]u32 = .{ 0, 0 } };

    // the blade a phase shows: the block's, or on the slash and contact the move's own
    // smear's; null where nothing is inked
    pub fn frame(
        block_source: Source,
        own: ?Source,
        blade_look: BladeLook,
        dir: SheetStrip.Dir,
        phase: u32,
    ) ?Shown {
        const facing: usize = switch (dir) {
            .right, .left => 0,
            .down => 1,
            .up => 2,
        };

        var source = block_source;
        var frame_index = phase;
        if (own) |smear_source| {
            const smeared_phase = phase >= smeared_phases[0] and phase <= smeared_phases[1];
            if (smeared_phase) {
                source = smear_source;
                frame_index = phase - smeared_phases[0];
            }
        }

        const box = base_blade_pack.frame(source, blade_look, facing, frame_index);
        if (box.w == 0) return null;
        var drawn = shown(box);
        drawn.tip = .{ box.tip_x, box.tip_y };
        return drawn;
    }
};

// right and left past the 16 px cell (the hands reach 1 px over): wide 3 strips on row 1, the
// left 12 tiles after the right
fn sideways(strips: SheetStrip.Strips, tx: u8) SheetStrip.Strips {
    var out = strips;
    const frames = strips.get(.right).frames;
    out.set(.right, .{ .tx = tx, .ty = 1, .frames = frames, .w = 3 });
    out.set(.left, .{ .tx = tx + 12, .ty = 1, .frames = frames, .w = 3 });
    return out;
}

fn carrying(tx: u8, frames: u8) SheetStrip.Strips {
    const facing = 10;
    return .init(.{
        .down = .{ .tx = tx, .ty = 15, .frames = frames },
        .up = .{ .tx = tx + facing, .ty = 15, .frames = frames },
        .right = .{ .tx = tx + 2 * facing, .ty = 15, .frames = frames },
        .left = .{ .tx = tx + 3 * facing, .ty = 15, .frames = frames },
    });
}

test "every arc has drawn bodies and blades for every facing and weapon" {
    for (std.enums.values(SheetStrip.Arc)) |a| {
        for (std.enums.values(SheetStrip.Dir)) |d| {
            const s = arcs.get(a).get(d);
            for (0..s.frames) |f| {
                try std.testing.expect(base_sheet.block_drawn(s.tx + f * s.w, s.ty, s.w, 2));
            }
        }
        for (0..3) |w| for (0..sword.looks) |blade_look| for (std.enums.values(
            SheetStrip.Dir,
        )) |d| {
            for (0..sword.frames) |f| {
                const b = sword.block(@intCast(w), a);
                // Glowy's throw leaves the hand bare once the blade is gone
                const bare = a == .glowy_throw and f > 0;
                const shown = sword.frame(b, null, @intCast(blade_look), d, @intCast(f)) orelse
                    if (bare) continue else return error.NoBlade;
                const c: layout.Cell = @bitCast(shown.cell);
                try std.testing.expect(base_sheet.block_drawn(c.tx, c.ty, shown.w, shown.h));
            }
        };
    }
}

test "the wolf's claw blocks: marks on strike, contact and fade, clear on wind up and recover" {
    const claws = [_]sword.Source{ sword.block(sword.claws_class, .swing), sword.pounce };
    for (claws) |b| for (std.enums.values(SheetStrip.Dir)) |d| {
        for (0..sword.frames) |f| {
            const drawn = sword.frame(b, null, 0, d, @intCast(f)) != null;
            try std.testing.expectEqual(f > 0 and f < sword.frames - 1, drawn);
        }
    };
}
