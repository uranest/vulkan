# vulkan

Vulkan for Ura.

Open a GPU, read its name, or call the C side yourself.

## Use

```
use "@/core"
use "@/vulkan"

fn main() i32:
    match Vulkan::open():
        case ok(gpu):
            io::out($"{gpu.name()}\n")
        case fail(why):
            io::err($"{why}\n")
            return 1
        case pending():
            return 1
    return 0
```

The machine needs the Vulkan library.

## Files

```
_.ura
bindings/_.ura
session/_.ura
adapter/_.ura
adapter/list.ura
adapter/read.ura
adapter/rank.ura
device/_.ura
```

`bindings` is the C surface. The other files are the Ura wrapper.

If the library is missing, `Vulkan::open` fails with a clear reason. `gpu` then tries the next backend.

## Examples

This is a reusable library. It stays in [uranest](https://github.com/uranest).
Apps and demos that use it live on [mohammedhrima](https://github.com/mohammedhrima).
