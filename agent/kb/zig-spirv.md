# zig 0.17.1 spir-v backend: what works for shaders

Source: compiler `src/codegen/spirv/CodeGen.zig` (local clone 31f157d8) and runs against the
khronos validation layer on an rtx 3070 ti, 2026-11-28.

## works

- `@extern(*addrspace(.push_constant) T, .{ .name = .. })` with an extern struct: gets Block.
- `@extern(*addrspace(.uniform) T, .{ .decoration = .{ .descriptor = .{ .set, .binding } } })`:
  ubo with Block; member offsets from the extern layout, arrays get ArrayStride = elem size,
  so use 16 byte elements for std140 (`extern struct` of four 32 bit fields).
- Images: `@SpirvType(.{ .image = .{ .usage = .{ .sampled = u32 }, .format = .unknown,
  .dim = .@"2d", .depth = .not_depth, .access = .unknown, .arrayed = false,
  .multisampled = false } })` in `addrspace(.constant)` with a descriptor decoration.
  Fetch with inline asm `OpLoad` + `OpImageFetch %R %img %p Lod %lod` (see
  `src/engine/renderers/vk/spirv/fetch.zig`). Descriptor type SAMPLED_IMAGE, no sampler.
- Flat inputs: `.decoration = .{ .flat = <location> }`.

## does not work

- `addrspace(.storage_buffer)` structs get no Block decoration -> invalid for vulkan.
  Use images or ubos instead.
- Field access on packed structs: "TODO (SPIR-V): implement field access for packed
  structs". Decode with shifts (`layout.get` uses `@bitOffsetOf`/`@bitSizeOf` at comptime).
- `i32 >> 4` emits `OpSConvert %i32 %u32_4` (same width) -> spirv-val error. Use
  `@divFloor(x, 16)`.
- No discard (`OpKill` is a terminator, inline asm cannot end a block). Output alpha 0 with
  blending instead.
- Building a packed struct from runtime values (`@bitCast(Quad{ .flip = runtime_bool })`)
  emits a mistyped `OpStore ... Aligned 1`. Build the word with shifts (`layout.put`).
- `@intCast` between `i32` and `u32` (debug safety check branch) emits a mistyped
  `OpStore ... Aligned 4`. Use `@bitCast` once the range is checked. Same for
  `@intCast(@abs(i))` to a signed type: count in the unsigned `@abs` result instead.
- `const r: i32 = if (c) 0 else @max(a - b, 0)` then `@bitCast(r)` to u32 emits an
  `OpBitwiseOr` typed u32 stored into the i32 variable (spirv-val: OpStore type mismatch).
  Write `var r: u32 = 0; if (!c and b < a) r = @bitCast(a - b);` (2026-11-28).
- Same family: `x = @max(0, @min(x, w - 1))` on an i32 var emits a mistyped OpStore
  (the comptime 0 narrows the type). Clamp with plain `if`s (2026-11-28).
- Find a mistyped `OpStore` without spirv-val: parse the .spv words (OpTypePointer 32,
  OpVariable 59, OpStore 62) and compare the pointee type with the stored value's type;
  the bad value's defining op and its operands point at the source expression.
- Uniform blocks (std140): an array member must start at a 16 byte offset, so padding as
  `_: [3]f32` after a scalar fails spirv-val ("member n at offset 20 is not aligned to
  16"). Pad with plain scalar fields instead (hit twice, 2026-11-28).
- Returned `[2]u32` arrays were replaced by a packed `u32` while hunting the above; not
  confirmed to be broken.
- Passing the push constant pointer into a function emits a mistyped `OpFunctionCall`
  argument. Declare `pc` once (`spirv/push.zig`) and import it where it is read.
- Shaders build with the project's optimize mode, so debug safety checks land in them.
- `@sin` works (lowers to GLSL.std.450).

## checking

No local spirv-val. The validation layer runs it on `vkCreateShaderModule` in debug builds:
run the game and `grep 'spirv-val' log`. Compile a shader alone:
`zig build-obj -target spirv32-vulkan -mcpu vulkan_v1_2 -fno-llvm -fno-lld <file>.zig`.
