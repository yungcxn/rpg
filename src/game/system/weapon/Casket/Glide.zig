//! a share of a way gone in so many ticks, eased as the kit eases it

const Glide = @This();

pub const Ease = enum { line, both, into, out };

ticks: u8 = 1,
gone: u8 = 1,
ease: Ease = .line,

pub fn over(ticks: u8, ease: Ease) Glide {
    return .{ .ticks = ticks, .gone = 0, .ease = ease };
}

pub fn runs(self: *const Glide) bool {
    return self.gone < self.ticks;
}

/// a tick on: the share of the way it is at, 0 to 1
pub fn step(self: *Glide) f64 {
    self.gone = @min(self.gone + 1, self.ticks);
    const share = @as(f64, @floatFromInt(self.gone)) / @as(f64, @floatFromInt(self.ticks));
    return switch (self.ease) {
        .line => share,
        .both => share * share * (3 - 2 * share),
        .into => share * share * share,
        .out => 1 - (1 - share) * (1 - share) * (1 - share),
    };
}

test "glide: whichever way it is eased it ends at the whole of it and stays there" {
    const t = @import("std").testing;
    for (@import("std").enums.values(Ease)) |ease| {
        var glide: Glide = .over(10, ease);
        var last: f64 = 0;
        for (0..10) |_| {
            try t.expect(glide.runs());
            const share = glide.step();
            try t.expect(share > last);
            last = share;
        }
        try t.expect(!glide.runs());
        try t.expectEqual(1, last);
        try t.expectEqual(1, glide.step());
    }
}
