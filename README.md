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
    return 0
```

The machine needs the Vulkan library.

## Files

```
vulkan.ura
vulkan/bindings.ura
vulkan/session.ura
vulkan/adapter.ura
vulkan/device.ura
vulkan/vulkan.ura
```

`bindings` is the C surface. The other files are the Ura wrapper.

If the library is missing, this package loads nothing. `gpu` then tries the next backend.
