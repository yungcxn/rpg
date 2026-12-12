//! the game binary: window, loop, input sampling and the control socket
// FIXME: half the file (golden check, bless, capture, replay, ppm shots: lines ~33 to 235) is
// the golden harness, not the loop the //! line names; engine golden.zig already holds its pixel
// half (to_rgba, compare, diff): move it all there, main keeps the loop and the ctl dispatch

const std = @import("std");
const stress = @import("dev/stress.zig");
const engine = @import("engine");
const sim = @import("sim.zig");
const png = @import("png");
const terrain = @import("world/overworld/terrain.zig");
const View = @import("View.zig");
const overworld = @import("world/overworld.zig");
const beds = @import("audio/ambience/beds.zig");
const lights = @import("view/world/lights.zig");

const Options = struct {
    ctl: []const u8 = "",
    title: []const u8 = "RPG",
    width: u32 = 1280,
    height: u32 = 720,
    record: []const u8 = "",
    headless: bool = false,
    bless: bool = false,
    capture: bool = false,
    paused: bool = false,
    quiet_window: bool = false,
};
const usage = "usage: rpg [--ctl <socket path>] [--title <window title>] [--width <px>] " ++
    "[--height <px>] [--record <scenario path>] [--headless] [--bless] [--capture] [--paused] " ++
    "[--quiet-window]";
const Write = enum { check, bless, capture };
const golden_dir = "tests/golden/img";
const frames_dir = "tests/golden/frames";
const replay_tries = 4;
const idle_ms = 1;

var sprite_buf: [engine.layout.max_sprites]engine.layout.Sprite = undefined;
var light_buf: [engine.layout.max_lights]engine.layout.Light = undefined;
var stress_buf: [engine.layout.max_sprites]engine.layout.Sprite = undefined;
var block_buf: [terrain.max_blocks]engine.layout.Sprite = undefined;

fn remote_view(game: *const sim.Game, look: View, view: [2]f32) sim.Control.View {
    return .{ .cam = overworld.camera(sim.scene.focus(game, look), view), .view = view };
}

// FIXME: shots are ppm while goldens are png with an encoder at hand: one image format (png),
// same_frame.zig then reads png and drops its own read_ppm
fn write_ppm(io: std.Io, path: []const u8, frame: engine.frame.FramePixels) !void {
    const file = try std.Io.Dir.cwd().createFile(io, path, .{});
    defer file.close(io);
    var buffer: [64 * 1024]u8 = undefined;
    var writer = file.writer(io, &buffer);
    try writer.interface.print("P6\n{d} {d}\n255\n", .{ frame.w, frame.h });
    var offset: usize = 0;
    while (offset + 4 <= frame.bgra.len) : (offset += 4) {
        const pixel = frame.bgra[offset..][0..4];
        try writer.interface.writeAll(&.{ pixel[2], pixel[1], pixel[0] });
    }
    try writer.interface.flush();
}

const Setup = struct { view: [2]f32, assets: engine.capture.Assets };

fn check_golden(
    io: std.Io,
    name: []const u8,
    f: engine.frame.FramePixels,
    frame: engine.frame.Frame,
    setup: Setup,
    write: Write,
    buf: []u8,
) []const u8 {
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    return golden_reply(io, arena, name, f, frame, setup, write, buf) catch |err|
        std.fmt.bufPrint(buf, "err golden {s}: {s}", .{ name, @errorName(err) }) catch "err golden";
}

fn golden_reply(
    io: std.Io,
    arena: std.mem.Allocator,
    name: []const u8,
    f: engine.frame.FramePixels,
    frame: engine.frame.Frame,
    setup: Setup,
    write: Write,
    buf: []u8,
) ![]const u8 {
    const cwd = std.Io.Dir.cwd();
    const bytes = try engine.capture.encode(arena, frame, setup.view, setup.assets);
    const cap_path = try std.fmt.allocPrint(arena, frames_dir ++ "/{s}.bin", .{name});
    if (write == .bless) {
        const path = try std.fmt.allocPrint(arena, golden_dir ++ "/{s}.png", .{name});
        const got = try arena.alloc(u8, f.bgra.len);
        engine.golden.to_rgba(f.bgra, got);
        try cwd.createDirPath(io, golden_dir);
        try cwd.createDirPath(io, frames_dir);
        const data = try png.encode(arena, .{ .w = f.w, .h = f.h, .px = got });
        try cwd.writeFile(io, .{ .sub_path = path, .data = data });
        try cwd.writeFile(io, .{ .sub_path = cap_path, .data = bytes });
        return std.fmt.bufPrint(buf, "ok golden {s} written", .{name});
    }
    const image = try image_check(io, arena, name, f);
    if (write == .capture and image == null) {
        try cwd.createDirPath(io, frames_dir);
        try cwd.writeFile(io, .{ .sub_path = cap_path, .data = bytes });
        return std.fmt.bufPrint(buf, "ok golden {s} capture written", .{name});
    }
    var note: std.Io.Writer.Allocating = .init(arena);
    if (cwd.readFileAlloc(io, cap_path, arena, .unlimited)) |stored| {
        if (!std.mem.eql(u8, stored, bytes)) {
            try note.writer.writeAll("differs:");
            const want = try engine.capture.decode(arena, stored);
            const got = try engine.capture.decode(arena, bytes);
            try engine.capture.diff(&want, &got, &note.writer);
        }
    } else |err| switch (err) {
        error.FileNotFound => try note.writer.writeAll("none"),
        else => return err,
    }
    const capture = note.written();
    if (image == null and capture.len == 0) return std.fmt.bufPrint(buf, "ok golden {s}", .{name});
    return std.fmt.bufPrint(buf, "fail golden {s} image={s} capture={s}", .{
        name,
        image orelse "same",
        if (capture.len == 0) "same" else capture,
    });
}

fn image_check(
    io: std.Io,
    arena: std.mem.Allocator,
    name: []const u8,
    f: engine.frame.FramePixels,
) !?[]const u8 {
    const cwd = std.Io.Dir.cwd();
    const path = try std.fmt.allocPrint(arena, golden_dir ++ "/{s}.png", .{name});
    const bytes = cwd.readFileAlloc(io, path, arena, .unlimited) catch |err| switch (err) {
        error.FileNotFound => return try std.fmt.allocPrint(arena, "none (rpg --bless " ++
            "writes {s})", .{path}),
        else => return err,
    };
    const want = try png.decode(arena, bytes);
    const r = engine.golden.compare(want.px, .{ want.w, want.h }, f.bgra, .{ f.w, f.h });
    if (r.changed == 0) return null;
    const got = try arena.alloc(u8, f.bgra.len);
    engine.golden.to_rgba(f.bgra, got);
    // FIXME: got and diff images go to /tmp while every other output lives under the repo
    // (.zig-cache, agent/scratch): one place, e.g. .zig-cache/golden/<pid>-<name>
    const stem = try std.fmt.allocPrint(arena, "/tmp/rpg-golden-{d}-{s}", .{
        std.os.linux.getpid(), name,
    });
    const got_path = try std.fmt.allocPrint(arena, "{s}-got.png", .{stem});
    try cwd.writeFile(io, .{ .sub_path = got_path, .data = try png.encode(arena, .{
        .w = f.w,
        .h = f.h,
        .px = got,
    }) });
    var diff_path: []const u8 = "-";
    if (r.same_size) {
        const d = try arena.alloc(u8, f.bgra.len);
        engine.golden.diff(want.px, f.bgra, d);
        diff_path = try std.fmt.allocPrint(arena, "{s}-diff.png", .{stem});
        const data = try png.encode(arena, .{ .w = f.w, .h = f.h, .px = d });
        try cwd.writeFile(io, .{ .sub_path = diff_path, .data = data });
    }
    return try std.fmt.allocPrint(arena, "changed={d} max_delta={d} got={s} diff={s}", .{
        r.changed, r.max_delta, got_path, diff_path,
    });
}

fn replay(io: std.Io, renderer: *engine.Renderer, setup: Setup, buf: []u8) []const u8 {
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const text = replay_all(io, arena, renderer, setup) catch |err|
        return std.fmt.bufPrint(buf, "err replay: {s}", .{@errorName(err)}) catch "err replay";
    const n = @min(text.len, buf.len);
    @memcpy(buf[0..n], text[0..n]);
    return buf[0..n];
}

fn replay_all(
    io: std.Io,
    arena: std.mem.Allocator,
    renderer: *engine.Renderer,
    setup: Setup,
) ![]const u8 {
    var dir = try std.Io.Dir.cwd().openDir(io, frames_dir, .{ .iterate = true });
    defer dir.close(io);
    var names: std.ArrayList([]const u8) = .empty;
    var it = dir.iterate();
    while (try it.next(io)) |e| if (std.mem.endsWith(u8, e.name, ".bin"))
        try names.append(arena, try arena.dupe(u8, e.name[0 .. e.name.len - 4]));
    if (names.items.len == 0) return "fail replay: no captures in " ++ frames_dir;
    std.mem.sortUnstable([]const u8, names.items, {}, name_before);
    var fails: std.Io.Writer.Allocating = .init(arena);
    var failed: usize = 0;
    for (names.items) |name| {
        const why = try replay_one(io, arena, renderer, setup, dir, name) orelse continue;
        failed += 1;
        const brief = why[0 .. std.mem.indexOf(u8, why, " got=") orelse why.len];
        try fails.writer.print("; {s} {s}", .{ name, brief });
    }
    if (failed == 0) return std.fmt.allocPrint(arena, "ok replay {d} frames", .{names.items.len});
    return std.fmt.allocPrint(arena, "fail replay {d} of {d}{s} (got, diff: " ++
        "/tmp/rpg-golden-{d}-<name>-*.png)", .{
        failed, names.items.len, fails.written(), std.os.linux.getpid(),
    });
}

fn replay_one(
    io: std.Io,
    arena: std.mem.Allocator,
    renderer: *engine.Renderer,
    setup: Setup,
    dir: std.Io.Dir,
    name: []const u8,
) !?[]const u8 {
    const file = try std.fmt.allocPrint(arena, "{s}.bin", .{name});
    const bytes = try dir.readFileAlloc(io, file, arena, .unlimited);
    const cap = try engine.capture.decode(arena, bytes);
    if (!std.meta.eql(cap.head.view, setup.view)) return "view (another window size)";
    if (!std.meta.eql(cap.head.assets, setup.assets)) return "assets changed since the capture";
    for (0..replay_tries) |_| {
        renderer.request_probe();
        try renderer.render(cap.frame());
        if (renderer.take_probe()) |_| return image_check(io, arena, name, renderer.last_frame());
    }
    return "no frame";
}

fn name_before(_: void, left: []const u8, right: []const u8) bool {
    return std.mem.lessThan(u8, left, right);
}

fn crash(err: anyerror) noreturn {
    std.log.err("Crashed: {s}", .{@errorName(err)});
    std.process.exit(1);
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();

    const argv = try init.minimal.args.toSlice(arena);
    const opts = engine.args.parse(Options, argv[1..]) catch |err| {
        std.log.err("{s}; {s}", .{ @errorName(err), usage });
        std.process.exit(2);
    };

    const map = sim.overworld.baked.map_image();
    var platform = engine.Platform.init(.{
        .title = try arena.dupeSentinel(u8, opts.title, 0),
        .io = init.io,
        .size = .{ opts.width, opts.height },
        .headless = opts.headless,
        .offscreen = init.environ_map.get("RPG_OFFSCREEN") != null,
        .quiet = opts.quiet_window,
    }) catch |err| crash(err);
    defer platform.deinit();
    const atlases: engine.frame.Atlases = .init(.{
        .sheet = sim.art_sheet.colors,
        .material = sim.art_sheet.material,
        .map = map,
        .menu = sim.art_sheet.menu,
    });
    var renderer = engine.Renderer.init(.{
        .atlases = atlases,
        .tints = sim.art_sheet.tints,
    }, &platform) catch |err| crash(err);
    const assets = engine.capture.assets(&atlases);
    const write: Write = if (opts.bless) .bless else if (opts.capture) .capture else .check;

    var audio: engine.Audio = .{};
    audio.start(&beds.beds.values, sim.sfx.volume);
    defer audio.stop();

    var ctl: ?engine.Ctl = null;
    if (opts.ctl.len > 0) {
        const path = try arena.dupeSentinel(u8, opts.ctl, 0);
        ctl = engine.Ctl.init(path) catch |err| crash(err);
    }
    defer if (ctl) |*c| c.deinit();

    var game = sim.Game.init(&sim.overworld.baked);
    var look: View = .{};
    var recording: ?sim.Recorder.ToFile = null;
    if (opts.record.len > 0) {
        const file = std.Io.Dir.cwd().createFile(init.io, opts.record, .{}) catch |err| crash(err);
        recording = .{ .io = init.io, .file = file };
        recording.?.start();
    }
    defer if (recording) |*r| r.finish(&game);
    const blocks = terrain.terrain_blocks(&sim.overworld.baked, &block_buf);
    var remote: sim.Control = .{ .paused = opts.paused };
    var pad_reader: sim.pad.Reader = .{};
    var reply_buf: [1024]u8 = undefined;
    var last = platform.seconds();
    var pending: f64 = 0;
    var debug_key_was = false;
    var frame_clock: sim.debug.Clock = .{};
    var frame_last: ?f64 = null;

    while (!platform.poll() and !remote.quit and !game.windows.quit) {
        const view = renderer.view();
        const debug_key = platform.key_down(sim.controls.debug_key);
        if (debug_key and !debug_key_was) {
            remote.debug.press(platform.key_down(.left_shift) or platform.key_down(.right_shift));
        }
        debug_key_was = debug_key;
        if (ctl) |*c| while (!remote.busy()) {
            const line = c.next() orelse break;
            if (std.mem.eql(u8, line, "replay")) {
                c.reply(if (opts.headless)
                    replay(init.io, &renderer, .{ .view = view, .assets = assets }, &reply_buf)
                else
                    "ok replay skipped: golden frames are checked headless only");
                continue;
            }
            const v = remote_view(&game, look, view);
            if (recording) |*r| r.command(line);
            if (remote.command(line, &game, v, &reply_buf)) |reply| c.reply(reply);
        };

        const now = platform.seconds();
        const measuring = remote.perf_left > 0;
        sim.laps.set_on(remote.debug.on or remote.perf_on);
        sim.laps.laps.begin();
        const due = if (measuring and platform.windowless())
            1
        else
            remote.due_ticks(&pending, now - last, platform.windowless());
        last = now;
        for (0..due) |_| {
            if (!measuring and !remote.may_tick()) {
                pending = 0;
                break;
            }
            const keys = sim.controls.sample(&platform);
            const ctx = game.pad_context();
            const pads = pad_reader.sample(remote.pad orelse platform.pad(), ctx, keys);
            look.pad_glyphs = pad_reader.device == .pad;
            const actions = keys.unionWith(pads).unionWith(remote.actions());
            if (recording) |*r| r.tick(actions);
            game.step(actions);
            game.hear(&audio);
            sim.laps.lap(.ambience);
            if (remote.ticked()) if (ctl) |*c| {
                const v = remote_view(&game, look, view);
                c.reply(sim.Control.state_line(&game, &remote, v, &reply_buf));
            };
        }

        look.draw_t = if (remote.paused) 1 else @floatCast(pending / sim.Control.tick_seconds);
        look.world_t = if (game.worn.rewind.holding()) 0 else look.draw_t;
        if (frame_last) |l| frame_clock.follow(@floatCast((now - l) * 1000));
        frame_last = now;
        const frame_ms = frame_clock.frame_ms orelse 0;
        const shows_rate = !remote.paused and !platform.windowless() and frame_ms > 0;
        look.fps = if (shows_rate) 1000 / frame_ms else null;
        if (opts.headless and !remote.probe_pending and !measuring) {
            if (due == 0) init.io.sleep(.fromMilliseconds(idle_ms), .awake) catch {};
            continue;
        }
        if (remote.probe_pending) renderer.request_probe();
        const cam = sim.scene.frame_cam(&game, look, view);
        const load = stress.sprites(&stress_buf, remote.stress.sprites, cam, view);
        var sprites = sim.scene.sprites(&sprite_buf, &game, look, cam, view, blocks, load);
        if (remote.debug.on) {
            sim.laps.lap(.scene);
            const paused: sim.debug.Clock = .{ .frame_ms = null };
            const clock = if (remote.paused) paused else frame_clock;
            const over = sprite_buf[sprites.len..];
            const n = sim.debug.overlay(over, &game, look, cam, view, remote.debug.layer, clock);
            sprites = sprite_buf[0 .. sprites.len + n];
            sim.laps.lap(.overlay);
        }
        const own = lights.lights(&light_buf, &game, look, cam, view);
        const more = stress.lights(light_buf[own.len..], remote.stress.lights, cam, view);
        const frame = sim.scene.frame(
            &game,
            cam,
            sprites,
            light_buf[0 .. own.len + more],
            remote.fx,
        );
        sim.laps.lap(.scene);
        renderer.render(frame) catch |err| crash(err);
        sim.laps.lap(.submit);
        sim.laps.end_frame(renderer.gpu_frame_ms());
        if (measuring) {
            remote.perf_left -= 1;
            if (remote.perf_left == 0) if (ctl) |*c| c.reply(sim.laps.line(&reply_buf));
        }
        if (renderer.take_probe()) |stats| if (ctl) |*c| {
            if (remote.golden_len > 0) {
                const name = remote.golden_name[0..remote.golden_len];
                remote.golden_len = 0;
                _ = remote.probed(stats, renderer.gpu_frame_ms());
                if (!opts.headless) {
                    c.reply("ok golden skipped: golden frames are checked headless only");
                    continue;
                }
                const setup: Setup = .{ .view = view, .assets = assets };
                const pixels = renderer.last_frame();
                c.reply(check_golden(init.io, name, pixels, frame, setup, write, &reply_buf));
                continue;
            }
            if (remote.shot_len > 0) {
                const path = remote.shot_path[0..remote.shot_len];
                remote.shot_len = 0;
                write_ppm(init.io, path, renderer.last_frame()) catch |err| {
                    std.log.err("shot {s}: {s}", .{ path, @errorName(err) });
                };
            }
            c.reply(remote.probed(stats, renderer.gpu_frame_ms()));
        };
    }

    try renderer.deinit();
}

test {
    _ = sim;
    _ = engine.golden;
}
