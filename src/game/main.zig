//! the game exe: window, renderer, sound, ctl; the game behind EngineHost.Api (librpg.so in dev)

// a release calls the game in place; a dev build loads librpg.so and swaps it when a build
// rewrites it (kb/design/code.txt dev mode)

const std = @import("std");
const Audio = @import("engine:Audio.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Ctl = @import("engine:Ctl.zig");
const Reload = @import("engine:dev/Reload.zig");
const Host = @import("engine:Host.zig");
const Platform = @import("engine:Platform.zig");
const Renderer = @import("engine:Renderer.zig");
const engine_args = @import("engine:args.zig");
const capture = @import("engine:dev/capture.zig");
const dump = @import("engine:dump.zig");
const draw = @import("engine:draw.zig");
const build_options = @import("build_options");
const Options = @import("Options.zig");

// windows never reloads: its dev build calls the game in place, as a release does
const reloads = build_options.dev and @import("builtin").os.tag != .windows;
// a reloading build never compiles the game in: the library holds it
const in_place = if (reloads) struct {} else @import("lib.zig");
const session_align: std.mem.Alignment = .@"64";

fn crash(err: anyerror) noreturn {
    std.log.err("Crashed: {s}", .{@errorName(err)});
    std.process.exit(1);
}

// a page's first write faults: the frame's stack is written once at load, at the frame's depth
noinline fn touch_stack() void {
    var deep: [Host.stack_touched]u8 = undefined;
    @memset(&deep, 0);
    std.mem.doNotOptimizeAway(&deep);
}

// linux 5.14 (uapi mman-common.h): fill a range's page tables from the page cache
const madv_populate_read = 22;

// a page's first touch faults: a path first run late (a rare move, a new mob) would fault in its
// code mid frame, so the image holding `code` (the exe, the game library) is mapped in at load
fn prefault_image(code: usize) void {
    if (@import("builtin").os.tag != .linux) return;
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
    api: Host.Api,
    lib: if (reloads) Reload else void,
    session: []align(64) u8,
    assets: if (build_options.dev) capture.Assets else void,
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

    var platform = Platform.init(.{
        .title = try arena.dupeSentinel(u8, options.title, 0),
        .io = init.io,
        .size = .{ options.width, options.height },
        .headless = options.headless,
        .offscreen = init.environ_map.get("RPG_OFFSCREEN") != null,
        .quiet = options.quiet_window,
    }) catch |err| crash(err);
    defer platform.deinit();

    var lib: if (reloads) Reload else void = undefined;
    if (reloads) lib = Reload.init(init.io, options.game, 0, null) catch |err| {
        const why = @errorName(err);
        refuse("game library {s}: {s} (zig build install writes it)", .{ options.game, why });
    };
    const api = if (reloads) lib.api else in_place.api;

    var config: draw.Config = undefined;
    api.renderer_config(&config);
    // kb/design/dev.txt: dev builds validate, a timing run (agent/tool/perf.zig) does not
    const validate = build_options.dev and init.environ_map.get("RPG_NO_VALIDATION") == null;
    var renderer = Renderer.init(&config, &platform, validate) catch |err| crash(err);
    var tables: Mixer.Tables = undefined;
    api.mixer_tables(&tables);
    var audio: Audio = .{};
    audio.start(tables, init.io, options.sound_file);

    var ctl: ?Ctl = null;
    if (build_options.dev and options.ctl.len > 0) {
        const path = try arena.dupeSentinel(u8, options.ctl, 0);
        ctl = Ctl.init(path) catch |err| crash(err);
    }
    defer if (ctl) |*channel| channel.deinit();

    var host: Host = .{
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
        .assets = if (build_options.dev) capture.assets(&config) else {},
    };
    if (!api.init(running.session.ptr, &host, &options)) std.process.exit(2);
    touch_stack();
    prefault_image(@intFromPtr(&main));
    if (build_options.dev) prefault_image(@intFromPtr(api.frame));

    while (!platform.poll() and !running.api.quit(running.session.ptr)) {
        if (reloads) {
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
    if (reloads) running.lib.deinit();
}

var reply_buf: [256]u8 = undefined;

// the running game into a newly built library: its state dumped, a fresh session in the new
// code loaded from it, the atlases re-uploaded when the art changed; a refusal keeps the old
fn swap(running: *Running, host: *Host, options: *const Options) []const u8 {
    const started = host.platform.seconds();
    running.serial += 1;
    const serial = running.serial;
    var next = Reload.init(host.io, options.game, serial, &running.lib) catch |err| {
        return switch (err) {
            error.EngineChanged => "err reload: the exe's engine changed (window, renderer, " ++
                "audio or a type both sides share): restart",
            else => print("err reload: {s}", .{@errorName(err)}),
        };
    };
    var bytes: Host.Bytes = .{};
    defer bytes.deinit(host.gpa);
    if (!running.api.keep(running.session.ptr, host, &bytes)) {
        next.deinit();
        return "err reload: out of memory for the dump";
    }
    const session = host.gpa.alignedAlloc(u8, session_align, next.api.session_size()) catch {
        next.deinit();
        return "err reload: out of memory for the session";
    };
    var fresh = options.*;
    fresh.record = "";
    fresh.give = "";
    var report: dump.Report = .{};
    if (!next.api.init(session.ptr, host, &fresh) or
        !next.api.put_back(session.ptr, host, &bytes, &report))
    {
        host.gpa.free(session);
        next.deinit();
        return "err reload: the new library refused the state (logged)";
    }
    var config: draw.Config = undefined;
    next.api.renderer_config(&config);
    const assets = capture.assets(&config);
    const tinted = !std.meta.eql(config.tints, host.renderer.tints) or
        !std.meta.eql(config.mix, host.renderer.mix) or
        !std.meta.eql(config.stiff, host.renderer.stiff);
    const art = tinted or !std.mem.eql(u64, &assets, &running.assets);
    if (art) {
        host.renderer.reload_art(config) catch |err| crash(err);
    } else {
        // the same bodies, in the new library's memory: the old one's is gone below
        host.renderer.resources.bodies.live.kept = config.bodies;
    }
    running.api.finish(running.session.ptr);
    host.gpa.free(running.session);
    running.lib.deinit();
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
    const dev_test_reach = @import("engine:dev/test_reach.zig");
    try dev_test_reach.check(@import("builtin").test_functions, "src/game", &.{
        // the sounds are a module of their own (audio/recipe.zig)
        "audio/recipe",
    });
}
