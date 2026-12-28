# rpg (with zig)

![the game, standing still](docs/screenshot.png)

My first `zig` learning-project where I implement an 2d rpg game.
My main inspiration for this are the first _The Legend of Zelda_ Games in the early NES, SNES and GBC/GBA era.

- I try to be creative with the game's content, but that's not the main goal

## Challenges

- As less deps as possible
- High performance
- Abuse `zig`'s `comptime` and everything that comes with it (since `comptime` was my motivation to start with `zig`)
- Make use of `zig`'s other (advanced) features

## Dependencies

- `zig` `0.17.1`
- `vulkan` for graphical rendering
- `glfw` for platform-independent window frames

## Build

```bash
zig build
```

Windows (release only, no hot reload) needs the [Vulkan SDK](https://vulkan.lunarg.com/sdk/home)
and the [GLFW binaries](https://www.glfw.org/download), with their `lib-mingw-w64` folder renamed
to `lib`. The SDK is found by `%VULKAN_SDK%` (else `-Dvulkan=<dir>`). Example in PowerShell:

```powershell
zig build run -Dglfw=C:\glfw\glfw-3.5.1.bin.WIN64
```

## TODO

- allocators that differentiate game-lifetime-memory, and ephemeral memory
- not relying fully on std by implementing my own datastructures?