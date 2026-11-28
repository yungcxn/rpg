# zig 0.17.1

Source: local std at `~/.local/share/zig/0.17.1/lib/std`, checked 2026-11-28 while porting from
0.17-dev (31f157d8). Latest stable per ziglang.org/download/index.json: 0.17.1 (2026-11-02);
master then: 0.18.0-dev.1327+c851a1daa.

## breaking changes hit

- `std.gpu` removed: builtins (`vertex_index`, `position_out`, ...) are in `std.spirv`.
- `callconv(.spirv_fragment)` needs options: `callconv(.{ .spirv_fragment = .{} })`.
  `.spirv_vertex` is still a bare tag.
- `std.lang.Optimize` tags are lower case: `.debug`, `.safe`, `.fast`, `.small`.
  `builtin.mode == .Debug` fails (the deprecated `Debug` decl does not work as an enum literal).
- `std.builtin` is deprecated, use `std.lang`. `std.builtin.OptimizeMode` is now
  `std.lang.Optimize`. Both aliases go away after 0.18.0.
- `@typeInfo(T).@"struct"` is split into parallel arrays: `field_names`, `field_types`,
  `field_attrs` (`comptime`, `align`, `default_value_ptr`). `StructField` and `.fields` are
  gone. Use `std.meta.fieldNames(T)` / `std.meta.fieldTypes(T)` for loops, and
  `attrs.defaultValue(FT)` to read defaults.
- `@Struct(layout, backing_int, names, types, attrs)` builds structs; slices of the info arrays
  can be passed directly, `++` concatenates them.
- `&vec[i]` on a `@Vector` gives a bit-packed pointer that does not coerce to `[*c]T`; use a
  `[N]T` array for c out-params.
- Array repetition `**` was removed. At comptime, concatenate with a loop.

- `zig fmt` (0.17.1) rewrites `@intFromEnum(x)` to `@backingInt(x)`; write the new name.

## api shapes worth knowing

- `pub fn main(init: std.process.Init) !void` gives `init.io`, `init.gpa`, `init.arena`,
  `init.environ_map`, `init.minimal.args` (`.iterate()`).
- Files: `std.Io.Dir.cwd()`, `dir.readFileAlloc(io, path, gpa, .unlimited)`,
  `dir.statFile(io, path, .{})`, `dir.walkSelectively(gpa)` + `walker.enter(io, entry)`.
- Stdout: `var w = std.Io.File.stdout().writer(io, &buf);` then `&w.interface`, `flush()`.
- Tests: `std.testing.io`, `std.testing.tmpDir`, `std.Io.Writer.fixed(&buf)`.
- A module cannot `@import` files outside its root dir: `error: import of file outside module
  path`. Use this to enforce layering (engine never sees game). Verified 2026-11-28.
