//! the men the arms belong to, under a yard of turf: the mouths move, no word gets through

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const cries = @import("../captain/cries.zig");
const rested = @import("../captain/rested.zig");
const sailors = @import("../captain/sailors.zig");
const ship_maker = @import("../captain/ship_maker.zig");
const himself_drawn = @import("../himself/drawn.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{himself_drawn.of_hedge("buried", buried)};

const said = [_]cries.Cry{ cries.moan, cries.mutter, cries.mutter, cries.heave };
const dead = 3;
// hz of what still passes, for the picked chance and for a man's own air
const passes = 1700;

/// numbers: ms, a held one goes on | voices a second | hz | hz of what the sod lets through
fn buried(ask: Ask, own: *Rng) Error!Samples {
    const each_second, const hz, const sod = ask.numbers[1..4].*;
    const seconds = ship_maker.seconds_of(ask);
    // the picked voices were drawn by the letters and numbers of this line
    var seed = own.next();
    for ("chatter") |letter| seed = seed *% 31 +% letter;
    var drawn = ask;
    drawn.numbers = &.{ ask.numbers[0], each_second, hz, dead, 1, passes };
    seed = sailors.by_numbers(drawn, seed);

    const out = try signal.silence(ask.gpa, seconds);
    var rng: Rng = .init(seed *% 2654435761 +% 19);
    for (0..5) |_| _ = rng.next();
    var now: f32 = 0.5 * signal.wait(&rng, each_second);
    var nth: u32 = 0;
    while (now < seconds) : (nth += 1) {
        const cry = said[rng.next() % said.len];
        const pitch = hz * @exp2(0.5 * signal.white(&rng));
        const slow = 0.9 + 0.4 * signal.chance(&rng);
        var one = ask;
        one.numbers = &.{ 1, pitch, dead, slow, 0, passes };
        const voice = try sailors.crowd(one, cry, seed +% nth *% 6151 +% 3);
        signal.add(out, voice, now, 0.35 + 0.65 * signal.chance(&rng));
        now += signal.wait(&rng, each_second);
    }
    if (ask.seconds == 0) signal.ends(out, 0.03, 0.07);
    signal.level(out, 0.95);
    matter.muffle(out, &.{.{ 0, sod }});
    return out;
}

test "the buried speak a while and are still, or go on as long as they are held" {
    try rested.check(&makers, &.{
        .{ "gate.buried", &.{ 420, 9, 128, 720 } },
        .{ "gate.buried", &.{ 700, 8, 122, 640 } },
    });
    try ship_maker.check_held(&makers, &.{.{ "gate.buried", &.{ 0, 1.7, 112, 560 } }});
}
