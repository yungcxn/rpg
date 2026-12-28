//! a man of the crew: a throat of flesh from the folds to the lips, moved from sound to sound

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");
const cries = @import("cries.zig");
const Folds = @import("Folds.zig");

const Man = @This();

const rate = Folds.rate;
const over = rate / signal.rate;
const speed_of_sound = 350.0;
const least_sections = 8;
const most_sections = 48;
const shape_every = 32;
// each section of the tube swallows a little
const flesh_loss = 0.9972;
const least_hiss = 0.01;

// m from the folds to the lips
length: f32,
hz: f32,
// how slowly he says it
slow: f32 = 1,
// 0 a clear voice, 1 a throat raw from rum and salt
rasp: f32,
// 0 speaks, 1 nothing but breath
whisper: f32 = 0,
// water in the throat
wet: f32 = 0,
// 0 mutters, 1 gives all he has
effort: f32 = 1,
// no two mouths say an a alike
accent: f32 = 0,
seed: u32,

pub fn shouts(man: Man, gpa: std.mem.Allocator, cry: cries.Cry) error{OutOfMemory}!signal.Samples {
    const whole = cry.seconds(man.slow);
    const out = try signal.silence(gpa, whole + 0.09);
    const walked = @round(man.length / speed_of_sound * rate);
    const count: usize = @intFromFloat(std.math.clamp(walked, least_sections, most_sections));
    const teeth: usize = @intFromFloat(0.97 * @as(f32, @floatFromInt(count - 2)));
    var rng: Rng = .init(man.seed *% 104729 +% 31);
    for (0..4) |_| _ = rng.next();
    var right: [most_sections]f32 = @splat(0);
    var left: [most_sections]f32 = @splat(0);
    var areas: [most_sections]f32 = @splat(1);
    var says: Says = .{ .phone = cry.phones[0] };
    says.phone.loud = 0;
    var folds: Folds = .{ .rng = .init(man.seed *% 7919 +% 3) };
    var airy: signal.Filter = .{};
    var spit: signal.Filter = .{};
    var torn: signal.Filter = .{};
    var smooth: [2]signal.Filter = @splat(.{});
    var lips: f32 = 0;
    var spoken: f32 = 0;
    var wander: f32 = 0;
    var rolling: f32 = 0;
    var bubble: f32 = 0;

    for (0..out.len * over) |step| {
        const now = @as(f32, @floatFromInt(step)) / rate;
        if (step % shape_every == 0) {
            says.follow(&man, cry.phone_at(now / man.slow), now > whole);
            // a shout tears the jaw down: the front of the mouth stands wider
            shape(areas[0..count], &says.phone.mouth, 1 + 0.35 * (man.effort - 0.5));
        }
        wander += (signal.white(&rng) - wander) * 0.0006;
        const line = cry.pitch_at(now / whole) * (1 + 4 * wander);
        const beat = folds.next(man.hz * line, man.effort, man.rasp);
        const rush = airy.next(signal.white(&rng), 1500, 0.5);
        if (signal.chance(&rng) < man.wet * 34 / @as(f32, rate)) {
            bubble = 0.5 + 0.5 * signal.chance(&rng);
        }
        bubble *= 0.99965;
        const drowned = 1 - @min(1, 1.5 * bubble) * man.wet;
        const air = says.phone.air * (0.8 + 2.4 * man.rasp) + man.whisper * 0.9;
        const sings = says.phone.voiced * (1 - man.whisper) * drowned;
        // torn edges never meet clean: the shut itself is rough
        const frayed = 1 + 2.6 * man.rasp * torn.next(signal.white(&rng), 2600, 0.5).low;
        const source = beat.push * frayed * sings + (rush.band + 0.4 * rush.high) * air *
            (0.22 + 0.9 * beat.flow * says.phone.voiced) * drowned;
        if (says.phone.hiss > least_hiss) {
            const sharp = spit.next(signal.white(&rng), 4200, 0.6);
            right[teeth] += (sharp.band + 0.5 * sharp.low) * says.phone.hiss * 2.6;
        }
        rolling += (24 + 4 * signal.white(&rng)) / rate;
        const tongue = 1 - says.phone.roll * (0.5 - 0.5 * signal.sine(rolling));

        // open folds let the wave down into the lungs, shut ones throw it back
        const back = left[0] * (0.93 - 0.4 * beat.flow);
        const gone = right[count - 1];
        var carried = source + back;
        for (1..count) |k| {
            const turned = (areas[k - 1] - areas[k]) / (areas[k - 1] + areas[k]) *
                (right[k - 1] + left[k]);
            const onward = right[k - 1] - turned;
            left[k - 1] = (left[k] + turned) * flesh_loss;
            right[k - 1] = carried * flesh_loss;
            carried = onward;
        }
        right[count - 1] = carried * flesh_loss;
        lips += (gone - lips) * 0.42;
        left[count - 1] = -0.86 * lips;

        const thrown = gone - 0.86 * spoken;
        spoken = gone;
        const value = thrown * says.phone.loud * tongue;
        const heard = smooth[1].next(smooth[0].next(value, 5200, 0.6).low, 7000, 0.7).low;
        if (step % over == 0) out[step / over] = heard;
    }
    signal.no_offset(out);
    signal.level(out, 1);
    const drive = 1 + 1.6 * man.effort * man.rasp;
    for (out) |*sample| sample.* = std.math.tanh(sample.* * drive) / std.math.tanh(drive);
    signal.ends(out, 0.003, 0.02);
    return out;
}

// where the mouth is on its way from sound to sound
const Says = struct {
    phone: cries.Phone,

    // a tongue is flesh: it takes about 30 ms to where the next sound wants it
    fn follow(says: *Says, man: *const Man, to: cries.Phone, silent: bool) void {
        const is = &says.phone;
        const share = gone_after((0.026 + 0.012 * man.slow) * 0.55);
        const quick = gone_after(0.008);
        for (&is.mouth, to.mouth, cries.plain_mouth) |*now, aim, plain| {
            const own = @exp(@log(aim) * (1 - man.accent) + @log(plain) * man.accent);
            now.* = @exp(@log(now.*) + (@log(own) - @log(now.*)) * share);
        }
        is.voiced += (to.voiced - is.voiced) * quick;
        is.air += (to.air - is.air) * quick;
        is.hiss += (to.hiss - is.hiss) * quick;
        is.roll += (to.roll - is.roll) * quick;
        const loud: f32 = if (silent) 0 else to.loud;
        is.loud += (loud - is.loud) * gone_after(0.016);
    }
};

// the share of a way gone from one shape to the next when most of it takes `seconds`
fn gone_after(seconds: f32) f32 {
    return 1 - @exp(-@as(f32, shape_every) / rate / seconds);
}

// the few widths of a mouth over every section of the tube
fn shape(areas: []f32, mouth: *const cries.Mouth, jaw: f32) void {
    const last: f32 = @floatFromInt(areas.len - 1);
    for (areas, 0..) |*area, i| {
        const x = @as(f32, @floatFromInt(i)) / last * (cries.knots - 1);
        const knot: usize = @min(@as(usize, @intFromFloat(x)), cries.knots - 2);
        const share = x - @as(f32, @floatFromInt(knot));
        const eased = share * share * (3 - 2 * share);
        const wide = mouth[knot] + (mouth[knot + 1] - mouth[knot]) * eased;
        area.* = @max(wide * (1 + (jaw - 1) * x / (cries.knots - 1)), 0.02);
    }
}

test "a man shouts as long as his cry and how slowly he says it, then he is silent" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var man: Man = .{ .length = 0.17, .hz = 320, .slow = 0.6, .rasp = 0.8, .accent = 0, .seed = 2 };
    const quick = try man.shouts(arena.allocator(), cries.hah);
    try t.expectEqual(signal.samples_in(cries.hah.seconds(0.6) + 0.09), quick.len);
    try t.expectEqual(0, quick[0]);
    try t.expectEqual(0, quick[quick.len - 1]);
    var loudest: f32 = 0;
    for (quick) |sample| loudest = @max(loudest, @abs(sample));
    try t.expect(loudest > 0.5 and loudest <= 1);
    man.slow = 0.9;
    try t.expect((try man.shouts(arena.allocator(), cries.hah)).len > quick.len);
}
