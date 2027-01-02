//! every shape the Shard can hold: its strips, the ticks its blows land on, the heavy it plays

const std = @import("std");
const form_pack = @import("form_pack");
const alien_pack = @import("../../../../art/form/alien/pack.zig");
const alien_shard_numbers = @import("../../../../art/form/alien/shard_numbers.zig");

pub const Strip = alien_shard_numbers.Strip;

/// named by the mob it is learnt from (system/weapon/Shard/lessons.zig)
pub const Shape = enum {
    crab,
    grazer,
    ogre,
    cobra,
    collie,
    banger,
    tripod,
    kite,
    pigeonhole,
    suit,
    demon,
    butcher,
    sackman,
    lumberjack,
    cowboy,
    gunslinger,
    wolf,
    vulture,
    cursed,
    skeleton,
    berserker,
    headless,
    beekeeper,
    mecha,
    hellhound,
    hag,
    imp,
};

/// what a deed does besides its blows; `own`: the shape's file under system/weapon/Shard/ runs it
pub const Act = enum { strikes, rolls, mows, own };

const most_blows = 4;
const Lands = alien_shard_numbers.Blows(most_blows);

/// a strip he plays and when it strikes
pub const Deed = struct {
    strip: Strip,
    act: Act = .strikes,
    /// by the side he looks
    lands: [form_pack.facings]Lands,
    /// the strip stands still for `waits` ticks at tick `waits_at`: what flies has to come home
    waits_at: u16 = 0,
    waits: u16 = 0,
    /// what one blow takes at the first level
    harm: u16,
    /// the strips its file goes through as the fight has it (`Carried.part`), the first is `strip`
    parts: []const Deed = &.{},
    /// with parts: so long at most, its file ends it sooner
    lasts: u16 = 0,

    pub fn ticks(self: *const Deed, facing: form_pack.Facing) u16 {
        if (self.parts.len > 0) return self.lasts + comes_to_rest;
        return self.strip.long(facing) + self.waits;
    }

    /// the strip's tick `since` ticks after the deed began
    pub fn at(self: *const Deed, since: u32) u32 {
        if (since < self.waits_at or self.waits == 0) return since;
        return @max(self.waits_at, since -| self.waits);
    }

    pub fn blows(self: *const Deed, facing: form_pack.Facing) []const u16 {
        const own = &self.lands[@backingInt(facing)];
        return own.at[0..own.count];
    }

    /// the blow that is out at tick `since`
    pub fn blow(self: *const Deed, since: u32, facing: form_pack.Facing) ?Blow {
        for (self.blows(facing), 0..) |lands, nth| {
            if (since >= lands and since < lands + out_ticks) {
                return .{ .nth = nth, .begins = since == lands };
            }
        }
        return null;
    }

    /// from here on he may act again, null: after its last blow
    pub fn free_from(self: *const Deed) ?u16 {
        return if (self.parts.len > 0) self.lasts else null;
    }

    pub fn last_blow(self: *const Deed, facing: form_pack.Facing) u16 {
        const all = self.blows(facing);
        return if (all.len == 0) self.strip.long(facing) / 2 else all[all.len - 1];
    }
};
/// ticks he stands after a deed of parts is over
pub const comes_to_rest = 8;
pub const Blow = struct { nth: usize, begins: bool };
pub const out_ticks = 4;

pub const Row = struct {
    /// pressed again, the next of them
    lights: []const Deed,
    /// in place of the first light as a small foe stands in reach
    grabs: ?*const Deed = null,
    heavy: *const Deed,
    /// heavy while it is out of his hand, null: his own hew
    again: ?*const Deed = null,
    /// it hangs in his hand as he stands, walks, runs, is struck
    held: *const Strip,
    /// what is left in his hand while it is out, null: nothing
    left: ?*const Strip = null,
    /// held up in the call
    up: ?*const Strip,
    /// as it strikes behind him, at the last level alone, null: his own blade never does
    behind: ?*const Strip = null,
    /// it has grown out of his back: it hangs there, his own tail is not shown
    grown: bool = false,
};

fn deed(comptime sheet: alien_pack.Sheet, comptime name: []const u8, harm: u16) Deed {
    var lands: [form_pack.facings]Lands = undefined;
    for (&lands, 0..) |*own, facing| {
        own.* = alien_shard_numbers.blows(sheet, name, most_blows, @fromBackingInt(facing));
    }
    return .{
        .strip = alien_shard_numbers.strip(sheet, name),
        .lands = lands,
        .harm = harm,
    };
}

/// with nothing learnt: his own blade, three cuts and a hew
pub const plain: Row = .{
    .lights = &.{
        deed(.shard, "light1", 10), deed(.shard, "light2", 10), deed(.shard, "light3", 12),
    },
    .heavy = &hew,
    .held = &alien_shard_numbers.strip(.shard, "hold_home"),
    .up = null,
};
const hew = deed(.shard, "heavy", 26);

const light_harm = 14;

fn light(comptime sheet: alien_pack.Sheet, comptime name: []const u8) Deed {
    return deed(sheet, "light_" ++ name, light_harm);
}

// a heavy of several strips that its own file leads
fn open(comptime parts: []const Deed, lasts: u16) Deed {
    var own = parts[0];
    own.act = .own;
    own.parts = parts;
    own.lasts = lasts;
    return own;
}

// shortcut: no heavy of its own yet, it plays the plain hew, until its file stands (the next part)
fn lights_only(comptime sheet: alien_pack.Sheet, comptime name: []const u8) Row {
    return row_of(sheet, name, &.{light(sheet, name)}, &hew);
}

fn row_of(
    comptime sheet: alien_pack.Sheet,
    comptime name: []const u8,
    comptime lights: []const Deed,
    comptime heavy: *const Deed,
) Row {
    return .{
        .lights = lights,
        .heavy = heavy,
        .held = &alien_shard_numbers.strip(sheet, "hold_" ++ name),
        .behind = &alien_shard_numbers.strip(sheet, "tail_" ++ name),
        .up = if (alien_shard_numbers.has(sheet, "up_" ++ name))
            &alien_shard_numbers.strip(sheet, "up_" ++ name)
        else
            null,
    };
}

/// ticks the shell rolls at most before it has to open
pub const roll_ticks = 84;
const crab_rolls: Deed = blk: {
    var own = deed(.shardshape, "heavy_crab", 14);
    own.act = .rolls;
    own.waits_at = own.lands[0].at[0];
    own.waits = roll_ticks;
    break :blk own;
};
const grazer_mows: Deed = blk: {
    var own = deed(.shardshape, "heavy_grazer", 24);
    own.act = .mows;
    break :blk own;
};
// the wheel set down, on the spot over and over, off ahead
const cowboy_burns = open(&.{
    deed(.shardshape2, "heavy_cowboy", 0),
    deed(.shardshape2, "spin_cowboy", 0),
    deed(.shardshape2, "go_cowboy", 24),
}, 320);
const crab_grabs = deed(.shardshape, "grab_crab", 9);

const rows = std.EnumArray(Shape, Row).init(.{
    .crab = blk: {
        var own = row_of(.shardshape, "crab", &.{light(.shardshape, "crab")}, &crab_rolls);
        own.grabs = &crab_grabs;
        break :blk own;
    },
    // it snips twice
    .grazer = row_of(
        .shardshape,
        "grazer",
        &.{deed(.shardshape, "light_grazer", 8)},
        &grazer_mows,
    ),
    .ogre = lights_only(.shardshape, "ogre"),
    .cobra = lights_only(.shardshape, "cobra"),
    // the hound runs out of his hand and bites: system/weapon/Shard/Hound.zig
    .collie = lights_only(.shardshape, "collie"),
    .banger = lights_only(.shardshape, "banger"),
    .tripod = lights_only(.shardshape, "tripod"),
    .kite = lights_only(.shardshape, "kite"),
    .pigeonhole = lights_only(.shardshape, "pigeonhole"),
    .suit = lights_only(.shardshape, "suit"),
    .demon = row_of(.shardshape, "demon", &.{
        deed(.shardshape, "light_demon", 10),
        deed(.shardshape, "light_demon2", 11),
        deed(.shardshape, "light_demon3", 12),
    }, &hew),
    .butcher = lights_only(.shardshape2, "butcher"),
    .sackman = lights_only(.shardshape2, "sackman"),
    .lumberjack = lights_only(.shardshape2, "lumberjack"),
    .cowboy = row_of(
        .shardshape2,
        "cowboy",
        &.{light(.shardshape2, "cowboy")},
        &cowboy_burns,
    ),
    .gunslinger = lights_only(.shardshape2, "gunslinger"),
    .wolf = lights_only(.shardshape2, "wolf"),
    .vulture = lights_only(.shardshape2, "vulture"),
    .cursed = lights_only(.shardshape2, "cursed"),
    .skeleton = lights_only(.shardshape3, "skeleton"),
    .berserker = lights_only(.shardshape3, "berserker"),
    .headless = lights_only(.shardshape3, "headless"),
    .beekeeper = lights_only(.shardshape3, "beekeeper"),
    .mecha = lights_only(.shardshape3, "mecha"),
    // it bites, shakes him twice and lets go: four blows
    .hellhound = row_of(
        .shardshape3,
        "hellhound",
        &.{deed(.shardshape3, "light_hellhound", 5)},
        &hew,
    ),
    .hag = lights_only(.shardshape3, "hag"),
    .imp = blk: {
        var own = lights_only(.shardshape3, "imp");
        own.grown = true;
        break :blk own;
    },
});

/// px ahead of his feet and to each side of that line who is struck as the picture at `tick` lands
pub const Meets = struct { ahead: i32, side: i32 };

pub fn meets(own: *const Deed, level: u2, facing: form_pack.Facing, tick: u32) Meets {
    const pictures = own.strip.pictures(level, facing);
    const at = alien_pack.Tables.frame_at(pictures, own.at(tick));
    const numbers = own.strip.row(level, facing, at);
    if (numbers.reach > 0) return .{ .ahead = numbers.reach, .side = numbers.wide };
    // his own blade's sheet says none: as far as the blade goes
    const long: i32 = numbers.length / 10;
    return .{ .ahead = if (facing == .right) long + numbers.hand[0] else long, .side = 14 };
}

/// what he strikes with: null, his own
pub fn row(shape: ?Shape) *const Row {
    return rows.getPtrConst(shape orelse return &plain);
}

test "shard: every shape shows its light and strikes with it at every level, to every side" {
    const t = std.testing;
    for (std.enums.values(Shape)) |shape| {
        const own = row(shape);
        for (own.lights) |*blow| {
            // the collie's hound strikes by itself
            try t.expectEqual(shape == .collie, blow.blows(.right).len == 0);
            const facings = std.enums.values(form_pack.Facing);
            for (1..alien_pack.levels + 1) |worn| for (facings) |facing| {
                const level: u2 = @intCast(worn);
                errdefer std.debug.print("{t} level {d} {t}\n", .{ shape, worn, facing });
                const pictures = blow.strip.pictures(level, facing);
                try t.expect(pictures.count > 0);
                for (blow.blows(facing)) |lands| {
                    const at = alien_pack.Tables.frame_at(pictures, lands);
                    const frame = &alien_pack.Tables.frames[pictures.first + at];
                    try t.expect(frame.hit != 0);
                    const met = meets(blow, level, facing, lands);
                    try t.expect(met.ahead >= 24 and met.side > 0);
                }
            };
        }
    }
}
