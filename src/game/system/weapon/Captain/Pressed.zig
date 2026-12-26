//! small foes pressed flat by an arm, for the drawing: which, since when

const Pressed = @This();

const most = 8;
/// ticks one stays flat
pub const ticks = 14;

const One = struct { mob: u8 = 0, until: u32 = 0 };

list: [most]One = @splat(.{}),
// one more than `most` takes the place of the one pressed first
next: u8 = 0,

pub fn press(pressed: *Pressed, mob: u8, tick: u32) void {
    pressed.list[pressed.next] = .{ .mob = mob, .until = tick + ticks };
    pressed.next = (pressed.next + 1) % most;
}

/// ticks it has yet to lie flat, 0: it stands
pub fn left(pressed: *const Pressed, mob: u8, tick: u32) u32 {
    var longest: u32 = 0;
    for (&pressed.list) |*one| {
        if (one.mob == mob) longest = @max(longest, one.until -| tick);
    }
    return longest;
}
