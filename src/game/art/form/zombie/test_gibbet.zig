//! the post against the kit's as he throws a noose: its hook, its picture and where that lies

const std = @import("std");
const form_pack = @import("form_pack");
const zombie_pack = @import("pack.zig");
const gibbet = @import("gibbet.zig");
const zombie_gibbet_places = @import("gibbet_places.zig");

const t = std.testing;
const Body = zombie_pack.Tables.Of(.gallows);

fn nth_of(move: Body.Move, facing: form_pack.Facing, tick: u32) usize {
    const strip = Body.strip(move, 1, facing);
    const first = Body.strip(.idle1, 1, .down).first;
    return strip.first + zombie_pack.Tables.frame_at(strip, tick) - first;
}

test "gibbet: its hook is where the kit's is, its picture the same and laid on the same px" {
    // a line a frame: level, facing, frame, hook x y up, way, nth, x y its foot is laid
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_gibbet.txt"), '\n');
    var count: usize = 0;
    while (lines.next()) |line| : (count += 1) {
        errdefer std.debug.print("M {s}\n", .{line});
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const level = try std.fmt.parseInt(u2, words.next().?, 10);
        const facing = std.meta.stringToEnum(form_pack.Facing, words.next().?).?;
        const frame = try std.fmt.parseInt(u32, words.next().?, 10);
        const own = zombie_gibbet_places.stands(level, nth_of(.light, facing, 2 * frame));
        const at: [3]f64 = gibbet.hook(level, own, gibbet.builds[level - 1].hangs_at);
        for (at) |px| {
            const want = try std.fmt.parseFloat(f64, words.next().?);
            try t.expectApproxEqAbs(want, px, 0.02);
        }
        const shown = gibbet.picture(level, own);
        const way = try std.fmt.parseInt(usize, words.next().?, 10);
        const nth = try std.fmt.parseInt(u8, words.next().?, 10);
        const own_way = zombie_pack.Tables.Of(.post).strip(
            @fromBackingInt(@intCast(way_index(way))),
            level,
            .right,
        );
        try t.expectEqual(own_way, shown.strip);
        try t.expectEqual(nth, shown.nth);
        for (shown.at) |px| {
            try t.expectEqual(try std.fmt.parseFloat(f64, words.next().?), px);
        }
    }
    try t.expect(count > 100);
}

// the sheet's moves are named, not numbered
fn way_index(way: usize) usize {
    var name: [8]u8 = undefined;
    const own = std.fmt.bufPrint(&name, "p{d}", .{way}) catch unreachable;
    return @backingInt(std.meta.stringToEnum(zombie_pack.Tables.Of(.post).Move, own).?);
}

test "gibbet: every frame he has it in shows a picture, all three gallows" {
    for (0..zombie_gibbet_places.count()) |nth| for (1..zombie_pack.levels + 1) |level| {
        const own = zombie_gibbet_places.stands(@intCast(level), nth);
        // a move another level has for itself
        if (own.hold == 0) continue;
        const shown = gibbet.picture(@intCast(level), own);
        try t.expect(shown.strip.count > 0 and shown.nth < shown.strip.count);
    };
}
