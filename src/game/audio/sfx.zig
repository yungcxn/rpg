//! the sound effects: chip voices rendered at build time into one embedded file

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const panning = @import("engine:audio/panning.zig");
const audio_synth = @import("engine:audio/synth.zig");

pub const Set = std.EnumSet(recipe.Id);
// a world px offset this far to the side pans as far as sounds go (`widest`)
const pan_px = 140.0;
pub const widest = 0.8;
// about 3 db down (the user 2026-12-12: "the game overall is really loud")
pub const volume = 0.7;

// `dx` world px right of the listener; -`side` hard left to `side` hard right
pub fn pan_of(dx: f32) i8 {
    return panning.of_offset(dx, pan_px, widest);
}

// a source this near sounds full, past `hear_px` it is gone (a squared fall between)
const near_px = 96.0;
pub const hear_px = 288.0;

pub fn gain_of(distance: f32) u8 {
    const nearness = std.math.clamp((hear_px - distance) / (hear_px - near_px), 0, 1);
    return Mixer.gain_of(nearness * nearness);
}

test "gain: full up close, falling with the distance, gone past hear_px" {
    try std.testing.expectEqual(@as(u8, Mixer.full), gain_of(0));
    try std.testing.expectEqual(@as(u8, Mixer.full), gain_of(near_px));
    try std.testing.expect(gain_of(150) > gain_of(200) and gain_of(200) > 0);
    try std.testing.expectEqual(@as(u8, 0), gain_of(hear_px));
}

test "pan: middle at the listener, sides grow with the offset, capped" {
    try std.testing.expectEqual(@as(i8, 0), pan_of(0));
    try std.testing.expect(pan_of(-40) < 0 and pan_of(40) > 0);
    try std.testing.expectEqual(pan_of(1000), -pan_of(-1000));
    try std.testing.expectEqual(
        @as(i8, @intFromFloat(@round(widest * panning.side))),
        pan_of(1000),
    );
}

/// clips for the mixer, decoded samples for the tests and tools
pub const bank = @import("engine:audio/bank.zig").Of(
    recipe.Id,
    &recipe.offsets,
    &recipe.widths,
    @embedFile("sfx_adpcm"),
);

test "every sound has samples, all short but thunder and what is named here" {
    for (std.enums.values(recipe.Id)) |sound| {
        const count = bank.decoded(sound).len;
        const long = switch (sound) {
            .thunder, .thunder_near, .tripod_wake, .lightning_strike, .glove_cut_in => true,
            .ogre_blow_3, .ogre_blow_4, .cobra_death, .demon_cold => true,
            .suit_choke_1, .suit_choke_2, .suit_choke_3 => true,
            // his fire burns as long as it is seen, the wind blows as long as his coat changes
            .boot_strike, .boot_catch, .boot_through => true,
            .level_up_2, .level_up_3, .level_up_4, .level_up_5 => true,
            .cyborg_iron_burst_great_1, .cyborg_iron_burst_great_2 => true,
            .cyborg_iron_burst_great_3 => true,
            .cyborg_punch_load3_hold, .cyborg_punch_load4_hold, .cyborg_punch_load5_hold => true,
            .cyborg_umbrella_open_hold => true,
            .flag_run_hold_1, .flag_run_hold_2, .flag_run_hold_3 => true,
            .flag_charge_stage1_hold_1, .flag_charge_stage1_hold_2 => true,
            .flag_charge_stage1_hold_3, .flag_charge_stage2_hold_2 => true,
            .flag_charge_stage2_hold_3, .flag_charge_stage3_hold_3 => true,
            else => false,
        };
        const most: usize =
            if (long) audio_synth.rate * 3 else audio_synth.rate * 11 / 10;
        try std.testing.expect(count > 0 and count < most);
    }
}

test "held notes play at their pitch: goertzel power beats a semitone either side" {
    const Meter = @import("engine:dev/Meter.zig");
    const Note = struct { sound: recipe.Id, from: f32, to: f32, hz: f32 };
    const notes = [_]Note{
        .{ .sound = .pickup, .from = 0.06, .to = 0.3, .hz = recipe.c6 * 1.335 },
        .{ .sound = .bag_open, .from = 0, .to = 0.04, .hz = recipe.a5 },
        .{ .sound = .bag_open, .from = 0.04, .to = 0.11, .hz = recipe.e6 },
        .{ .sound = .bag_close, .from = 0, .to = 0.04, .hz = recipe.e6 },
        .{ .sound = .bag_close, .from = 0.04, .to = 0.11, .hz = recipe.a5 },
        .{ .sound = .respawn, .from = 0, .to = 0.08, .hz = 660 },
        .{ .sound = .respawn, .from = 0.08, .to = 0.16, .hz = 440 },
        .{ .sound = .respawn, .from = 0.24, .to = 0.44, .hz = 880 },
        .{ .sound = .drip, .from = 0.03, .to = 0.05, .hz = 3000 },
        .{ .sound = .crab_clink, .from = 0.02, .to = 0.2, .hz = 1175 },
        .{ .sound = .cyborg_charge, .from = 0.39, .to = 0.5, .hz = 784 },
        .{ .sound = .cyborg_saber_1, .from = 0.13, .to = 0.24, .hz = 176 },
        .{ .sound = .cyborg_saber_3, .from = 0.4, .to = 0.6, .hz = 109 },
        .{ .sound = .cyborg_punch_2, .from = 0.09, .to = 0.15, .hz = 760 },
        .{ .sound = .cyborg_punch_3, .from = 0.41, .to = 0.55, .hz = 520 },
        .{ .sound = .cyborg_punch_5, .from = 0.92, .to = 1.05, .hz = 330 },
    };
    // the shortest note (drip, 20 ms) still clears it
    const least_margin = 8;
    for (notes) |note| {
        const from: usize = @intFromFloat(note.from * audio_synth.rate);
        const to: usize = @intFromFloat(note.to * audio_synth.rate);
        const part = bank.decoded(note.sound)[from..to];
        const margin = Meter.pitch_margin(part, note.hz, audio_synth.rate);
        try std.testing.expect(margin > least_margin);
    }
}

// the ms into a sound each click is counted at (fed in 1 ms blocks; the meter judges a block
// once the blocks after it are in, so a count lands a few ms late)
fn print_clicks_at(samples: []const i16, silence: []const i16) void {
    const Meter = @import("engine:dev/Meter.zig");
    const block = audio_synth.rate / 1000;
    var meter: Meter = .init(audio_synth.rate, 1);
    meter.add(silence);
    var counted: u64 = 0;
    var at: usize = 0;
    while (at < samples.len + silence.len) : (at += block) {
        const end = @min(at + block, samples.len);
        if (at < samples.len) meter.add(samples[at..end]) else meter.add(silence[0..block]);
        const now = meter.result().clicks;
        if (now > counted) std.debug.print(" {d}", .{at / block});
        counted = now;
    }
    std.debug.print("\n", .{});
}

test "every sound is click free by the meter, its tail into silence too, the crackle capped" {
    const Meter = @import("engine:dev/Meter.zig");
    const silence: [audio_synth.rate / 50]i16 = @splat(0);
    var clicking: usize = 0;
    for (std.enums.values(recipe.Id)) |sound| {
        // low clocked noise steps (the change, rumble) read as lone clicks to the meter; the user
        // wants the crackle (2026-12-03), capped at its decoded count (2026-12-18)
        const crackle: u64 = switch (sound) {
            .morph_in => 5,
            .thunder => 4,
            .thunder_near => 19,
            // folds of a big throat slam shut one by one, bones knock: the voices he picked by
            // ear (2026-12-24), each at its count
            .ogre_notice => 22,
            .ogre_belly, .ogre_belly_b, .ogre_blow_3 => 5,
            .ogre_blow_4 => 6,
            .ogre_throw, .ogre_blow_2, .ogre_sinks => 1,
            .cobra_coil_4, .cobra_bare_b => 2,
            .cobra_glide_4, .cobra_bare, .cobra_death => 1,
            .demon_bursts => 7,
            .demon_lit_5 => 4,
            .demon_lit_4, .demon_hurl_c => 3,
            .demon_lit_3, .demon_gather, .demon_hurl_b => 1,
            // the click that runs along the staff as it leaps, picked by ear (2026-12-24)
            .cyborg_staff_jump_3 => 1,
            // the coil's arcs snap, picked by ear (2026-12-24)
            .cyborg_iron_forged_3 => 25,
            .cyborg_iron_set_3 => 2,
            .cyborg_iron_line_3, .cyborg_iron_load1_3 => 1,
            // the field driven hard as a blow bursts on it, picked by ear (2026-12-24)
            .cyborg_umbrella_last_great_2 => 5,
            .cyborg_umbrella_last_great_3 => 4,
            .cyborg_umbrella_hit3_3 => 2,
            .cyborg_umbrella_hit3_3_b => 1,
            .cyborg_umbrella_blocked_2, .cyborg_umbrella_blocked_3 => 1,
            // hard fronts of the flag's dry things, picked by ear (2026-12-24)
            .flag_charge_stage2_3, .flag_skull_off1_2, .flag_rise_pike_2 => 1,
            .flag_crew_cut_2, .flag_go_rags_2 => 1,
            else => 0,
        };
        var meter: Meter = .init(audio_synth.rate, 1);
        meter.add(&silence);
        meter.add(bank.decoded(sound));
        meter.add(&silence);
        const clicks = meter.result().clicks;
        if (clicks <= crackle) continue;
        std.debug.print("{t}: {d} clicks, ms:", .{ sound, clicks });
        print_clicks_at(bank.decoded(sound), &silence);
        clicking += 1;
    }
    try std.testing.expectEqual(0, clicking);
}

const snr_floor_db = 21.0;
const arcs_floor_db = 20.0;

test "every sound survives the codec: snr against its render above the floor" {
    const gpa = std.testing.allocator;
    var worst: f64 = std.math.inf(f64);
    @setEvalBranchQuota(10_000);
    for (std.enums.values(recipe.Id)) |sound| {
        const made = recipe.sounds.get(sound);
        const pcm = try gpa.alloc(i16, made.samples());
        defer gpa.free(pcm);
        const mix = try gpa.alloc(f32, pcm.len);
        defer gpa.free(mix);
        try made.render(gpa, mix, pcm);
        var signal: f64 = 0;
        var noise: f64 = 0;
        for (pcm, bank.decoded(sound)) |rendered, coded| {
            const sample: f64 = @floatFromInt(rendered);
            const err = sample - @as(f64, @floatFromInt(coded));
            signal += sample * sample;
            noise += err * err;
        }
        const snr = 10 * std.math.log10(signal / @max(noise, 1));
        // nothing but arcs: noise to the codec, its error under the snaps
        const arcs = sound == .cyborg_iron_spark_1 or sound == .cyborg_iron_spark_2 or
            sound == .cyborg_iron_spark_3;
        if (arcs and snr > arcs_floor_db) continue;
        if (snr <= snr_floor_db) std.debug.print("{t}: snr {d:.1} db\n", .{ sound, snr });
        worst = @min(worst, snr);
    }
    try std.testing.expect(worst > snr_floor_db);
}

test {
    _ = @import("test_mix.zig");
}
