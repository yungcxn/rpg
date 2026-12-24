//! what bends a machine layer after its source: filters, formants, phaser, drive, swing, crush

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const LayerSpec = @import("engine:audio/made/machine/LayerSpec.zig");
const Sounding = @import("engine:audio/made/machine/Sounding.zig");

const Shaper = @This();

const rate = signal.rate;
const phaser_passes = 6;

filters: [LayerSpec.most_passes]signal.Filter = @splat(.{}),
throat: [3]signal.Filter = @splat(.{}),
// the all passes a click runs through
wire: []f32,
// nothing is left in it but floats next to zero, which cost the cpu 100 times a sample's work
wire_rests: bool = false,
phaser: [phaser_passes]f32 = @splat(0),
phaser_last: f32 = 0,
phaser_phase: f32 = 0,
flanger: *signal.Delay(2048),
comb: *signal.Delay(4096),
ring_phase: f32 = 0,
dull: signal.Filter = .{},
swing_phase: f32 = 0,
gate_phase: f32 = 0,
gate_now: f32 = 1,
rough: Sounding.Wander,
crush: Crush = .{},

pub fn init(gpa: std.mem.Allocator, spec: *const LayerSpec, seed: u32) !Shaper {
    const wire = try gpa.alloc(f32, if (spec.discharge) |along| along.passes else 0);
    @memset(wire, 0);
    const flanger = try gpa.create(signal.Delay(2048));
    flanger.* = .{};
    const comb = try gpa.create(signal.Delay(4096));
    comb.* = .{};
    return .{ .wire = wire, .flanger = flanger, .comb = comb, .rough = .init(seed +% 71) };
}

pub fn next(self: *Shaper, spec: *const LayerSpec, source: f32, now: f32) f32 {
    var value = source;
    if (spec.fold > 0) value = @sin(value * (1 + spec.fold));
    value = self.filtered(spec, value, now);
    if (spec.discharge) |wire| value = self.discharged(wire.along, value, now);
    if (spec.phaser) |phaser| {
        const swept = phaser.octaves * signal.sine(signal.turn(&self.phaser_phase, phaser.turn_hz));
        const middle = phaser.hz.get(now) * std.math.pow(f32, 2, swept);
        value = self.phased(middle, phaser.again, value);
    }
    if (spec.flanger) |flanger| {
        const came = self.flanger.read(flanger.ms.get(now) / 1000 * rate);
        self.flanger.write(value + came * flanger.again);
        value = (value + came) * 0.7;
    }
    if (spec.comb) |comb| {
        value += self.comb.read(rate / comb.hz.get(now) - 1) * comb.again;
        self.comb.write(value);
    }
    if (spec.ring_hz) |*ring| value *= signal.sine(signal.turn(&self.ring_phase, ring.get(now)));
    if (spec.drive > 0) value = std.math.tanh(value * (1 + 3 * spec.drive));
    if (spec.dull_hz > 0) value = self.dull.next(value, spec.dull_hz, 0.7).low;
    value = self.swung(spec, value, now);
    if (spec.bits > 0) {
        const steps = std.math.pow(f32, 2, spec.bits - 1);
        value = @round(value * steps) / steps;
    }
    return if (spec.crush_hz > 0) self.crush.next(value, spec.crush_hz) else value;
}

fn filtered(self: *Shaper, spec: *const LayerSpec, source: f32, now: f32) f32 {
    var value = source;
    const count = spec.pass_count;
    for (spec.passes[0..count], self.filters[0..count]) |pass, *filter| {
        const out = filter.next(value, pass.hz.get(now), pass.q);
        value = switch (pass.kind) {
            .lp => out.low,
            .hp => out.high,
            .bp => out.band,
            .pk => value + out.band * 3,
        };
    }
    const formants = spec.formants orelse return value;
    const low = self.throat[0].next(value, formants[0].get(now), 6).band;
    const middle = self.throat[1].next(value, formants[1].get(now), 8).band;
    const high = self.throat[2].next(value, formants[2].get(now), 9).band;
    return 2 * (low + 0.8 * middle + 0.6 * high) + 0.08 * value;
}

// struck once: only the first millisecond goes in, the wire spreads it
fn discharged(self: *Shaper, along: f32, source: f32, now: f32) f32 {
    if (self.wire_rests) return 0;
    const push = @exp(-now / 0.0007);
    var value = source * push;
    var loudest = push;
    for (self.wire) |*state| {
        value = all_pass(state, along, value);
        loudest = @max(loudest, @abs(state.*));
    }
    self.wire_rests = loudest < std.math.floatMin(f32);
    return value;
}

fn phased(self: *Shaper, middle: f32, again: f32, source: f32) f32 {
    const tune = @tan(std.math.pi * @min(middle, 0.4 * rate) / rate);
    const along = (tune - 1) / (tune + 1);
    var value = source + self.phaser_last * again;
    for (&self.phaser) |*state| value = all_pass(state, along, value);
    self.phaser_last = value;
    return (source + value) * 0.6;
}

fn all_pass(state: *f32, along: f32, value: f32) f32 {
    const through = along * value + state.*;
    state.* = value - along * through;
    return through;
}

// a sine, a gate and chance on its loudness
fn swung(self: *Shaper, spec: *const LayerSpec, source: f32, now: f32) f32 {
    var value = source;
    if (spec.swing) |swing| {
        const share = (1 + signal.sine(signal.turn(&self.swing_phase, swing.hz.get(now)))) / 2;
        value *= 1 - swing.depth + swing.depth * share;
    }
    if (spec.gate) |gate| {
        const open = signal.turn(&self.gate_phase, gate.hz.get(now)) < 0.55;
        const wanted: f32 = if (open) 1 else 1 - gate.depth;
        self.gate_now += (wanted - self.gate_now) * 0.03;
        value *= self.gate_now;
    }
    if (spec.rough) |rough| {
        const push = (self.rough.next(rough.hz) + 1) / 2;
        value *= 1 - rough.depth + rough.depth * push * push * 2;
    }
    return value;
}

/// a sample drawn so many times a second and held in between
pub const Crush = struct {
    phase: f32 = 1,
    held: f32 = 0,

    pub fn next(self: *Crush, value: f32, hz: f32) f32 {
        self.phase += hz / rate;
        if (self.phase >= 1) {
            self.phase -= 1;
            self.held = value;
        }
        return self.held;
    }
};

test "every bend changes the sound and leaves it finite" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    inline for (.{
        "noise",             "noise fold 2",        "noise lp 900 .7",         "noise hp 900 .7",
        "noise bp 900 2",    "noise pk 900 2",      "noise form 500 900 1400", "noise disp 90 -.8",
        "noise fl .3 .8",    "noise ph 900 1 4 .6", "noise comb 300 .7",       "noise rm 300",
        "noise dr 2",        "noise olp 900",       "noise am 20 .8",          "noise gate 20 .8",
        "noise rough 20 .8", "noise bits 3",        "noise down 3000",
    }, 0..) |text, index| {
        const spec: LayerSpec = try .parse(text, 1);
        const plain: LayerSpec = .{};
        var bent: Shaper = try .init(arena.allocator(), &spec, 1);
        var same: Shaper = try .init(arena.allocator(), &plain, 1);
        var rng = LayerSpec.rng_of(1);
        var off: f32 = 0;
        for (0..rate / 10) |i| {
            const source = signal.white(&rng);
            const value = bent.next(&spec, source, signal.seconds_at(i));
            try t.expect(std.math.isFinite(value) and @abs(value) < 20);
            off += @abs(value - same.next(&plain, source, signal.seconds_at(i)));
        }
        try t.expectEqual(index > 0, off > 1);
    }
}
