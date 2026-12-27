//! what every maker of the cutlass's sounds has around it: its own row of chance, a full level

const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");

/// `salt`: two makers of one sound do not draw the same row
pub fn by(
    comptime salt: u32,
    comptime make: fn (Maker.Ask, *Rng) Maker.Error!signal.Samples,
) *const fn (Maker.Ask) Maker.Error!signal.Samples {
    return struct {
        fn made(ask: Maker.Ask) Maker.Error!signal.Samples {
            var rng: Rng = .init(ask.seed +% salt);
            skip(&rng, 4);
            const out = try make(ask, &rng);
            signal.level(out, 0.9);
            return out;
        }
    }.made;
}

/// draws left out: what was judged by ear hangs on every draw before it
pub fn skip(rng: *Rng, draws: usize) void {
    for (0..draws) |_| _ = rng.next();
}
