//! what the Shard's hand holds in every frame, out of the build's blob; a strip knows its numbers

// assets/alien/shard*_<level>.num.txt is the source (tool/shard_numbers.zig)
const std = @import("std");
const blob = @import("blob");
const form_pack = @import("form_pack");
const alien_pack = @import("pack.zig");
const shard_rows = @import("shard_rows.zig");

const Tables = alien_pack.Tables;
pub const Frame = shard_rows.Frame;
pub const Swim = shard_rows.Swim;
pub const hangs = shard_rows.hangs;

const file align(@alignOf(shard_rows.Header)) = @embedFile("shard_numbers").*;
const stamp = blob.stamp(shard_rows.Header) ^ blob.stamp(shard_rows.Clip) *% 3 ^
    blob.stamp(shard_rows.Frame) *% 5 ^ blob.stamp(shard_rows.Swim) *% 7;
const parts = blk: {
    const head: *const shard_rows.Header = @ptrCast(file[0..@sizeOf(shard_rows.Header)]);
    if (head.stamp != stamp) @compileError("shard_numbers.bin: another layout");
    const frames_at = @sizeOf(shard_rows.Header) + head.clips * @sizeOf(shard_rows.Clip);
    const swims_at = frames_at + head.frames * @sizeOf(Frame);
    std.debug.assert(file.len == swims_at + head.swims * @sizeOf(Swim));
    break :blk .{ frames_at, swims_at };
};
// a copy, not a view: comptime reads a view a step at a time (kb/perf.txt, the texels trap)
const all_clips = blk: {
    const bytes = file[@sizeOf(shard_rows.Header)..parts[0]];
    const copy: [bytes.len]u8 align(@alignOf(shard_rows.Clip)) = bytes.*;
    break :blk @as(*const [bytes.len / @sizeOf(shard_rows.Clip)]shard_rows.Clip, @ptrCast(&copy)).*;
};
const all_frames: []const Frame = @ptrCast(@alignCast(file[parts[0]..parts[1]]));
const all_swims: []const Swim = @ptrCast(@alignCast(file[parts[1]..]));

const Own = struct { first: u32 = 0, swims: u32 = shard_rows.none, count: u8 = 0 };
const Owns = [alien_pack.levels][form_pack.facings]Own;

fn Table(comptime sheet: alien_pack.Sheet) type {
    const Move = Tables.Of(sheet).Move;
    const at = for (shard_rows.sheets, 0..) |name, i| {
        if (std.mem.eql(u8, name, @tagName(sheet))) break i;
    } else @compileError(@tagName(sheet) ++ ": a sheet without numbers");
    return struct {
        const all = blk: {
            @setEvalBranchQuota(4_000_000);
            var out: [std.enums.values(Move).len]Owns = @splat(@splat(@splat(.{})));
            for (all_clips) |clip| {
                if (clip.sheet != at) continue;
                const name = std.mem.sliceTo(&clip.move, 0);
                out[@backingInt(@field(Move, name))][clip.level - 1][clip.facing] = .{
                    .first = clip.first,
                    .swims = clip.swims,
                    .count = clip.count,
                };
            }
            break :blk out;
        };
    };
}

/// a move of one of his sheets at every level and facing, its pictures and its numbers
pub const Strip = struct {
    strips: [alien_pack.levels][form_pack.facings]form_pack.Strip,
    numbers: Owns,
    /// its length by the side he looks, alike at every level
    ticks: [form_pack.facings]u16,
    /// its sheet's layers: him, his own tail, no_layer: it has none
    body: u8,
    tail: u8,
    /// the places of its sheet's marks for his hand and where a tail grows, null: it has none
    hand: ?u8,
    root: ?u8,

    pub fn pictures(self: *const Strip, level: u2, facing: form_pack.Facing) form_pack.Strip {
        return self.strips[level - 1][@backingInt(facing)];
    }

    pub fn long(self: *const Strip, facing: form_pack.Facing) u16 {
        return self.ticks[@backingInt(facing)];
    }

    /// what his hand holds in frame `at`
    pub fn row(self: *const Strip, level: u2, facing: form_pack.Facing, at: usize) *const Frame {
        const own = &self.numbers[level - 1][@backingInt(facing)];
        return if (at < own.count) &all_frames[own.first + at] else &nothing;
    }

    /// how the loose scales lie round him in frame `at`, null: they are not there
    pub fn swim(self: *const Strip, level: u2, facing: form_pack.Facing, at: usize) ?*const Swim {
        const own = &self.numbers[level - 1][@backingInt(facing)];
        if (own.swims == shard_rows.none or own.swims + at >= all_swims.len) return null;
        const lies = &all_swims[own.swims + at];
        return if (at >= own.count or lies.lean == shard_rows.still.lean) null else lies;
    }
};
const nothing: Frame = .{};
fn mark_of(comptime sheet: alien_pack.Sheet, comptime name: []const u8) ?u8 {
    const Mark = Tables.Of(sheet).Mark;
    return if (@hasField(Mark, name)) @backingInt(@field(Mark, name)) else null;
}
const no_layer = std.math.maxInt(u8);

pub fn has(comptime sheet: alien_pack.Sheet, comptime name: []const u8) bool {
    return @hasField(Tables.Of(sheet).Move, name);
}

pub fn strip(comptime sheet: alien_pack.Sheet, comptime name: []const u8) Strip {
    @setEvalBranchQuota(1_000_000);
    const Strips = Tables.Of(sheet);
    const move = @field(Strips.Move, name);
    var out: Strip = .{
        .strips = undefined,
        .numbers = Table(sheet).all[@backingInt(move)],
        .ticks = undefined,
        .body = Tables.layer_named(sheet, "body") orelse no_layer,
        .hand = mark_of(sheet, "hand"),
        .root = mark_of(sheet, "root"),
        .tail = Tables.layer_named(sheet, "tail") orelse no_layer,
    };
    for (&out.ticks, 0..) |*ticks, facing| {
        ticks.* = Strips.ticks(move, 1, @fromBackingInt(facing));
    }
    for (&out.strips, 1..) |*of_level, level| for (of_level, 0..) |*own, facing| {
        own.* = Strips.strip(move, level, @fromBackingInt(facing));
    };
    return out;
}

pub fn Blows(comptime most: u8) type {
    return struct { at: [most]u16 = @splat(0), count: u8 = 0 };
}

/// the ticks of a move on which something lands, alike at every level
pub fn blows(
    comptime sheet: alien_pack.Sheet,
    comptime name: []const u8,
    comptime most: u8,
    comptime facing: form_pack.Facing,
) Blows(most) {
    @setEvalBranchQuota(1_000_000);
    const Strips = Tables.Of(sheet);
    const own = Strips.strip(@field(Strips.Move, name), 1, facing);
    var out: Blows(most) = .{};
    var ticks: u16 = 0;
    for (Tables.frames[own.first..][0..own.count]) |*frame| {
        if (frame.hit != 0) {
            out.at[out.count] = ticks;
            out.count += 1;
        }
        ticks += frame.ticks;
    }
    return out;
}
