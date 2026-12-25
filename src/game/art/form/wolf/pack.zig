//! the werewolf's bodies: the moves of every sheet of his, and what each of their frames shows

// assets/wolf/<sheet>_<level>.png is the source, written by agent/workfiles/art/wolf/game.py and
// tight.py: every picture once; <sheet>_<level>.txt says where each lies, then a line a frame;
// tool/derive/wolf_pack.zig puts the pictures into the store and writes the two files read here:
// the clips (their names are known at comptime, so a misspelled one does not compile) and the
// frames as they lie in memory
const std = @import("std");
const blob = @import("blob");

pub const levels = 3;

/// a weapon of his has a sheet, the ring's wolves, the grave and the standing tree one of their own
pub const Sheet = enum {
    base,
    claws,
    night,
    jaw,
    tree,
    stand,
    bone,
    grave,
    howl,
    ring,
    hound,
    swap,
    morph,
    /// what the claws leave: cuts, claws in a foe, in the air and in the turf, torn ground
    clawfx,
    /// what the night leaves: its blots by radius, claws out of their edge, slashes, flakes
    nightfx,
    /// what the iron jaw leaves: cuts on a body, dents, ripped sod
    jawfx,
    /// what the tree leaves: dents, furrows, lumps, splinters, roots, crows in the air
    treefx,
    /// what the bone and its grave leave
    bonefx,
    /// what the howl leaves: torn land, the rags of breath, frost
    howlfx,
    /// what the pack leaves: pressed grass, prints, torn off bits
    ringfx,
    /// what a change of weapon leaves: the dug hole, clods, blood, sparks
    swapfx,
    /// what his change leaves: blood, shreds, sods, steam, tufts
    morphfx,

    /// the px of a picture's cell the feet stand on
    pub fn feet(sheet: Sheet) [2]i32 {
        return switch (sheet) {
            .bone, .swap, .morph => .{ 104, 124 },
            .clawfx, .nightfx, .jawfx, .treefx, .bonefx => .{ 104, 124 },
            .howlfx, .ringfx, .swapfx, .morphfx => .{ 104, 124 },
            .base, .claws, .night, .jaw, .tree, .stand, .grave, .howl, .ring, .hound => .{
                64, 88,
            },
        };
    }
};
pub const sheets = std.enums.values(Sheet).len;

pub const Facing = enum { down, up, right };
pub const facings = std.enums.values(Facing).len;

/// what he shows out of a move, each weapon's sheet by a name of its own
pub const Gait = enum { idle, tired, walk, run, dash, land, halt, hurt };

/// px round his feet, y down
pub const Mark = enum { right_hand, left_hand, mouth, nape, tail };
pub const marks = std.enums.values(Mark).len;

/// one picture of a frame: the store's body, how its feet stand in its box (art/base/stored.zig),
/// which layer of its sheet it is; in the layer `hole` no picture: `body` is where its bits start
pub const Piece = extern struct { body: u32, foot: [2]i8, layer: u8, _: u8 = 0 };

pub const Frame = extern struct {
    first_piece: u32,
    pieces: u8,
    ticks: u8,
    /// px he is off the ground
    lift: u8,
    /// a blow lands
    hit: bool,
    /// tenths of a px he goes ahead in it
    go: i16,
    marks: [marks][2]i8,

    pub fn mark(frame: *const Frame, which: Mark) [2]i8 {
        return frame.marks[@backingInt(which)];
    }
};

/// frames `first .. first + count` of the list; count 0: no such move at that level or facing
pub const Strip = struct { first: u16, count: u8 };

pub const name_bytes = 20;
pub const Name = [name_bytes]u8;
pub const most_layers = 16;
pub const never = std.math.maxInt(u16);

/// the clips: plain ints, a list of those is one copy at comptime (tool/blob.zig)
pub const Clips = struct {
    /// the moves of sheet s are `move_from[s] .. move_from[s + 1]`
    move_from: [sheets + 1]u16,
    moves: []const Name,
    /// a clip a move, level and facing, in that order
    first: []const u16,
    count: []const u8,
    /// the clip's whole length, the tick its first blow lands and the one he leaves the ground
    /// (`never`: he does not)
    ticks: []const u16,
    lands: []const u16,
    leaps: []const u16,
    layers: [sheets][most_layers]Name,
    layer_count: [sheets]u8,
};

/// the frames' file: this, the frames, their pieces
pub const Header = extern struct { stamp: u64, frames: u32, pieces: u32, holes: u32, _: u32 = 0 };
pub const stamp = blob.stamp(Header) ^ blob.stamp(Frame) *% 3 ^ blob.stamp(Piece) *% 5;

/// the layer of each sheet that is he himself, the others lie over or under him
pub const own_layer = "body";
/// where the day has a hole, the night of that place shows through: its px as bits, a row after
/// the other behind its width and height, `foot` its top left px round his feet
pub const hole = "night";

fn clip_at(move: usize, level: usize, facing: Facing) usize {
    return (move * levels + level) * facings + @backingInt(facing);
}

// lazy decls from here on: the build imports this file for the names and the layout alone
const clips: Clips = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Clips, @embedFile("wolf_clips"), null) catch |err|
        @compileError("wolf_clips.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};
const frames_blob align(@alignOf(Header)) = @embedFile("wolf_frames").*;
const parts = blk: {
    const head: *const Header = @ptrCast(frames_blob[0..@sizeOf(Header)]);
    if (head.stamp != stamp) @compileError("wolf_frames.bin: written for another layout");
    const at = @sizeOf(Header) + head.frames * @sizeOf(Frame);
    std.debug.assert(frames_blob.len == at + head.pieces * @sizeOf(Piece) + head.holes);
    break :blk .{ at, at + head.pieces * @sizeOf(Piece) };
};
pub const frames: []const Frame = @ptrCast(@alignCast(frames_blob[@sizeOf(Header)..parts[0]]));
const all_pieces: []const Piece = @ptrCast(@alignCast(frames_blob[parts[0]..parts[1]]));
const holes: []const u8 = frames_blob[parts[1]..];

pub fn pieces(shown: *const Frame) []const Piece {
    return all_pieces[shown.first_piece..][0..shown.pieces];
}

fn Named(comptime names: []const Name) type {
    @setEvalBranchQuota(100_000);
    var texts: [names.len][]const u8 = undefined;
    for (&texts, names) |*text, *name| text.* = std.mem.sliceTo(name, 0);
    const Tag = std.math.IntFittingRange(0, names.len);
    const as_final = texts;
    return @Enum(Tag, .exhaustive, &as_final, &std.simd.iota(Tag, names.len));
}

/// the moves and layers of one sheet, by the names its marks give them
pub fn Of(comptime sheet: Sheet) type {
    const sheet_at: usize = @backingInt(sheet);
    const from = clips.move_from[sheet_at];
    return struct {
        pub const Move = Named(clips.moves[from..clips.move_from[sheet_at + 1]]);
        pub const Layer = Named(clips.layers[sheet_at][0..clips.layer_count[sheet_at]]);

        pub fn strip(move: Move, level: u2, facing: Facing) Strip {
            const clip = clip_of(move, level, facing);
            return .{ .first = clips.first[clip], .count = clips.count[clip] };
        }

        /// all of its frames' ticks
        pub fn ticks(move: Move, level: u2, facing: Facing) u16 {
            return clips.ticks[clip_of(move, level, facing)];
        }

        /// the tick its first blow lands, null: it strikes nothing
        pub fn lands(move: Move, level: u2, facing: Facing) ?u16 {
            const at = clips.lands[clip_of(move, level, facing)];
            return if (at == never) null else at;
        }

        /// the tick he leaves the ground, null: he stays on it
        pub fn leaps(move: Move, level: u2, facing: Facing) ?u16 {
            const at = clips.leaps[clip_of(move, level, facing)];
            return if (at == never) null else at;
        }

        fn clip_of(move: Move, level: u2, facing: Facing) usize {
            return clip_at(@as(usize, from) + @backingInt(move), level - 1, facing);
        }

        /// the set of `shown`, a bit a layer
        pub fn layers(shown: []const Layer) u16 {
            var out: u16 = 0;
            for (shown) |layer| out |= @as(u16, 1) << @backingInt(layer);
            return out;
        }
    };
}

/// the layer of a sheet called `name`, null: it has none
pub fn layer_named(comptime sheet: Sheet, comptime name: []const u8) ?u8 {
    const at = @backingInt(sheet);
    for (clips.layers[at][0..clips.layer_count[at]], 0..) |*layer, i| {
        if (std.mem.eql(u8, std.mem.sliceTo(layer, 0), name)) return i;
    }
    return null;
}

/// the hole a piece of the layer `hole` is
pub const Hole = struct {
    /// its top left px round his feet
    at: [2]i32,
    size: [2]u8,
    bits: []const u8,

    pub fn of(piece: Piece) Hole {
        const from = holes[piece.body..];
        const at = [2]i32{ piece.foot[0], piece.foot[1] };
        return .{ .at = at, .size = from[0..2].*, .bits = from[2..] };
    }

    /// open at the px `x`, `y` of it
    pub fn open(self: Hole, x: usize, y: usize) bool {
        const bit = y * self.size[0] + x;
        return self.bits[bit / 8] >> @intCast(bit % 8) & 1 == 1;
    }
};

/// the ticks of a strip's frames together
pub fn ticks_of(strip: Strip) u32 {
    var sum: u32 = 0;
    for (frames[strip.first..][0..strip.count]) |frame| sum += frame.ticks;
    return sum;
}

/// the frame of `strip` at `tick` of it, its last one past its end
pub fn frame_at(strip: Strip, tick: u32) u8 {
    var end: u32 = 0;
    for (frames[strip.first..][0..strip.count], 0..) |frame, i| {
        end += frame.ticks;
        if (tick < end) return @intCast(i);
    }
    return strip.count - 1;
}
