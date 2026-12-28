//! windows sound out: waveOut behind the alsa calls Audio makes

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const audio_synth = @import("engine:audio/synth.zig");

pub const Pcm = opaque {};

// shortcut: 6 blocks queued, about twice alsa's latency; wasapi if the lag is heard
const queued = 6;
const block_len = audio_synth.block_frames * Mixer.channels;
const wave_mapper = 0xffff_ffff;
const callback_event = 0x50000;
const in_queue = 0x10;

const Format = extern struct {
    tag: u16 = 1,
    channels: u16,
    rate: u32,
    bytes_per_s: u32,
    frame_bytes: u16,
    bits: u16 = 16,
    extra: u16 = 0,
};

const Header = extern struct {
    data: [*]u8,
    len: u32,
    recorded: u32 = 0,
    user: usize = 0,
    flags: u32 = 0,
    loops: u32 = 0,
    next: ?*Header = null,
    reserved: usize = 0,
};

extern "winmm" fn waveOutOpen(
    out: *?*anyopaque,
    device: u32,
    format: *const Format,
    callback: ?*anyopaque,
    instance: usize,
    flags: u32,
) callconv(.winapi) u32;
extern "winmm" fn waveOutPrepareHeader(*anyopaque, *Header, u32) callconv(.winapi) u32;
extern "winmm" fn waveOutUnprepareHeader(*anyopaque, *Header, u32) callconv(.winapi) u32;
extern "winmm" fn waveOutWrite(*anyopaque, *Header, u32) callconv(.winapi) u32;
extern "winmm" fn waveOutReset(*anyopaque) callconv(.winapi) u32;
extern "winmm" fn waveOutClose(*anyopaque) callconv(.winapi) u32;
extern "kernel32" fn CreateEventW(
    attributes: ?*anyopaque,
    manual_reset: i32,
    initial: i32,
    name: ?[*:0]const u16,
) callconv(.winapi) ?*anyopaque;
extern "kernel32" fn WaitForSingleObject(*anyopaque, u32) callconv(.winapi) u32;
extern "kernel32" fn CloseHandle(*anyopaque) callconv(.winapi) i32;

// one device a process
// null: waveOutOpen refused, close has only the event
var handle: ?*anyopaque = null;
var done: *anyopaque = undefined;
var headers: [queued]Header = undefined;
var blocks: [queued][block_len]i16 = undefined;
var next: usize = 0;

pub fn open(out: *?*Pcm, _: [*:0]const u8, _: c_int, _: c_int) callconv(.c) c_int {
    done = CreateEventW(null, 0, 0, null) orelse return -1;
    out.* = @ptrCast(&headers);
    return 0;
}

pub fn set_params(
    _: *Pcm,
    _: c_int,
    _: c_int,
    channels: c_uint,
    rate: c_uint,
    _: c_int,
    _: c_uint,
) callconv(.c) c_int {
    const frame_bytes = channels * @sizeOf(i16);
    const format: Format = .{
        .channels = @intCast(channels),
        .rate = rate,
        .bytes_per_s = rate * frame_bytes,
        .frame_bytes = @intCast(frame_bytes),
    };
    if (waveOutOpen(&handle, wave_mapper, &format, done, 0, callback_event) != 0) return -1;
    for (&headers, &blocks) |*header, *block| {
        header.* = .{ .data = @ptrCast(block), .len = @sizeOf(@TypeOf(block.*)) };
        if (waveOutPrepareHeader(handle.?, header, @sizeOf(Header)) != 0) return -1;
    }
    next = 0;
    return 0;
}

/// blocks until a queued block has played, as alsa's writei does
pub fn writei(_: *Pcm, buf: *const anyopaque, frames: c_ulong) callconv(.c) c_long {
    const header = &headers[next];
    const flags: *volatile u32 = &header.flags;
    var waits: u32 = 0;
    while (flags.* & in_queue != 0) : (waits += 1) {
        if (waits == 10) return -1;
        _ = WaitForSingleObject(done, 100);
    }
    const samples: [*]const i16 = @ptrCast(@alignCast(buf));
    const len = @as(usize, frames) * Mixer.channels;
    @memcpy(blocks[next][0..len], samples[0..len]);
    header.len = @intCast(len * @sizeOf(i16));
    if (waveOutWrite(handle.?, header, @sizeOf(Header)) != 0) return -1;
    next = (next + 1) % queued;
    return @intCast(frames);
}

pub fn recover(_: *Pcm, _: c_int, _: c_int) callconv(.c) c_int {
    return -1;
}

pub fn close(_: *Pcm) callconv(.c) c_int {
    if (handle) |device| {
        _ = waveOutReset(device);
        for (&headers) |*header| _ = waveOutUnprepareHeader(device, header, @sizeOf(Header));
        _ = waveOutClose(device);
        handle = null;
    }
    _ = CloseHandle(done);
    return 0;
}
