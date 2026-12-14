//! refsound: real recordings to study beside the synth sounds

// never shipped; the user's token is never printed
const std = @import("std");

const usage =
    \\usage: zig run agent/tools/sound/refsound.zig -- search <words...> | fetch
    \\  by the freesound api with the user's token (~/.config/rpg/freesound.token)
    \\  search: cc0 sounds for the words (id, seconds, author, name)
    \\  fetch: every line of agent/reference/sounds.txt as agent/reference/sounds/<id>.ogg (the hq
    \\  ogg preview); a line's sha256 "-" is filled in on the first fetch, later fetches must
    \\  match it; a manifest line: <id> <sha256 or -> <license> <author> <name...>
    \\
;

const api = "https://freesound.org/apiv2";
const manifest_path = "agent/reference/sounds.txt";
const sounds_dir = "agent/reference/sounds";
const token_path = ".config/rpg/freesound.token";
const cc0_filter = "license:%22Creative%20Commons%200%22";
const user_agent = "rpg-reference/1.0";
const pause_ms = 1000;
const page_size = 15;

const Hit = struct {
    id: u32,
    name: []const u8,
    duration: f32 = 0,
    username: []const u8 = "",
};
const Search = struct { results: []const Hit = &.{} };
const Previews = struct { previews: struct { @"preview-hq-ogg": []const u8 } };

const Line = struct {
    id: u32,
    sha: []const u8,
    rest: []const u8,
};

// the tool's one exit (shell.zig end, out of this folder's reach for a zig run root)
pub fn main(init: std.process.Init) !void {
    run(init) catch |err| switch (err) {
        error.Help => std.debug.print("{s}", .{usage}),
        error.Usage => {
            std.debug.print("{s}", .{usage});
            std.process.exit(2);
        },
        error.Failed => std.process.exit(1),
        else => return err,
    };
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    for (args) |arg| if (std.mem.eql(u8, arg, "--help")) return error.Help;
    if (args.len < 2) return error.Usage;

    const home = init.environ_map.get("HOME") orelse return fail("no HOME", .{});
    const token_file = try std.fs.path.join(arena, &.{ home, token_path });
    const token_raw = std.Io.Dir.cwd().readFileAlloc(io, token_file, arena, .limited(256)) catch
        return fail("no token: at freesound.org/apiv2/apply make a key (callback url: anything, " ++
            "no oauth is used), save its client secret / api key in ~/{s}", .{token_path});
    const token = std.mem.trim(u8, token_raw, " \n\r\t");

    var client: std.http.Client = .{ .allocator = arena, .io = io };
    defer client.deinit();

    var out_buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    if (std.mem.eql(u8, args[1], "search")) {
        if (args.len < 3) return error.Usage;
        const words = try query_of(arena, args[2..]);
        const url = try std.fmt.allocPrint(
            arena,
            "{s}/search/text/?query={s}&filter={s}&page_size={d}" ++
                "&fields=id,name,duration,username&token={s}",
            .{ api, words, cc0_filter, page_size, token },
        );
        const body = try get(&client, arena, url);
        const found = try std.json.parseFromSliceLeaky(Search, arena, body, .{
            .ignore_unknown_fields = true,
        });
        for (found.results) |hit| {
            try out.print("{d} {d:.1}s {s} {s}\n", .{
                hit.id, hit.duration, hit.username, hit.name,
            });
        }
        return;
    }
    if (std.mem.eql(u8, args[1], "fetch")) return fetch(io, arena, &client, token, out);
    return error.Usage;
}

fn fetch(
    io: std.Io,
    arena: std.mem.Allocator,
    client: *std.http.Client,
    token: []const u8,
    out: *std.Io.Writer,
) !void {
    const root = std.Io.Dir.cwd();
    const manifest = root.readFileAlloc(io, manifest_path, arena, .unlimited) catch
        return fail("no {s}", .{manifest_path});
    try root.createDirPath(io, sounds_dir);

    var updated: std.ArrayList(u8) = .empty;
    var changed = false;
    var lines = std.mem.splitScalar(u8, std.mem.trimEnd(u8, manifest, "\n"), '\n');
    while (lines.next()) |raw| {
        const line = parse_line(raw) orelse return fail("bad manifest line: {s}", .{raw});
        const file = try std.fmt.allocPrint(arena, "{s}/{d}.ogg", .{ sounds_dir, line.id });

        const have = root.readFileAlloc(io, file, arena, .limited(64 << 20)) catch null;
        const data = if (have) |bytes| bytes else blk: {
            io.sleep(.fromMilliseconds(pause_ms), .awake) catch {};
            const meta_url = try std.fmt.allocPrint(
                arena,
                "{s}/sounds/{d}/?fields=previews&token={s}",
                .{ api, line.id, token },
            );
            const meta = try std.json.parseFromSliceLeaky(
                Previews,
                arena,
                try get(client, arena, meta_url),
                .{ .ignore_unknown_fields = true },
            );
            const bytes = try get(client, arena, meta.previews.@"preview-hq-ogg");
            try root.writeFile(io, .{ .sub_path = file, .data = bytes });
            break :blk bytes;
        };

        const sha = hex_sha256(data);
        if (std.mem.eql(u8, line.sha, "-")) {
            changed = true;
            try updated.print(arena, "{d} {s} {s}\n", .{ line.id, &sha, line.rest });
        } else if (!std.mem.eql(u8, line.sha, &sha)) {
            return fail("{d}: sha256 differs from the manifest", .{line.id});
        } else {
            try updated.print(arena, "{s}\n", .{raw});
        }
        try out.print("{d} ok\n", .{line.id});
    }
    if (changed) try root.writeFile(io, .{ .sub_path = manifest_path, .data = updated.items });
}

fn get(client: *std.http.Client, arena: std.mem.Allocator, url: []const u8) ![]u8 {
    var body: std.Io.Writer.Allocating = .init(arena);
    const result = try client.fetch(.{
        .location = .{ .url = url },
        .response_writer = &body.writer,
        .headers = .{ .user_agent = .{ .override = user_agent } },
    });
    if (result.status != .ok) return fail("http {d}", .{@backingInt(result.status)});
    return body.written();
}

// words joined by +, each percent encoded
fn query_of(arena: std.mem.Allocator, words: []const []const u8) ![]const u8 {
    var q: std.ArrayList(u8) = .empty;
    for (words, 0..) |word, i| {
        if (i > 0) try q.append(arena, '+');
        for (word) |char| {
            if (std.ascii.isAlphanumeric(char) or char == '-' or char == '_') {
                try q.append(arena, char);
            } else try q.print(arena, "%{X:0>2}", .{char});
        }
    }
    return q.items;
}

fn parse_line(raw: []const u8) ?Line {
    var parts = std.mem.splitScalar(u8, raw, ' ');
    const id = std.fmt.parseInt(u32, parts.next() orelse return null, 10) catch return null;
    const sha = parts.next() orelse return null;
    if (!std.mem.eql(u8, sha, "-") and sha.len != 64) return null;
    const rest = parts.rest();
    if (rest.len == 0) return null;
    return .{ .id = id, .sha = sha, .rest = rest };
}

fn hex_sha256(data: []const u8) [64]u8 {
    var digest: [32]u8 = undefined;
    std.crypto.hash.sha2.Sha256.hash(data, &digest, .{});
    return std.fmt.bytesToHex(digest, .lower);
}

fn fail(comptime fmt: []const u8, args: anytype) error{Failed} {
    std.debug.print("refsound: " ++ fmt ++ "\n", args);
    return error.Failed;
}

test "a manifest line: id, sha or -, then license, author and name" {
    const line = parse_line("762242 - cc0 someone wolf howl far").?;
    try std.testing.expectEqual(@as(u32, 762242), line.id);
    try std.testing.expectEqualStrings("-", line.sha);
    try std.testing.expectEqualStrings("cc0 someone wolf howl far", line.rest);
    try std.testing.expect(parse_line("x - cc0 a b") == null);
    try std.testing.expect(parse_line("1 abc cc0 a b") == null);
    try std.testing.expect(parse_line("1 -") == null);
}

test "query words joined by +, the rest percent encoded" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const query = try query_of(arena.allocator(), &.{ "wolf", "howl&x" });
    try std.testing.expectEqualStrings("wolf+howl%26x", query);
}

test "sha256 as lower hex" {
    const hex = hex_sha256("abc");
    try std.testing.expectEqualStrings(
        "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
        &hex,
    );
}
