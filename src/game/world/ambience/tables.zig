//! what the game hands a mixer once: its sounds and calls by id, its beds

const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const call_ids = @import("call_ids.zig");
const beds = @import("beds.zig");

/// at unit volume, as tools and tests measure the mix
pub const all: EngineAudioMixer.Tables = .{
    .clips = &audio_sfx.bank.clips,
    .calls = &call_ids.table,
    .beds = &beds.beds.values,
};

/// what the game plays: all of it at the master volume
pub const played: EngineAudioMixer.Tables = .{
    .clips = all.clips,
    .calls = all.calls,
    .beds = all.beds,
    .volume = audio_sfx.volume,
};

/// sounds and calls without the beds under them (a voice or a mob heard alone)
pub const no_beds: EngineAudioMixer.Tables = .{
    .clips = &audio_sfx.bank.clips,
    .calls = &call_ids.table,
};
