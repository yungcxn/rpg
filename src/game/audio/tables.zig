//! what the game hands a mixer once: its sounds and calls by id, its beds

const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const sfx = @import("sfx.zig");
const ambience_call_ids = @import("ambience/call_ids.zig");
const ambience_beds = @import("ambience/beds.zig");

/// at unit volume, as tools and tests measure the mix
pub const all: EngineAudioMixer.Tables = .{
    .clips = &sfx.clips,
    .calls = &ambience_call_ids.table,
    .beds = &ambience_beds.beds.values,
};

/// what the game plays: all of it at the master volume
pub const played: EngineAudioMixer.Tables = .{
    .clips = all.clips,
    .calls = all.calls,
    .beds = all.beds,
    .volume = sfx.volume,
};

/// sounds and calls without the beds under them (a voice or a mob heard alone)
pub const no_beds: EngineAudioMixer.Tables = .{
    .clips = &sfx.clips,
    .calls = &ambience_call_ids.table,
};
