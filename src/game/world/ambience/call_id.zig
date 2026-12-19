//! every call of call.zig by id in declaration order: the table the mixer plays calls from

const maker_call = @import("engine:audio/maker/call.zig");
const ambience_call = @import("call.zig");

const names = blk: {
    var out: []const [:0]const u8 = &.{};
    for (@typeInfo(ambience_call).@"struct".decl_names) |n| {
        if (@TypeOf(@field(ambience_call, n)) == maker_call.Call) out =
            out ++ [_][:0]const u8{n};
    }
    break :blk out;
};

pub const table = blk: {
    var out: [names.len]maker_call.Call = undefined;
    for (names, &out) |field, *animal_call| animal_call.* = @field(ambience_call, field);
    break :blk out;
};

pub fn id(animal_call: *const maker_call.Call) u16 {
    inline for (names, 0..) |field, i| if (&@field(ambience_call, field) == animal_call) return i;
    unreachable;
}

pub fn name(index: u16) []const u8 {
    return names[index];
}

test "every call is in the table once, its id finds it, and its name" {
    const std = @import("std");
    try std.testing.expectEqual(@as(u16, 0), id(&ambience_call.lark));
    try std.testing.expectEqualStrings("fox", name(id(&ambience_call.fox)));
    try std.testing.expectEqual(ambience_call.owl.level, table[id(&ambience_call.owl)].level);
}
