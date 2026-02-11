# Hello World in C

A minimal C program that prints "Hello, World!" to the terminal.

## Requirements

- A C compiler (e.g. GCC, Clang)

## Build

```bash
gcc -o hello hello.c
```

## Run

```bash
./hello
```

## Output

```
Hello, World!
```

---

## stb_image

[stb_image](https://github.com/nothings/stb) is a single-header C library for loading images (PNG, JPEG, BMP, TGA, etc.). It’s already in this project as `stb_image.h`.

### Setup

1. **Header in tree**  
   `stb_image.h` is in the project root. To refresh it from upstream:
   ```bash
   curl -sL -o stb_image.h "https://raw.githubusercontent.com/nothings/stb/master/stb_image.h"
   ```

2. **Use in your code**  
   In **exactly one** `.c` file, define the implementation and include the header:
   ```c
   #define STB_IMAGE_IMPLEMENTATION
   #include "stb_image.h"
   ```
   In other files, only `#include "stb_image.h"` (no `STB_IMAGE_IMPLEMENTATION`).

### Example: load and inspect an image

```bash
gcc -o load_image load_image_example.c -lm
./load_image your_image.png
```

### Basic API

- **Load from file:**  
  `unsigned char *data = stbi_load("file.png", &width, &height, &channels, desired_channels);`  
  Use `desired_channels = 0` for file’s native channels, or 1–4 to force grey, grey+alpha, rgb, rgba.
- **Free:**  
  `stbi_image_free(data);`
- **On failure:**  
  `stbi_failure_reason()` returns a short error string.
