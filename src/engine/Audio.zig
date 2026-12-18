//! sound out through alsa loaded at run time, or into a file: a mix thread fed lock free

const std = @import("std");
const AudioMixer = @import("engine:audio/Mixer.zig");
const audio_maker_call = @import("engine:audio/maker/call.zig");
const perf = @import("engine:perf.zig");
const audio_synth = @import("engine:audio/synth.zig");
const audio_maker_bed = @import("engine:audio/maker/bed.zig");

const Audio = @This();

// FIXME perf: the alsa buffer is 5 blocks kept full: a sound pushed in a tick reaches the speaker
//   40-48 ms later; decided (the user 2026-12-18, kb/design/game.txt): ~16-24 ms
//   fix: once the xrun counter (FIXME in run) shows zero xruns under a zig build, set 16-24 ms;
//   back to 40 ms if it crackles
//   gain: ~20 ms from a hit to its sound; feel, not cpu
const latency_us = 40_000;
const queue_len = 32;
const call_queue_len = 16;
const delay_step_ms = 2;

const Pcm = opaque {};
const stream_playback = 0;
const format_s16_le = 2;
const access_rw_interleaved = 3;
const Api = struct {
    open: *const fn (*?*Pcm, [*:0]const u8, c_int, c_int) callconv(.c) c_int,
    set_params: *const fn (*Pcm, c_int, c_int, c_uint, c_uint, c_int, c_uint) callconv(.c) c_int,
    writei: *const fn (*Pcm, *const anyopaque, c_ulong) callconv(.c) c_long,
    recover: *const fn (*Pcm, c_int, c_int) callconv(.c) c_int,
    close: *const fn (*Pcm) callconv(.c) c_int,
};

const Played = struct { sound: u16, gain: u8, pan: i8, pitch: i8 };

// what the game thread asks the mix thread between two blocks: the mixer copied out, or taken in
const Trade = enum(u8) { none, copy_out, take_in };

lib: ?std.DynLib = null,
api: Api = undefined,
pcm: ?*Pcm = null,
thread: ?std.Thread = null,
quit: std.atomic.Value(bool) = .init(false),
// FIXME perf: false sharing (measured offsets): played head and tail share a line, as do calls head
//   and tail; bed_level and room (the game writes them every tick) share a line with quit, trade
//   and mixing (the mix thread reads them every block); mixed_ns (game swaps every frame, mix
//   thread adds every block) shares one with mixer.bed_level and mixer.clip; rules.txt: the audio
//   thread shares no written cache line
//   fix: group the game written and the mix written fields in separate align(64) groups; a Ring's
//   head and tail each on its own line with a cached copy of the other (Rigtorp)
//   gain: none measurable at these rates; rule conformance; do it with the counters above
played: Ring(Played, queue_len) = .{},
calls: Ring(audio_maker_call.Event, call_queue_len) = .{},
bed_level: [audio_maker_bed.max]std.atomic.Value(u32) = @splat(.init(0)),
room: std.atomic.Value(u32) = .init(pack_room(.{})),
mixer: AudioMixer = .{},
trade: std.atomic.Value(Trade) = .init(.none),
trade_slot: ?*AudioMixer = null,
// the mix thread runs: false once it returns (stopped, or the device lost)
mixing: std.atomic.Value(bool) = .init(false),
// the mix thread's time since a frame last took it (the frame's audio lap)
mixed_ns: std.atomic.Value(u64) = .init(0),
// where the mix goes instead of the device: raw s16 stereo at synth.rate, written at the pace a
// device would take it (ctl's test games: the desktop never hears them)
sink: ?Sink = null,

const Sink = struct { io: std.Io, file: std.Io.File, started_ns: u64, frames: u64 = 0 };

/// sound_file: the mix goes there instead of the device ("" plays it)
pub fn start(self: *Audio, tables: AudioMixer.Tables, io: std.Io, sound_file: []const u8) void {
    self.* = .{ .mixer = .init(tables) };
    if (sound_file.len > 0) return self.start_sink(io, sound_file);
    var lib = std.DynLib.open("libasound.so.2") catch {
        std.log.info("audio: no libasound.so.2, sound off", .{});
        return;
    };
    inline for (comptime std.meta.fieldNames(Api)) |name| {
        @field(self.api, name) = lib.lookup(@FieldType(Api, name), "snd_pcm_" ++ name) orelse
            return lib.close();
    }
    var pcm: ?*Pcm = null;
    if (self.api.open(&pcm, "default", stream_playback, 0) < 0 or pcm == null) {
        std.log.info("audio: no sound device, sound off", .{});
        return lib.close();
    }
    const fmt = format_s16_le;
    const access = access_rw_interleaved;
    const stereo = AudioMixer.channels;
    if (self.api.set_params(pcm.?, fmt, access, stereo, audio_synth.rate, 1, latency_us) < 0) {
        std.log.info(
            "audio: device refused 16 bit stereo at {d} hz, sound off",
            .{audio_synth.rate},
        );
        _ = self.api.close(pcm.?);
        return lib.close();
    }
    self.lib = lib;
    self.pcm = pcm;
    std.log.info("audio: on, alsa default, {d} hz stereo", .{audio_synth.rate});
    self.spawn();
}

fn start_sink(self: *Audio, io: std.Io, path: []const u8) void {
    const file = std.Io.Dir.cwd().createFile(io, path, .{}) catch |err| {
        std.log.info("audio: {s} ({s}), sound off", .{ path, @errorName(err) });
        return;
    };
    self.sink = .{ .io = io, .file = file, .started_ns = perf.now() };
    std.log.info("audio: into {s}, raw s16 stereo {d} hz, none on the device", .{
        path,
        audio_synth.rate,
    });
    self.spawn();
}

fn spawn(self: *Audio) void {
    self.mixing.store(true, .release);
    self.thread = std.Thread.spawn(.{}, run, .{self}) catch {
        self.mixing.store(false, .release);
        self.stop();
        return;
    };
}

pub fn stop(self: *Audio) void {
    self.quit.store(true, .release);
    if (self.thread) |thread| thread.join();
    self.thread = null;
    if (self.sink) |s| s.file.close(s.io);
    self.sink = null;
    if (self.pcm) |pcm| _ = self.api.close(pcm);
    self.pcm = null;
    if (self.lib) |*lib| lib.close();
    self.lib = null;
}

/// the mix thread's time since the last call, for the frame's laps
pub fn take_mixed_ns(self: *Audio) u64 {
    return self.mixed_ns.swap(0, .monotonic);
}

pub fn play(self: *Audio, sound: u16, gain: u8, pan: i8, pitch: i8) void {
    if (self.thread == null) return;
    self.played.push(.{ .sound = sound, .gain = gain, .pan = pan, .pitch = pitch });
}

/// the mixer as it plays now into `out`, copied between two blocks (a state dump)
pub fn snapshot(self: *Audio, out: *AudioMixer) void {
    self.trade_with(out, .copy_out);
}

/// the mix goes on from `in` at the next block (a state load)
pub fn adopt(self: *Audio, in: *AudioMixer) void {
    self.trade_with(in, .take_in);
}

// waits at most a block for the mix thread; with none running the copy is direct
fn trade_with(self: *Audio, slot: *AudioMixer, ask: Trade) void {
    if (self.mixing.load(.acquire)) {
        self.trade_slot = slot;
        self.trade.store(ask, .release);
        while (self.trade.load(.acquire) != .none and self.mixing.load(.acquire)) {
            std.Thread.yield() catch {};
        }
        if (self.trade.load(.acquire) == .none) return;
        self.trade.store(.none, .release);
    }
    switch (ask) {
        .none => {},
        .copy_out => slot.* = self.mixer,
        .take_in => self.mixer = slot.*,
    }
}

pub fn play_call(self: *Audio, e: audio_maker_call.Event) void {
    if (self.thread == null) return;
    self.calls.push(e);
}

// FIXME perf: set_levels and set_room store every tick even when unchanged, bouncing the line the
//   mix thread reads (the false sharing FIXME above `played`)
//   fix: store only on a change
//   gain: not measurable; rule conformance
pub fn set_levels(self: *Audio, levels: *const [audio_maker_bed.max]AudioMixer.Level) void {
    for (levels, &self.bed_level) |l, *a| a.store(pack_level(l), .monotonic);
}

fn pack_level(l: AudioMixer.Level) u32 {
    return @as(u32, l.gain) | @as(u32, @as(u8, @bitCast(l.pan))) << 8 | @as(u32, l.drive) << 16;
}

pub fn set_room(self: *Audio, r: AudioMixer.Room) void {
    self.room.store(pack_room(r), .monotonic);
}

fn byte(share: f32) u32 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * 255));
}

fn share_of(packed_byte: u32) f32 {
    return @as(f32, @floatFromInt(packed_byte & 0xff)) / 255;
}

fn pack_room(r: AudioMixer.Room) u32 {
    const delay: u32 = @intFromFloat(@round(std.math.clamp(r.delay_ms / delay_step_ms, 0, 255)));
    return delay | byte(r.feedback) << 8 | byte(r.wet) << 16 | byte(r.damp) << 24;
}

fn unpack_room(v: u32) AudioMixer.Room {
    return .{
        .delay_ms = @floatFromInt((v & 0xff) * delay_step_ms),
        .feedback = share_of(v >> 8),
        .wet = share_of(v >> 16),
        .damp = share_of(v >> 24),
    };
}

// a block into the file, then the wait until a device would want the next; false: lost
fn sink_write(s: *Sink, buf: []const i16) bool {
    s.file.writeStreamingAll(s.io, std.mem.sliceAsBytes(buf)) catch {
        std.log.info("audio: sound file lost, sound off", .{});
        return false;
    };
    s.frames += buf.len / AudioMixer.channels;
    const due = s.started_ns + s.frames * std.time.ns_per_s / audio_synth.rate;
    const now = perf.now();
    if (due > now) s.io.sleep(.fromNanoseconds(due - now), .awake) catch {};
    return true;
}

// FIXME perf: the mix thread runs SCHED_OTHER: under a build at load 20-30 it can miss its 8 ms
//   block; ulimit -r is 0 here and the user is not in @pipewire, so a plain SCHED_FIFO fails with
//   EPERM; rtkit-daemon is active
//   fix: measure first (the xrun counter FIXME below, a perf scene while a zig build runs); then
//   set RLIMIT_RTTIME (at most rtkit's 200 ms, std.os.linux.setrlimit .RTTIME), ask rtkit
//   MakeThreadRealtime over /run/dbus/system_bus_socket (a minimal d-bus message, no new
//   dependency: the user's call if it needs libdbus), SCHED_FIFO with RESET_ON_FORK, and fall back
//   silently to normal
//   gain: no xruns while the user builds; unproven until the counter shows xruns
fn run(self: *Audio) void {
    // FIXME perf: the mix thread never sets mxcsr ftz|daz (no mxcsr anywhere in src): the echo
    //   (feedback 0.35, Mixer.zig) and its damp low pass decay into denormals ~8 s after the last
    //   sound in a quiet scene; measured (probe/audio bench): a tail block 31 us against 2.3 us
    //   (13x), max 41 us against 7.7 us flushed; debug 57 against 14 us
    //   fix: first thing in run: stmxcsr, or in 0x8040 (ftz | daz), ldmxcsr (x86_64 inline asm with
    //   a memory operand that also builds in debug); comptime only on x86_64; output identical
    //   (anything under 0.5 rounds to 0 in i16); the headless golden runner mixes on its own
    //   thread: set it there too (one shared helper in engine/audio, rules.txt: float feedback
    //   paths run flush to zero)
    //   gain: removes the 13x tail blocks; a sound_tail perf scene (agent/tool/perf.zig scenes
    //   FIXME) shows it as the worst block
    defer self.mixing.store(false, .release);
    var buf: [audio_synth.block_frames * AudioMixer.channels]i16 = undefined;
    while (!self.quit.load(.acquire)) {
        const ask = self.trade.load(.acquire);
        switch (ask) {
            .none => {},
            .copy_out => self.trade_slot.?.* = self.mixer,
            .take_in => self.mixer = self.trade_slot.?.*,
        }
        if (ask != .none) self.trade.store(.none, .release);
        while (self.played.pop()) |p| self.mixer.play(p.sound, p.gain, p.pan, p.pitch);
        while (self.calls.pop()) |e| self.mixer.play_call(e);
        for (&self.mixer.bed_level, &self.bed_level) |*level, *packed_level| {
            const word = packed_level.load(.monotonic);
            level.* = .{
                .gain = @truncate(word),
                .pan = @bitCast(@as(u8, @truncate(word >> 8))),
                .drive = @truncate(word >> 16),
            };
        }
        self.mixer.room = unpack_room(self.room.load(.monotonic));
        // FIXME perf: the audio lap is the sum of the blocks since the last frame (mixed_ns), so no
        //   per block max or p99 exists (kb/perf.txt: the worst block counts), and no failure is
        //   counted: an underrun goes through recover() silently, a short write is ignored, a full
        //   Ring drops a push silently, play_call with no free voice is silent, Mixer.start steals
        //   a voice silently
        //   fix: atomics on Audio (each on the mix thread's own line, see the false sharing FIXME
        //   above `played`): worst_block_ns via fetchMax, blocks, xruns, short_writes, ring_drops,
        //   stolen_voices, and the worst gap between block starts (past ~32 ms the device ran dry);
        //   take_worst_ns beside take_mixed_ns; ctl perf prints audio_block=avg/max and the
        //   counters, agent/tool/perf.zig fails a worst block past 25 % of the 8 ms deadline or any
        //   xrun
        //   gain: the measure for the denormal, rtkit and adpcm fixes; xruns under a build become
        //   visible
        const started = perf.now();
        self.mixer.mix(&buf);
        _ = self.mixed_ns.fetchAdd(perf.now() - started, .monotonic);
        if (self.sink) |*s| {
            if (!sink_write(s, &buf)) return;
            continue;
        }
        const pcm = self.pcm.?;
        const wrote = self.api.writei(pcm, &buf, audio_synth.block_frames);
        if (wrote < 0 and self.api.recover(pcm, @intCast(wrote), 1) < 0) {
            std.log.info("audio: device lost, sound off", .{});
            return;
        }
    }
}

test "a silent audio drops sounds without blocking" {
    var a: Audio = .{};
    for (0..100) |_| a.play(0, AudioMixer.full, 0, 0);
    a.stop();
}

test "with no mix thread a snapshot and an adopt copy the mixer directly" {
    var a: Audio = .{};
    a.mixer.volume = 0.25;
    var copy: AudioMixer = .{};
    a.snapshot(&copy);
    try std.testing.expectEqual(@as(f32, 0.25), copy.volume);
    copy.volume = 0.5;
    a.adopt(&copy);
    try std.testing.expectEqual(@as(f32, 0.5), a.mixer.volume);
}

test "the room survives its packing within a step" {
    const t = std.testing;
    const r: AudioMixer.Room = .{ .delay_ms = 170, .feedback = 0.5, .wet = 0.35, .damp = 0.3 };
    const back = unpack_room(pack_room(r));
    try t.expectApproxEqAbs(r.delay_ms, back.delay_ms, delay_step_ms);
    try t.expectApproxEqAbs(r.feedback, back.feedback, 0.01);
    try t.expectApproxEqAbs(r.wet, back.wet, 0.01);
    try t.expectApproxEqAbs(r.damp, back.damp, 0.01);
}

// a lock free queue from the game thread to the mix thread; a push to a full one drops
fn Ring(comptime T: type, comptime len: u32) type {
    return struct {
        const Self = @This();

        items: [len]T = undefined,
        head: std.atomic.Value(u32) = .init(0),
        tail: std.atomic.Value(u32) = .init(0),

        /// the producer's side
        pub fn push(self: *Self, item: T) void {
            const h = self.head.load(.monotonic);
            if (h -% self.tail.load(.acquire) == len) return;
            self.items[h % len] = item;
            self.head.store(h +% 1, .release);
        }

        /// the consumer's side: the oldest item, null when empty
        pub fn pop(self: *Self) ?T {
            const t = self.tail.load(.monotonic);
            if (t == self.head.load(.acquire)) return null;
            const item = self.items[t % len];
            self.tail.store(t +% 1, .release);
            return item;
        }
    };
}

test "Ring: oldest first, a full one drops the push, the counters wrap" {
    var r: Ring(u8, 2) = .{};
    r.head = .init(std.math.maxInt(u32));
    r.tail = .init(std.math.maxInt(u32));
    r.push(1);
    r.push(2);
    r.push(3);
    try std.testing.expectEqual(1, r.pop());
    try std.testing.expectEqual(2, r.pop());
    try std.testing.expectEqual(null, r.pop());
}
