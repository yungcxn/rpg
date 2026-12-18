//! the game exe: window, renderer, sound, ctl; the game behind EngineHost.Api (librpg.so in dev)

// a release calls the game in place; a dev build loads librpg.so and swaps it when a build
// rewrites it (kb/design/code.txt dev mode)

const std = @import("std");
const EngineAudio = @import("engine:Audio.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineCtl = @import("engine:Ctl.zig");
const EngineDevReload = @import("engine:dev/Reload.zig");
const EngineHost = @import("engine:Host.zig");
const EnginePlatform = @import("engine:Platform.zig");
const EngineRenderer = @import("engine:Renderer.zig");
const engine_args = @import("engine:args.zig");
const engine_dev_capture = @import("engine:dev/capture.zig");
const engine_dump = @import("engine:dump.zig");
const engine_draw = @import("engine:draw.zig");
const build_options = @import("build_options");
const Options = @import("Options.zig");

// a dev build never compiles the game in: the library holds it
const in_place = if (build_options.dev) struct {} else @import("lib.zig");
const session_align: std.mem.Alignment = .@"64";
const stack_touched = 512 * 1024;

fn crash(err: anyerror) noreturn {
    std.log.err("Crashed: {s}", .{@errorName(err)});
    std.process.exit(1);
}

// a page's first write faults: the frame's stack is written once at load, at the frame's depth
noinline fn touch_stack() void {
    var deep: [stack_touched]u8 = undefined;
    @memset(&deep, 0);
    std.mem.doNotOptimizeAway(&deep);
}

// linux 5.14 (uapi mman-common.h): fill a range's page tables from the page cache
const madv_populate_read = 22;

// a page's first touch faults: a path first run late (a rare move, a new mob) would fault in its
// code mid frame, so the image holding `code` (the exe, the game library) is mapped in at load
fn prefault_image(code: usize) void {
    std.posix.dl_iterate_phdr(code, error{Done}, prefault_if_holding) catch {};
}

fn prefault_if_holding(info: *std.posix.dl_phdr_info, _: usize, code: usize) error{Done}!void {
    const segments = info.phdr[0..info.phnum];
    for (segments) |segment| {
        const start = info.addr + segment.vaddr;
        if (segment.type == .LOAD and code >= start and code < start + segment.memsz) break;
    } else return;
    for (segments) |segment| {
        if (segment.type != .LOAD) continue;
        const end = info.addr + segment.vaddr + segment.memsz;
        const start = std.mem.alignBackward(usize, info.addr + segment.vaddr, std.heap.pageSize());
        _ = std.os.linux.madvise(@ptrFromInt(start), end - start, madv_populate_read);
    }
    return error.Done;
}

fn refuse(comptime fmt: []const u8, args: anytype) noreturn {
    std.log.err(fmt ++ "; {s}", args ++ .{Options.usage});
    std.process.exit(2);
}

// the game behind its entry points: its session memory, and in a dev build the loaded library
const Running = struct {
    api: EngineHost.Api,
    lib: if (build_options.dev) EngineDevReload else void,
    session: []align(64) u8,
    assets: if (build_options.dev) engine_dev_capture.Assets else void,
    serial: u32 = 0,
};

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const gpa = init.gpa;
    const argv = try init.minimal.args.toSlice(arena);
    const options = engine_args.parse(Options, argv[1..]) catch |err| {
        refuse("{s}", .{@errorName(err)});
    };
    if (options.dev_only()) |flag| refuse("{s} is a dev build's (zig build -Ddev)", .{flag});

    var platform = EnginePlatform.init(.{
        .title = try arena.dupeSentinel(u8, options.title, 0),
        .io = init.io,
        .size = .{ options.width, options.height },
        .headless = options.headless,
        .offscreen = init.environ_map.get("RPG_OFFSCREEN") != null,
        .quiet = options.quiet_window,
    }) catch |err| crash(err);
    defer platform.deinit();

    var lib: if (build_options.dev) EngineDevReload else void = undefined;
    if (build_options.dev) lib = EngineDevReload.open(init.io, options.game, 0, null) catch |err| {
        const why = @errorName(err);
        refuse("game library {s}: {s} (zig build install writes it)", .{ options.game, why });
    };
    const api = if (build_options.dev) lib.api else in_place.api;

    var config: engine_draw.Config = undefined;
    api.renderer_config(&config);
    // kb/design/dev.txt: dev builds validate, a timing run (agent/tool/perf.zig) does not
    const validate = build_options.dev and init.environ_map.get("RPG_NO_VALIDATION") == null;
    var renderer = EngineRenderer.init(config, &platform, validate) catch |err| crash(err);
    var tables: EngineAudioMixer.Tables = undefined;
    api.mixer_tables(&tables);
    var audio: EngineAudio = .{};
    audio.start(tables, init.io, options.sound_file);

    var ctl: ?EngineCtl = null;
    if (build_options.dev and options.ctl.len > 0) {
        const path = try arena.dupeSentinel(u8, options.ctl, 0);
        ctl = EngineCtl.init(path) catch |err| crash(err);
    }
    defer if (ctl) |*channel| channel.deinit();

    var host: EngineHost = .{
        .platform = &platform,
        .renderer = &renderer,
        .audio = &audio,
        .ctl = if (ctl) |*channel| channel else null,
        .io = init.io,
        .gpa = gpa,
    };
    defer host.slot.deinit(gpa);
    var running: Running = .{
        .api = api,
        .lib = lib,
        .session = gpa.alignedAlloc(u8, session_align, api.session_size()) catch |err| crash(err),
        .assets = if (build_options.dev) engine_dev_capture.assets(&config.atlases) else {},
    };
    if (!api.init(running.session.ptr, &host, &options)) std.process.exit(2);
    touch_stack();
    prefault_image(@intFromPtr(&main));
    if (build_options.dev) prefault_image(@intFromPtr(api.frame));

    while (!platform.poll() and !running.api.quit(running.session.ptr)) {
        if (build_options.dev) {
            const asked = host.reload_asked;
            host.reload_asked = false;
            const watched = !options.no_watch;
            if (asked or (watched and running.lib.changed(init.io, platform.seconds()))) {
                const reply = swap(&running, &host, &options);
                if (std.mem.startsWith(u8, reply, "err")) running.lib.refuse();
                if (!asked) {
                    std.log.info("{s}", .{reply});
                } else if (host.ctl) |channel| channel.reply(reply);
            }
        }
        if (!running.api.frame(running.session.ptr, &host)) crash(error.RenderFailed);
    }

    running.api.finish(running.session.ptr);
    gpa.free(running.session);
    try renderer.deinit();
    // the mix thread reads the library's sound tables: it stops before the library goes
    audio.stop();
    if (build_options.dev) running.lib.close();
}

var reply_buf: [256]u8 = undefined;

// the running game into a newly built library: its state dumped, a fresh session in the new
// code loaded from it, the atlases re-uploaded when the art changed; a refusal keeps the old
fn swap(running: *Running, host: *EngineHost, options: *const Options) []const u8 {
    const started = host.platform.seconds();
    running.serial += 1;
    const serial = running.serial;
    var next = EngineDevReload.open(host.io, options.game, serial, &running.lib) catch |err| {
        return switch (err) {
            error.EngineChanged => "err reload: the exe's engine changed (window, renderer, " ++
                "audio or a type both sides share): restart",
            else => print("err reload: {s}", .{@errorName(err)}),
        };
    };
    var bytes: EngineHost.Bytes = .{};
    defer bytes.deinit(host.gpa);
    if (!running.api.keep(running.session.ptr, host, &bytes)) {
        next.close();
        return "err reload: out of memory for the dump";
    }
    const session = host.gpa.alignedAlloc(u8, session_align, next.api.session_size()) catch {
        next.close();
        return "err reload: out of memory for the session";
    };
    var fresh = options.*;
    fresh.record = "";
    fresh.give = "";
    var report: engine_dump.Report = .{};
    if (!next.api.init(session.ptr, host, &fresh) or
        !next.api.put_back(session.ptr, host, &bytes, &report))
    {
        host.gpa.free(session);
        next.close();
        return "err reload: the new library refused the state (logged)";
    }
    var config: engine_draw.Config = undefined;
    next.api.renderer_config(&config);
    const assets = engine_dev_capture.assets(&config.atlases);
    const tinted = !std.meta.eql(config.tints, host.renderer.tints);
    const art = tinted or !std.mem.eql(u64, &assets, &running.assets);
    if (art) host.renderer.reload_art(config) catch |err| crash(err);
    running.api.finish(running.session.ptr);
    host.gpa.free(running.session);
    running.lib.close();
    running.* = .{
        .api = next.api,
        .lib = next,
        .session = session,
        .assets = assets,
        .serial = running.serial,
    };
    prefault_image(@intFromPtr(next.api.frame));
    const ms = (host.platform.seconds() - started) * 1000;
    return print("ok reload ms={d:.0} art={d} added={d} gone={d} retyped={d}", .{
        ms, @intFromBool(art), report.added, report.gone, report.retyped,
    });
}

fn print(comptime fmt: []const u8, args: anytype) []const u8 {
    return std.fmt.bufPrint(&reply_buf, fmt, args) catch &reply_buf;
}

test {
    _ = @import("sim.zig");
    _ = @import("lib.zig");
}

test "every src/game file's tests are compiled" {
    const engine_dev_test_reach = @import("engine:dev/test_reach.zig");
    try engine_dev_test_reach.check(@import("builtin").test_functions, "src/game", &.{});
}
