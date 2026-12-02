// ai: the only way to run a local ai model (sd.cpp, sa3.cpp). A run on 2026-12-02 crashed
// the user's gpu, so a model runs on the cpu: no vulkan driver visible, cuda hidden, ram and
// cpu capped, a time limit. It refuses while the game, blender or another model runs. The
// gpu only with the user's one shot release file (~/Documents/ai/GPU_OK, made by the user alone),
// deleted on use. kb/art-tools.txt.
// usage: zig run agent/tools/ai.zig -- [--gpu] <cmd...>
const std = @import("std");
const Io = std.Io;

const release_file = "Documents/ai/GPU_OK";
const busy_names = [_][]const u8{
    "rpg", "blender", "sd-cli", "sd-server", "sa3-generate", "sa3-server",
};
const caps = [_][]const u8{
    "systemd-run", "--user",        "--scope", "-q", "-p", "CPUQuota=800%",
    "-p",          "MemoryMax=24G", "nice",    "-n", "10", "timeout",
    "900",
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    var cmd = args[1..];
    const gpu = cmd.len > 0 and std.mem.eql(u8, cmd[0], "--gpu");
    if (gpu) cmd = cmd[1..];
    if (cmd.len == 0) fail("usage: ai [--gpu] <cmd...>", .{});

    if (try busy(io, arena)) |name| fail("refused: {s} runs (one gpu user at a time)", .{name});
    var env = try init.environ_map.clone(arena);
    const home = env.get("HOME") orelse fail("no HOME", .{});
    const release = try std.fmt.allocPrint(arena, "{s}/" ++ release_file, .{home});
    if (gpu) {
        Io.Dir.cwd().access(io, release, .{}) catch
            fail("refused: --gpu needs the user's release file {s}", .{release});
        try Io.Dir.cwd().deleteFile(io, release);
    } else {
        try cpuOnly(&env);
    }

    var argv: std.ArrayList([]const u8) = .empty;
    try argv.appendSlice(arena, &caps);
    try argv.appendSlice(arena, cmd);
    var child = try std.process.spawn(io, .{ .argv = argv.items, .environ_map = &env });
    const term = try child.wait(io);
    if (!term.success()) std.process.exit(1);
}

// the vulkan loader finds no driver and cuda no device: ggml falls back to its cpu backend
fn cpuOnly(env: *std.process.Environ.Map) !void {
    try env.put("VK_DRIVER_FILES", "/nonexistent/no-gpu.json");
    try env.put("VK_ICD_FILENAMES", "/nonexistent/no-gpu.json");
    try env.put("CUDA_VISIBLE_DEVICES", "");
    try env.put("OMP_NUM_THREADS", "8");
}

// the first running process whose name is a gpu user
fn busy(io: Io, gpa: std.mem.Allocator) !?[]const u8 {
    var proc = try Io.Dir.openDirAbsolute(io, "/proc", .{ .iterate = true });
    defer proc.close(io);
    var it = proc.iterate();
    while (try it.next(io)) |e| {
        if (std.fmt.parseInt(u32, e.name, 10)) |_| {} else |_| continue;
        const path = try std.fmt.allocPrint(gpa, "{s}/comm", .{e.name});
        const comm = proc.readFileAlloc(io, path, gpa, .limited(64)) catch continue;
        const name = std.mem.trimEnd(u8, comm, "\n");
        if (isBusy(name)) return name;
    }
    return null;
}

fn isBusy(name: []const u8) bool {
    for (busy_names) |b| if (std.mem.eql(u8, name, b)) return true;
    return false;
}

fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print("ai: " ++ fmt ++ "\n", args);
    std.process.exit(2);
}

test "gpu users are named, others not" {
    try std.testing.expect(isBusy("rpg") and isBusy("blender") and isBusy("sd-cli"));
    try std.testing.expect(!isBusy("zig") and !isBusy("bash"));
}

test "cpu only hides every gpu driver" {
    var env: std.process.Environ.Map = .init(std.testing.allocator);
    defer env.deinit();
    try cpuOnly(&env);
    try std.testing.expect(std.mem.startsWith(u8, env.get("VK_DRIVER_FILES").?, "/nonexistent"));
    try std.testing.expectEqualStrings("", env.get("CUDA_VISIBLE_DEVICES").?);
}

test {
    std.testing.refAllDecls(@This());
}
