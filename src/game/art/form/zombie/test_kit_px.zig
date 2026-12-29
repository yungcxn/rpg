//! the px of a case the kit wrote, read into a picture and held against what is drawn here

const std = @import("std");
const ZombieShape = @import("Shape.zig");

const letters = ".kwnrugolspbiyeW";

/// the px up to the word `end`, each as x,y,letter
pub fn read(words: *std.mem.TokenIterator(u8, .scalar), end: ?[]const u8) !ZombieShape {
    return read_round(words, end, .{ 0, 0 });
}

/// the same px round `at`
pub fn read_round(
    words: *std.mem.TokenIterator(u8, .scalar),
    end: ?[]const u8,
    at: [2]i32,
) !ZombieShape {
    var out: ZombieShape = undefined;
    out.clear();
    while (words.next()) |px| {
        if (end) |last| if (std.mem.eql(u8, px, last)) break;
        var parts = std.mem.splitScalar(u8, px, ',');
        const x = try std.fmt.parseInt(i32, parts.next().?, 10);
        const y = try std.fmt.parseInt(i32, parts.next().?, 10);
        const color = std.mem.findScalar(u8, letters, parts.next().?[0]).?;
        out.put(x - at[0], y - at[1], @fromBackingInt(@intCast(color)));
    }
    return out;
}

// in the order they come: row by row
fn place_of(px: ?ZombieShape.Px) i32 {
    const own = px orelse return std.math.maxInt(i32);
    return own.y * 1000 + own.x;
}

/// px that differ: missing, too many or of another color
pub fn differ(got: *const ZombieShape, want: *const ZombieShape) usize {
    var off: usize = 0;
    var each = got.drawn();
    var wanted = want.drawn();
    var has = each.next();
    var wants = wanted.next();
    while (has != null or wants != null) {
        if (std.meta.eql(has, wants)) {
            has = each.next();
            wants = wanted.next();
            continue;
        }
        off += 1;
        const own = place_of(has);
        const other = place_of(wants);
        if (own <= other) has = each.next();
        if (other <= own) wants = wanted.next();
    }
    return off;
}
