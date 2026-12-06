//! chip recipes of the cicadas

const recipe = @import("recipe.zig");

const pieces_in = recipe.pieces_in;
const tremolo = recipe.tremolo;
const with = recipe.with;
const Seg = recipe.Seg;

const min_note: Seg = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.2,
    .freq = 3300,
    .freq_end = 3900,
    .vol = 0.03,
    .vol_end = 0.06,
    .vibrato_hz = 11,
    .vibrato = 0.02,
};
const min_hum: Seg = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.07,
    .freq = 3300,
    .vol = 0.012,
    .vol_end = 0.012,
    .attack = 0,
};
const min_run = tremolo(min_note, 45, 0.7) ++ [_]Seg{min_hum};
pub const cicada: []const Seg = &(min_run ++ min_run ++ min_run ++ min_run ++ min_run ++ tremolo(.{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 1.1,
    .freq = 3900,
    .freq_end = 3000,
    .vol = 0.06,
    .vibrato_hz = 7,
    .vibrato = 0.03,
    .attack = 0,
}, 35, 0.6));
const sizzle: Seg = .{ .wave = .noise, .dur = 0.6, .freq = 13000, .vol = 0, .soft = 0.5 };
const sizzle_in = with(sizzle, .{ .vol_end = 0.055 });
const sizzle_hold = with(sizzle, .{
    .dur = 1.2,
    .freq = 13500,
    .vol = 0.055,
    .vol_end = 0.05,
    .attack = 0,
});
const sizzle_out = with(sizzle, .{ .dur = 0.5, .vol = 0.05, .attack = 0 });
pub const cicada_abura: []const Seg = &(tremolo(sizzle_in, 25, 0.4) ++
    tremolo(sizzle_hold, 25, 0.4) ++ tremolo(sizzle_out, 25, 0.4));

pub const higurashi: []const Seg = &kana_run();

fn kana_run() [kana_notes * (kana_pieces + 1)]Seg {
    var out: [kana_notes * (kana_pieces + 1)]Seg = undefined;
    inline for (0..kana_notes) |note_index| {
        const note_index_f32: f32 = @floatFromInt(note_index);
        const note: Seg = .{
            .wave = .pulse,
            .duty = 0.25,
            .dur = kana_note_dur,
            .freq = 4700 - note_index_f32 * 60,
            .freq_end = 4300 - note_index_f32 * 60,
            .vol = 0.06 - note_index_f32 * 0.003,
            .vol_end = 0.03 - note_index_f32 * 0.0015,
        };
        const piece = tremolo(note, kana_hz, 0.5);
        for (piece, 0..) |p, i| out[note_index * (kana_pieces + 1) + i] = p;
        out[note_index * (kana_pieces + 1) + kana_pieces] = .{
            .wave = .pulse,
            .dur = 0.04 + note_index_f32 * 0.006,
            .freq = 4300,
            .vol = 0,
        };
    }
    return out;
}

const kana_notes = 12;
const kana_note_dur = 0.1;
const kana_hz = 70;
const kana_pieces = pieces_in(kana_note_dur, kana_hz);
