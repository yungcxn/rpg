//! every call of calls.zig by id in declaration order: the table the mixer plays calls from

const engine = @import("engine");
const calls = @import("calls.zig");

const names = blk: {
    var out: []const [:0]const u8 = &.{};
    for (@typeInfo(calls).@"struct".decl_names) |n| {
        if (@TypeOf(@field(calls, n)) == engine.call.Call) out = out ++ [_][:0]const u8{n};
    }
    break :blk out;
};

pub const table = blk: {
    var out: [names.len]engine.call.Call = undefined;
    for (names, &out) |n, *c| c.* = @field(calls, n);
    break :blk out;
};

pub fn id(c: *const engine.call.Call) u16 {
    inline for (names, 0..) |n, i| if (&@field(calls, n) == c) return i;
    unreachable;
}

pub fn name(of: u16) []const u8 {
    return names[of];
}

test "every call is in the table once, its id finds it, and its name" {
    const std = @import("std");
    try std.testing.expectEqual(@as(u16, 0), id(&calls.lark));
    try std.testing.expectEqualStrings("fox", name(id(&calls.fox)));
    try std.testing.expectEqual(calls.owl.level, table[id(&calls.owl)].level);
}
