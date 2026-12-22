//! the cells of the vampire's other four weapon sets (agent/workfiles/art/vampire/sheet.txt)

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const base_sheet = @import("../../base/sheet.zig");

// one strip a move, its frames in play order, 48 px cells as the bite's; standing is the look's
// idle; the marks are px in the cell per facing (down, up, right; left mirrors right) and frame:
// hands the right one then the left, faces the eyes' height at the nose, necks under the head;
// facing up a face, and in a closed coat a hand, is behind him (agent/workfiles/blender/vampire/
// game.py's marks: px raster vamp_<move>_<facing> cell 48 48, less 24, 8)
const cell_tiles = 3;
pub const cell_px = cell_tiles * layout.tile_px;

fn at(frames: u8, places: [3][2]u8) SheetStrip.Strips {
    const template: SheetStrip =
        .{ .tx = 0, .ty = 0, .frames = frames, .w = cell_tiles, .h = cell_tiles };
    return SheetStrip.facings(template, places);
}

fn banded(frames: u8, tx: u8) SheetStrip.Strips {
    return at(frames, .{ .{ tx, 126 }, .{ tx, 129 }, .{ tx, 132 } });
}

// Batcall
pub const bats = struct {
    // the wrist cocked, the flick, its follow, ready
    pub const flick = banded(4, 0);
    pub const flick_hands = [3][4][2][2]u8{
        // down
        .{
            .{ .{ 16, 32 }, .{ 29, 43 } }, .{ .{ 15, 40 }, .{ 30, 42 } },
            .{ .{ 13, 37 }, .{ 30, 42 } }, .{ .{ 21, 41 }, .{ 28, 43 } },
        },
        // up
        .{
            .{ .{ 33, 32 }, .{ 20, 42 } }, .{ .{ 34, 33 }, .{ 20, 43 } },
            .{ .{ 35, 36 }, .{ 19, 43 } }, .{ .{ 28, 39 }, .{ 20, 40 } },
        },
        // right
        .{
            .{ .{ 27, 36 }, .{ 26, 42 } }, .{ .{ 33, 37 }, .{ 22, 41 } },
            .{ .{ 32, 37 }, .{ 22, 41 } }, .{ .{ 30, 41 }, .{ 29, 40 } },
        },
    };

    // the gather, the deep gather, the throw, thrown wide (held), the settle, ready
    pub const cloud = banded(6, 12);

    // the ward and the rush its hold ends in: hunched, the coat lifted, lifted higher (these
    // two in turn while it lasts), crouched at full, burst into bats, reformed, the settle (the
    // ward ends on it too)
    pub const ward = banded(7, 30);
};

// Veinleash
pub const vein = struct {
    // the hand cocked back, the crack ahead, the low follow, ready
    pub const lash = banded(4, 51);
    pub const lash_hands = [3][4][2][2]u8{
        // down
        .{
            .{ .{ 16, 32 }, .{ 29, 42 } }, .{ .{ 15, 41 }, .{ 30, 41 } },
            .{ .{ 15, 42 }, .{ 30, 41 } }, .{ .{ 21, 41 }, .{ 28, 43 } },
        },
        // up
        .{
            .{ .{ 33, 33 }, .{ 19, 41 } }, .{ .{ 34, 34 }, .{ 20, 44 } },
            .{ .{ 33, 41 }, .{ 20, 44 } }, .{ .{ 28, 39 }, .{ 20, 40 } },
        },
        // right
        .{
            .{ .{ 25, 40 }, .{ 26, 40 } }, .{ .{ 33, 40 }, .{ 21, 40 } },
            .{ .{ 28, 45 }, .{ 21, 40 } }, .{ .{ 30, 41 }, .{ 29, 40 } },
        },
    };

    // the heavy on a light mob: ready, the grip on the vein, hauled up, the fist raised, slammed
    // down, the settle
    pub const haul = banded(6, 63);
    pub const haul_hands = [3][6][2][2]u8{
        // down
        .{
            .{ .{ 21, 41 }, .{ 28, 43 } }, .{ .{ 15, 41 }, .{ 30, 41 } },
            .{ .{ 14, 31 }, .{ 30, 42 } }, .{ .{ 16, 29 }, .{ 29, 42 } },
            .{ .{ 23, 46 }, .{ 30, 40 } }, .{ .{ 14, 34 }, .{ 35, 34 } },
        },
        // up
        .{
            .{ .{ 28, 39 }, .{ 20, 40 } }, .{ .{ 34, 34 }, .{ 20, 44 } },
            .{ .{ 34, 32 }, .{ 19, 42 } }, .{ .{ 32, 29 }, .{ 19, 43 } },
            .{ .{ 35, 38 }, .{ 20, 44 } }, .{ .{ 35, 34 }, .{ 14, 34 } },
        },
        // right
        .{
            .{ .{ 30, 41 }, .{ 29, 40 } }, .{ .{ 33, 40 }, .{ 21, 40 } },
            .{ .{ 18, 29 }, .{ 25, 41 } }, .{ .{ 25, 28 }, .{ 23, 41 } },
            .{ .{ 27, 46 }, .{ 21, 39 } }, .{ .{ 25, 37 }, .{ 25, 32 } },
        },
    };

    // the heavy on a heavy mob: the grip, the heave, the harder heave, slipped, braced, the rip,
    // staggered, ready
    pub const tear = banded(8, 81);
    pub const tear_hands = [3][8][2][2]u8{
        // down
        .{
            .{ .{ 23, 41 }, .{ 25, 41 } }, .{ .{ 17, 36 }, .{ 31, 36 } },
            .{ .{ 17, 36 }, .{ 31, 36 } }, .{ .{ 19, 44 }, .{ 29, 44 } },
            .{ .{ 17, 36 }, .{ 31, 36 } }, .{ .{ 15, 32 }, .{ 33, 32 } },
            .{ .{ 14, 39 }, .{ 34, 39 } }, .{ .{ 21, 41 }, .{ 28, 43 } },
        },
        // up
        .{
            .{ .{ 33, 32 }, .{ 15, 32 } }, .{ .{ 33, 34 }, .{ 15, 34 } },
            .{ .{ 32, 36 }, .{ 16, 36 } }, .{ .{ 33, 34 }, .{ 15, 34 } },
            .{ .{ 32, 38 }, .{ 16, 38 } }, .{ .{ 32, 35 }, .{ 16, 35 } },
            .{ .{ 34, 38 }, .{ 14, 38 } }, .{ .{ 28, 39 }, .{ 20, 40 } },
        },
        // right
        .{
            .{ .{ 32, 36 }, .{ 32, 34 } }, .{ .{ 26, 36 }, .{ 26, 34 } },
            .{ .{ 25, 36 }, .{ 25, 34 } }, .{ .{ 34, 39 }, .{ 34, 38 } },
            .{ .{ 24, 36 }, .{ 24, 34 } }, .{ .{ 15, 33 }, .{ 16, 33 } },
            .{ .{ 29, 39 }, .{ 29, 38 } }, .{ .{ 30, 41 }, .{ 29, 40 } },
        },
    };
    pub const tear_faces = [3][8][2]u8{
        // down
        .{
            .{ 24, 32 }, .{ 24, 30 }, .{ 24, 31 }, .{ 24, 34 }, .{ 24, 31 },
            .{ 24, 30 }, .{ 24, 30 }, .{ 24, 32 },
        },
        // up
        .{
            .{ 24, 30 }, .{ 24, 31 }, .{ 24, 31 }, .{ 24, 31 }, .{ 24, 33 },
            .{ 24, 32 }, .{ 24, 30 }, .{ 24, 30 },
        },
        // right
        .{
            .{ 29, 31 }, .{ 23, 31 }, .{ 22, 31 }, .{ 31, 33 }, .{ 20, 32 },
            .{ 19, 31 }, .{ 25, 30 }, .{ 29, 31 },
        },
    };

    // ready, the lasso and its other half turn (in turn while held), the sweep, the follow
    pub const reel = banded(5, 105);
    pub const reel_hands = [3][5][2][2]u8{
        // down
        .{
            .{ .{ 21, 41 }, .{ 28, 43 } }, .{ .{ 16, 30 }, .{ 29, 42 } },
            .{ .{ 14, 32 }, .{ 29, 42 } }, .{ .{ 13, 37 }, .{ 29, 42 } },
            .{ .{ 15, 41 }, .{ 29, 42 } },
        },
        // up
        .{
            .{ .{ 28, 39 }, .{ 20, 40 } }, .{ .{ 32, 29 }, .{ 19, 43 } },
            .{ .{ 34, 32 }, .{ 19, 43 } }, .{ .{ 35, 36 }, .{ 19, 43 } },
            .{ .{ 33, 41 }, .{ 20, 44 } },
        },
        // right
        .{
            .{ .{ 30, 41 }, .{ 29, 40 } }, .{ .{ 25, 28 }, .{ 23, 41 } },
            .{ .{ 26, 30 }, .{ 23, 41 } }, .{ .{ 32, 38 }, .{ 21, 41 } },
            .{ .{ 33, 39 }, .{ 21, 41 } },
        },
    };
};

// Shadow
pub const shadow = struct {
    // the beckon, the point (held), ready
    pub const jaws = banded(3, 120);

    // hunched, knelt with the palm on the ground (held), ready
    pub const jaws_hold = banded(3, 129);
    pub const jaws_hold_hands = [3][3][2][2]u8{
        // down
        .{
            .{ .{ 21, 42 }, .{ 28, 42 } }, .{ .{ 17, 46 }, .{ 30, 44 } },
            .{ .{ 21, 41 }, .{ 28, 43 } },
        },
        // up
        .{
            .{ .{ 28, 39 }, .{ 21, 39 } }, .{ .{ 33, 42 }, .{ 20, 45 } },
            .{ .{ 28, 39 }, .{ 20, 40 } },
        },
        // right
        .{
            .{ .{ 30, 42 }, .{ 30, 40 } }, .{ .{ 29, 46 }, .{ 24, 42 } },
            .{ .{ 30, 41 }, .{ 29, 40 } },
        },
    };

    // the ladder and the abyss, the coat off him from 1 to 11 (it is the wings view draws from the
    // neck): 0 the grip on the coat, 1 flung open (again as the coat is tossed), 2 lashed back,
    // 3 the crack, 4 risen with the arms spread, 5 held, 6 the gather, 7 the deep gather (held
    // while charging), 8 drawn back, 9 the beat, 10 its follow, 11 settling; the coat on again: 12
    // swung out behind, 13 swaying past, 14 the collar set, 15 the tug, 16 straightening; the rise
    // out of the abyss: 17 settling, 18 standing up
    pub const wings = at(19, .{ .{ 40, 99 }, .{ 40, 102 }, .{ 40, 123 } });
    pub const wings_hands = [3][19][2][2]u8{
        // down
        .{
            .{ .{ 21, 36 }, .{ 27, 36 } }, .{ .{ 16, 41 }, .{ 32, 41 } },
            .{ .{ 19, 35 }, .{ 29, 35 } }, .{ .{ 17, 40 }, .{ 31, 40 } },
            .{ .{ 15, 37 }, .{ 33, 37 } }, .{ .{ 17, 42 }, .{ 31, 42 } },
            .{ .{ 17, 42 }, .{ 31, 42 } }, .{ .{ 17, 42 }, .{ 31, 42 } },
            .{ .{ 17, 41 }, .{ 31, 41 } }, .{ .{ 17, 44 }, .{ 31, 44 } },
            .{ .{ 20, 44 }, .{ 28, 44 } }, .{ .{ 16, 41 }, .{ 32, 41 } },
            .{ .{ 18, 41 }, .{ 30, 41 } }, .{ .{ 19, 43 }, .{ 29, 43 } },
            .{ .{ 16, 32 }, .{ 29, 43 } }, .{ .{ 16, 34 }, .{ 28, 43 } },
            .{ .{ 20, 41 }, .{ 28, 43 } }, .{ .{ 14, 34 }, .{ 35, 34 } },
            .{ .{ 15, 40 }, .{ 33, 40 } },
        },
        // up
        .{
            .{ .{ 27, 34 }, .{ 21, 34 } }, .{ .{ 32, 41 }, .{ 16, 41 } },
            .{ .{ 29, 38 }, .{ 19, 38 } }, .{ .{ 32, 42 }, .{ 17, 42 } },
            .{ .{ 33, 38 }, .{ 15, 38 } }, .{ .{ 31, 41 }, .{ 17, 41 } },
            .{ .{ 31, 42 }, .{ 17, 42 } }, .{ .{ 30, 42 }, .{ 18, 42 } },
            .{ .{ 31, 42 }, .{ 17, 42 } }, .{ .{ 32, 41 }, .{ 16, 41 } },
            .{ .{ 28, 41 }, .{ 20, 41 } }, .{ .{ 32, 39 }, .{ 16, 39 } },
            .{ .{ 30, 42 }, .{ 18, 42 } }, .{ .{ 29, 43 }, .{ 19, 43 } },
            .{ .{ 32, 32 }, .{ 20, 43 } }, .{ .{ 32, 33 }, .{ 20, 43 } },
            .{ .{ 28, 39 }, .{ 20, 43 } }, .{ .{ 35, 34 }, .{ 14, 34 } },
            .{ .{ 33, 40 }, .{ 15, 40 } },
        },
        // right
        .{
            .{ .{ 28, 36 }, .{ 28, 34 } }, .{ .{ 22, 43 }, .{ 22, 39 } },
            .{ .{ 19, 38 }, .{ 19, 35 } }, .{ .{ 21, 43 }, .{ 21, 39 } },
            .{ .{ 25, 39 }, .{ 25, 33 } }, .{ .{ 25, 43 }, .{ 25, 40 } },
            .{ .{ 25, 43 }, .{ 25, 39 } }, .{ .{ 26, 43 }, .{ 26, 40 } },
            .{ .{ 22, 44 }, .{ 22, 40 } }, .{ .{ 31, 43 }, .{ 31, 41 } },
            .{ .{ 28, 44 }, .{ 28, 42 } }, .{ .{ 27, 42 }, .{ 27, 38 } },
            .{ .{ 21, 43 }, .{ 21, 40 } }, .{ .{ 24, 44 }, .{ 24, 42 } },
            .{ .{ 27, 34 }, .{ 24, 42 } }, .{ .{ 29, 36 }, .{ 24, 42 } },
            .{ .{ 29, 41 }, .{ 24, 42 } }, .{ .{ 25, 37 }, .{ 25, 32 } },
            .{ .{ 25, 42 }, .{ 25, 38 } },
        },
    };
    pub const wings_necks = [3][19][2]u8{
        // down
        .{
            .{ 24, 35 }, .{ 24, 35 }, .{ 24, 36 }, .{ 24, 34 }, .{ 24, 34 },
            .{ 24, 35 }, .{ 24, 37 }, .{ 24, 37 }, .{ 24, 35 }, .{ 24, 36 },
            .{ 24, 36 }, .{ 24, 35 }, .{ 24, 35 }, .{ 24, 35 }, .{ 24, 35 },
            .{ 24, 35 }, .{ 24, 35 }, .{ 24, 34 }, .{ 24, 34 },
        },
        // up
        .{
            .{ 24, 35 }, .{ 24, 35 }, .{ 24, 35 }, .{ 24, 35 }, .{ 24, 34 },
            .{ 24, 35 }, .{ 24, 36 }, .{ 24, 36 }, .{ 24, 36 }, .{ 24, 35 },
            .{ 24, 35 }, .{ 24, 34 }, .{ 24, 35 }, .{ 24, 35 }, .{ 24, 35 },
            .{ 24, 35 }, .{ 24, 35 }, .{ 24, 34 }, .{ 24, 34 },
        },
        // right
        .{
            .{ 24, 35 }, .{ 23, 35 }, .{ 26, 36 }, .{ 22, 35 }, .{ 23, 34 },
            .{ 24, 35 }, .{ 26, 36 }, .{ 26, 37 }, .{ 23, 35 }, .{ 26, 36 },
            .{ 26, 36 }, .{ 25, 35 }, .{ 24, 35 }, .{ 25, 35 }, .{ 24, 35 },
            .{ 24, 35 }, .{ 24, 35 }, .{ 24, 34 }, .{ 24, 34 },
        },
    };
};

// Bloodslash
pub const bloodslash = struct {
    // the hand raised, the cut, drawn back (the cut and this in turn), hurled ahead, ready; the
    // forge: raised, ready while it grows, hurled, ready
    pub const sword = banded(5, 138);
    pub const sword_hands = [3][5][2][2]u8{
        // down
        .{
            .{ .{ 16, 29 }, .{ 29, 43 } }, .{ .{ 15, 41 }, .{ 29, 42 } },
            .{ .{ 16, 33 }, .{ 28, 43 } }, .{ .{ 15, 41 }, .{ 29, 41 } },
            .{ .{ 21, 41 }, .{ 28, 43 } },
        },
        // up
        .{
            .{ .{ 32, 30 }, .{ 19, 43 } }, .{ .{ 33, 40 }, .{ 20, 44 } },
            .{ .{ 33, 32 }, .{ 20, 43 } }, .{ .{ 33, 33 }, .{ 20, 44 } },
            .{ .{ 28, 39 }, .{ 20, 40 } },
        },
        // right
        .{
            .{ .{ 24, 28 }, .{ 24, 41 } }, .{ .{ 29, 44 }, .{ 21, 41 } },
            .{ .{ 31, 34 }, .{ 24, 42 } }, .{ .{ 33, 39 }, .{ 21, 41 } },
            .{ .{ 30, 41 }, .{ 29, 40 } },
        },
    };

    // the arms spread, pushed out; the hold: spread and the billow in turn, the flare as the
    // blades fly, ready
    pub const whirl = banded(5, 153);
    pub const whirl_hands = [3][5][2][2]u8{
        // down
        .{
            .{ .{ 13, 34 }, .{ 35, 34 } }, .{ .{ 15, 41 }, .{ 33, 41 } },
            .{ .{ 14, 28 }, .{ 34, 28 } }, .{ .{ 14, 31 }, .{ 34, 31 } },
            .{ .{ 21, 41 }, .{ 28, 43 } },
        },
        // up
        .{
            .{ .{ 35, 34 }, .{ 13, 34 } }, .{ .{ 33, 33 }, .{ 15, 33 } },
            .{ .{ 34, 28 }, .{ 14, 28 } }, .{ .{ 34, 31 }, .{ 14, 31 } },
            .{ .{ 28, 39 }, .{ 20, 40 } },
        },
        // right
        .{
            .{ .{ 31, 36 }, .{ 31, 33 } }, .{ .{ 33, 39 }, .{ 33, 38 } },
            .{ .{ 23, 31 }, .{ 23, 26 } }, .{ .{ 24, 34 }, .{ 24, 28 } },
            .{ .{ 30, 41 }, .{ 29, 40 } },
        },
    };
};

const all = [_]SheetStrip.Strips{
    bats.flick,
    bats.cloud,
    bats.ward,
    vein.lash,
    vein.haul,
    vein.tear,
    vein.reel,
    shadow.jaws,
    shadow.jaws_hold,
    shadow.wings,
    bloodslash.sword,
    bloodslash.whirl,
};
const drawn_facings = [_]SheetStrip.Dir{ .down, .up, .right };

test "no strip shares a tile with another, left mirrors right" {
    var rects: [all.len * drawn_facings.len][4]usize = undefined;
    var count: usize = 0;
    for (all) |group| {
        for (drawn_facings) |facing| {
            const s = group.get(facing);
            rects[count] = .{ s.tx, s.ty, s.tx + s.frames * @as(usize, s.w), s.ty + s.h };
            count += 1;
        }
        const left = group.get(.left);
        try std.testing.expect(left.flip and left.tx == group.get(.right).tx);
    }
    for (rects, 0..) |a, i| for (rects[i + 1 ..]) |b| {
        const apart = a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1];
        try std.testing.expect(apart);
    };
}

test "every hand, face and neck mark lies in its cell" {
    inline for (.{ bats, vein, shadow, bloodslash }) |set| {
        inline for (comptime std.meta.declarations(set)) |name| {
            const marks = @field(set, name);
            if (@TypeOf(marks) == SheetStrip.Strips) continue;
            const flat: []const [2]u8 = @ptrCast(&marks);
            for (flat) |mark| try std.testing.expect(mark[0] < cell_px and mark[1] < cell_px);
        }
    }
}

fn pink_px(s: SheetStrip, frame: usize) usize {
    var count: usize = 0;
    const left = (s.tx + frame * s.w) * layout.tile_px;
    const top = @as(usize, s.ty) * layout.tile_px;
    for (0..cell_px) |y| for (0..cell_px) |x| {
        const color = base_sheet.pixel(left + x, top + y);
        count += @intFromBool(color == @backingInt(palette.Color.pink));
    };
    return count;
}

test "every frame facing down has its two pink eyes, sideways one, from behind none" {
    for (all) |group| for (drawn_facings, [_]usize{ 2, 0, 1 }) |facing, eyes| {
        const s = group.get(facing);
        for (0..s.frames) |frame| try std.testing.expectEqual(eyes, pink_px(s, frame));
    };
}
