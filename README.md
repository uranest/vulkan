<p align="center">
  <img src="https://raw.githubusercontent.com/uranest/core/main/assets/logo.png" width="110" alt="Ura">
</p>

<h1 align="center">vulkan</h1>

<p align="center">
  Vulkan for <a href="https://github.com/uranest/ura">ura</a>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-0.0.1-2F74E8" alt="version 0.0.1">
</p>

---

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

## Native library

```
make          # install libvulkan if it is missing, any OS and arch
make check
```

`ura install` installs the Ura package. The C library is installed by `make` in that package folder. If the C library is missing, the package prints the full folder path and the command to copy: `make -C` followed by that path.

## Used by

This library stays in [uranest](https://github.com/uranest). These apps use it:

No demo app in this tree uses it yet.

## Ura

- Compiler: [uranest/ura](https://github.com/uranest/ura)
- Site: [uranest.github.io/website](https://uranest.github.io/website)
- Repos: [github.com/uranest](https://github.com/uranest)
