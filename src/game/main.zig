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

fn crash(err: anyerror) noreturn {
    std.log.err("Crashed: {s}", .{@errorName(err)});
    std.process.exit(1);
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
    if (build_options.dev) lib = EngineDevReload.open(init.io, options.game, 0) catch |err| {
        const why = @errorName(err);
        refuse("game library {s}: {s} (zig build install writes it)", .{ options.game, why });
    };
    const api = if (build_options.dev) lib.api else in_place.api;

    var config: engine_draw.Config = undefined;
    api.renderer_config(&config);
    var renderer = EngineRenderer.init(config, &platform) catch |err| crash(err);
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
        // FIXME perf: assets() wyhashes every atlas texel (colors 6.6 MB, material 26.4 MB, menu
        //   0.85 MB, the map: ~34 MB) twice at start (here and Session.init) and twice a reload
        //   (the new library's Session.init, then `art` below); measured (probe/frame/wy.zig) 59 ms
        //   debug, 1 ms release fast for 34 MB: ~118 ms of every debug start and of the 160-190 ms
        //   debug swap
        //   fix: the bake host tool (tool/blob.zig) writes a content hash into each blob header
        //   beside the stamp and assets() reads 8 bytes an atlas (readInt, as sheet.zig reads its
        //   header); or at least one hash per load: Session takes it from the host instead of
        //   hashing again
        //   gain: debug reload and start ~-118 ms each; the "ok reload ms=" reply
        .assets = if (build_options.dev) engine_dev_capture.assets(&config.atlases) else {},
    };
    if (!api.init(running.session.ptr, &host, &options)) std.process.exit(2);

    // FIXME perf: decision (the user 2026-12-18): throttle hidden windows; uncapped mailbox keeps
    //   rendering at full rate while the window is iconified or on another i3 workspace, a core and
    //   gpu power taken from the builds beside it
    //   fix: Platform tracks visibility from callbacks (glfwSetWindowIconifyCallback, focus or an
    //   x11 unmap), never a per frame attribute read (some round trip on x11); while hidden, block
    //   in glfwWaitEventsTimeout(1 / 60) a frame; the sim keeps its 60 ticks (pace.zig) and sound
    //   plays on; visible frames stay uncapped (kb/design/game.txt 2026-12-06); check nvidia's x11
    //   mailbox on an unmapped window does not block present first
    //   gain: ~a core and the gpu's draw rate freed while hidden; watch top while switching
    //   workspaces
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
    var next = EngineDevReload.open(host.io, options.game, running.serial) catch |err| {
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
    const art = !std.mem.eql(u64, &assets, &running.assets);
    // FIXME perf: an art change on hot reload deinits and inits the whole renderer: instance (plus
    //   the validation layer load in debug), surface, device, swap chain, 3 pipelines, sync, query
    //   pool, though only the atlases changed and the shaders are embedded in the exe (byte
    //   identical pipelines): kb/perf.txt reload 160-190 ms, 240-310 ms with art
    //   fix: Renderer.reload_art(config): vkDeviceWaitIdle, remake the atlas images, upload
    //   (Resources.upload), set map_size and tints, write_set; keep the rest; also a correctness
    //   gap: `art` compares only config.atlases, so a reload that changes only config.tints never
    //   reaches the renderer (tints are set once at init): compare the tints too
    //   gain: estimate 80-120 ms an art reload; the "ok reload ms=" line
    if (art) {
        host.renderer.deinit() catch |err| crash(err);
        host.renderer.* = EngineRenderer.init(config, host.platform) catch |err| crash(err);
    }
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
