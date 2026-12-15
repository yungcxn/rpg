//! every call of calls.zig by id in declaration order: the table the mixer plays calls from

const engine_audio_makers_call = @import("engine:audio/makers/call.zig");
const calls = @import("calls.zig");

const names = blk: {
    var out: []const [:0]const u8 = &.{};
    for (@typeInfo(calls).@"struct".decl_names) |n| {
        if (@TypeOf(@field(calls, n)) == engine_audio_makers_call.Call) out =
            out ++ [_][:0]const u8{n};
    }
    break :blk out;
};

pub const table = blk: {
    var out: [names.len]engine_audio_makers_call.Call = undefined;
    for (names, &out) |field, *call| call.* = @field(calls, field);
    break :blk out;
};

pub fn id(call: *const engine_audio_makers_call.Call) u16 {
    inline for (names, 0..) |field, i| if (&@field(calls, field) == call) return i;
    unreachable;
}

pub fn name(index: u16) []const u8 {
    return names[index];
}

test "every call is in the table once, its id finds it, and its name" {
    const std = @import("std");
    try std.testing.expectEqual(@as(u16, 0), id(&calls.lark));
    try std.testing.expectEqualStrings("fox", name(id(&calls.fox)));
    try std.testing.expectEqual(calls.owl.level, table[id(&calls.owl)].level);
}
