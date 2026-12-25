//! one word of a weapon of his: how strong he is, which of its kind, which take

const Cue = @This();

/// 1 to 3
level: usize,
/// 1 the first of its kind: light 1 2 3, claw 1 to 5
number: usize = 1,
/// how often it came before: another take each time
before: usize = 0,
/// picks what is left to chance
seed: usize = 0,

/// what this level has of it
pub fn of(self: Cue, each: [3]f32) f32 {
    return each[self.level - 1];
}

/// how many levels over the first
pub fn more(self: Cue) f32 {
    return @floatFromInt(self.level - 1);
}

pub fn nth(self: Cue) f32 {
    return @floatFromInt(self.number);
}
