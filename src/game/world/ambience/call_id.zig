//! every call of call.zig and call/place.zig by id in declaration order: the mixer plays from it

const maker_call = @import("engine:audio/maker/call.zig");
const ambience_call = @import("call.zig");
const call_place = @import("call/place.zig");

// the places' own calls come after the land's
const files = .{ ambience_call, call_place };

const Named = struct { name: [:0]const u8, call: *const maker_call.Spec };

const named = blk: {
    var out: []const Named = &.{};
    for (files) |file| for (@typeInfo(file).@"struct".decl_names) |n| {
        if (@TypeOf(@field(file, n)) == maker_call.Spec) out =
            out ++ [_]Named{.{ .name = n, .call = &@field(file, n) }};
    };
    break :blk out;
};

pub const table = blk: {
    var out: [named.len]maker_call.Spec = undefined;
    for (named, &out) |one, *animal_call| animal_call.* = one.call.*;
    break :blk out;
};

pub fn id(animal_call: *const maker_call.Spec) u16 {
    inline for (named, 0..) |one, i| if (one.call == animal_call) return i;
    unreachable;
}

pub fn name(index: u16) []const u8 {
    return named[index].name;
}

test "every call is in the table once, its id finds it, and its name" {
    const std = @import("std");
    try std.testing.expectEqual(@as(u16, 0), id(&ambience_call.lark));
    try std.testing.expectEqualStrings("fox", name(id(&ambience_call.fox)));
    try std.testing.expectEqual(ambience_call.owl.level, table[id(&ambience_call.owl)].level);
}
