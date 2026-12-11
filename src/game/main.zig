//! the game binary: window, loop, input sampling and the control socket
// FIXME: half the file (golden check, bless, capture, replay, ppm shots: lines ~33 to 235) is
// the golden harness, not the loop the //! line names; engine golden.zig already holds its pixel
// half (to_rgba, compare, diff): move it all there, main keeps the loop and the ctl dispatch

const std = @import("std");
const engine = @import("engine");
const palette = @import("palette");
const sim = @import("sim.zig");
const art = sim.art;
const overworld = sim.overworld;
const Game = sim.Game;
const scene = sim.scene;
const input = sim.controls;
const pad = sim.pad;
const control = sim.control;
const Renderer = engine.Renderer;
const png = @import("png");
const golden = @import("engine").golden;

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

var sprite_buf: [engine.frame.max_sprites]art.Sprite = undefined;
var light_buf: [engine.frame.max_lights]art.Light = undefined;
var block_buf: [overworld.max_blocks]art.Sprite = undefined;

fn remote_view(game: *const Game, look: scene.View, view: [2]f32) control.View {
    return .{ .cam = scene.camera(scene.focus(game, look), view), .view = view };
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

fn record(rec: *?sim.Recorder, err: anyerror!void) void {
    err catch |e| {
        std.log.err("record: {s}, recording stopped", .{@errorName(e)});
        rec.* = null;
    };
}

const Setup = struct { view: [2]f32, assets: [4]u64 };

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
        golden.to_rgba(f.bgra, got);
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
    const r = golden.compare(want.px, .{ want.w, want.h }, f.bgra, .{ f.w, f.h });
    if (r.changed == 0) return null;
    const got = try arena.alloc(u8, f.bgra.len);
    golden.to_rgba(f.bgra, got);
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
        golden.diff(want.px, f.bgra, d);
        diff_path = try std.fmt.allocPrint(arena, "{s}-diff.png", .{stem});
        const data = try png.encode(arena, .{ .w = f.w, .h = f.h, .px = d });
        try cwd.writeFile(io, .{ .sub_path = diff_path, .data = data });
    }
    return try std.fmt.allocPrint(arena, "changed={d} max_delta={d} got={s} diff={s}", .{
        r.changed, r.max_delta, got_path, diff_path,
    });
}

fn replay(io: std.Io, renderer: *Renderer, setup: Setup, buf: []u8) []const u8 {
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const text = replay_all(io, arena, renderer, setup) catch |err|
        return std.fmt.bufPrint(buf, "err replay: {s}", .{@errorName(err)}) catch "err replay";
    const n = @min(text.len, buf.len);
    @memcpy(buf[0..n], text[0..n]);
    return buf[0..n];
}

fn replay_all(io: std.Io, arena: std.mem.Allocator, renderer: *Renderer, setup: Setup) ![]const u8 {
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
    renderer: *Renderer,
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

    const map = overworld.baked.map_image();
    var renderer = Renderer.init(.{
        .title = try arena.dupeSentinel(u8, opts.title, 0),
        .io = init.io,
        .window = .{ opts.width, opts.height },
        .headless = opts.headless,
        .offscreen = init.environ_map.get("RPG_OFFSCREEN") != null,
        .quiet_window = opts.quiet_window,
        .sheet = art.sheet,
        .material = art.material,
        .map = map,
        .menu = art.menu,
        .tints = art.tints,
    }) catch |err| crash(err);
    const assets = engine.capture.assets(art.sheet, art.material, map, art.menu);
    const write: Write = if (opts.bless) .bless else if (opts.capture) .capture else .check;

    var audio: engine.Audio = .{};
    audio.start(&sim.ambience.beds.values);
    defer audio.stop();

    var ctl: ?engine.Ctl = null;
    if (opts.ctl.len > 0) {
        const path = try arena.dupeSentinel(u8, opts.ctl, 0);
        ctl = engine.Ctl.init(path) catch |err| crash(err);
    }
    defer if (ctl) |*c| c.deinit();

    var game = Game.init(&overworld.baked);
    var look: scene.View = .{};
    // FIXME: the recording is four locals (rec_buf, rec_file, rec_writer, rec) plus record()
    // and a defer: a Recorder that owns its file (open, tick, command, finish) is one value
    var rec_buf: [4096]u8 = undefined;
    var rec_file: ?std.Io.File = null;
    var rec_writer: std.Io.File.Writer = undefined;
    var rec: ?sim.Recorder = null;
    if (opts.record.len > 0) {
        const file = std.Io.Dir.cwd().createFile(init.io, opts.record, .{}) catch |err| crash(err);
        rec_file = file;
        rec_writer = file.writer(init.io, &rec_buf);
        rec = .{ .out = &rec_writer.interface };
        record(&rec, rec.?.start());
    }
    defer if (rec_file) |f| {
        if (rec) |*r| record(&rec, r.finish(&game));
        f.close(init.io);
    };
    const blocks = overworld.terrain_blocks(&overworld.baked, &block_buf);
    var remote: control.Control = .{ .paused = opts.paused };
    var pad_reader: pad.Reader = .{};
    var reply_buf: [1024]u8 = undefined;
    var last = renderer.seconds();
    var pending: f64 = 0;
    var debug_key_was = false;
    var frame_clock: sim.debug.Clock = .{};
    var frame_last: ?f64 = null;

    while (!renderer.poll() and !remote.quit and !game.quit) {
        const view = renderer.view();
        const debug_key = renderer.key_down(input.debug_key);
        if (debug_key and !debug_key_was) {
            remote.debug.press(renderer.key_down(.left_shift) or renderer.key_down(.right_shift));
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
            if (rec) |*r| record(&rec, r.command(line));
            if (remote.command(line, &game, v, &reply_buf)) |reply| c.reply(reply);
        };

        const now = renderer.seconds();
        const measuring = remote.perf_left > 0;
        sim.laps.set_on(remote.debug.on or remote.perf_on);
        sim.laps.laps.begin();
        const due = if (measuring and renderer.windowless())
            1
        else
            remote.due_ticks(&pending, now - last, renderer.windowless());
        last = now;
        for (0..due) |_| {
            if (!measuring and !remote.may_tick()) {
                pending = 0;
                break;
            }
            const keys = input.sample(&renderer);
            const ctx = pad.context(game.menu_open, game.bag_open, game.tree_open, game.cards_open);
            const pads = pad_reader.sample(remote.pad orelse renderer.pad(), ctx, keys);
            look.pad_glyphs = pad_reader.device == .pad;
            const actions = keys.unionWith(pads).unionWith(remote.actions());
            if (rec) |*r| record(&rec, r.tick(actions));
            game.step(actions);
            game.hear(&audio);
            sim.laps.lap(.ambience);
            if (remote.ticked()) if (ctl) |*c| {
                const v = remote_view(&game, look, view);
                c.reply(control.state_line(&game, &remote, v, &reply_buf));
            };
        }

        look.draw_t = if (remote.paused) 1 else @floatCast(pending / control.tick_seconds);
        look.world_t = if (game.worn.rewind.holding()) 0 else look.draw_t;
        if (frame_last) |l| frame_clock.follow(@floatCast((now - l) * 1000));
        frame_last = now;
        const frame_ms = frame_clock.frame_ms orelse 0;
        const shows_rate = !remote.paused and !renderer.windowless() and frame_ms > 0;
        look.fps = if (shows_rate) 1000 / frame_ms else null;
        if (opts.headless and !remote.probe_pending and !measuring) {
            if (due == 0) init.io.sleep(.fromMilliseconds(idle_ms), .awake) catch {};
            continue;
        }
        if (remote.probe_pending) renderer.request_probe();
        // FIXME: building the frame (camera, shake, weather light, sprites, lights, the fx
        // toggles: down to the engine.frame.Frame literal) is the scene's job inline in main: a
        // scene.frame(game, look, view, fx) leaves main the loop and lets a test build a frame
        const still = scene.camera(scene.focus(&game, look), view);
        const jolt = scene.shake(&game);
        const cam: [2]f32 = .{ still[0] + jolt[0], still[1] + jolt[1] };
        const wx = game.weather();
        const day = .{ sim.lighting.ambient(game.hour()), sim.lighting.sun(game.hour()) };
        const lit = sim.weather.light(wx, game.tick, day[0], day[1]);
        var sprites = scene.sprites(&sprite_buf, &game, look, cam, view, blocks, remote.stress);
        sim.laps.lap(.scene);
        if (remote.debug.on) {
            const paused: sim.debug.Clock = .{ .frame_ms = null };
            const clock = if (remote.paused) paused else frame_clock;
            const over = sprite_buf[sprites.len..];
            const n = sim.debug.overlay(over, &game, look, cam, view, remote.debug.layer, clock);
            sprites = sprite_buf[0 .. sprites.len + n];
            sim.laps.lap(.overlay);
        }
        // FIXME: a second .scene lap right after the overlay's times nothing, while
        // scene.lights below runs inside the frame literal and lands in .submit: lap once
        // after the frame is built
        sim.laps.lap(.scene);
        const frame: engine.frame.Frame = .{
            .cam = cam,
            .time = game.tick,
            .palette = &palette.rgb,
            .ramps = &art.ramps,
            .glow = art.glow_mask,
            .warm = &art.warm,
            .clear_color = @backingInt(palette.Color.ink),
            .sprites = sprites,
            .ambient = lit.sky,
            .sun = if (remote.fx.sun) lit.sun else .{ 0, 0, 0 },
            .sun_shadow = sim.lighting.sun_shadow(game.hour()),
            .lights = scene.lights(&light_buf, &game, look, cam, view, remote.stress),
            .shadows = remote.fx.shadows,
            .normals = remote.fx.normals,
            .clouds = remote.fx.clouds,
            .wind = remote.fx.wind,
            .impact = remote.fx.impact and game.impact > 0,
            .fog = wx.of(.fog),
            .gust = wx.gusts(),
        };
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
    _ = golden;
}
