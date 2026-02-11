# C++ examples

C++ programs for hello world and RGB-to-greyscale conversion using stb_image.

## Requirements

- A C++ compiler (e.g. g++, Clang++)
- C++17 or later (for `std::chrono`; optional `std::filesystem` in greyscale.cpp)

## Hello World

```bash
g++ -o hello hello.cpp
./hello
```

Output: `Hello, World!`

## Greyscale (RGB → luminance)

Loads an image from the parent directory, converts to greyscale using the luminance formula (0.299R + 0.587G + 0.114B), and writes `output_cpp.jpg`.

**Build:**

```bash
g++ -o grey greyscale.cpp -lm
```

**Run** (from the `cplusplus` directory; expects e.g. `../HeathJoker.png` in the repo root):

```bash
./grey
```

**Output:** Prints conversion time in ms and writes `output_cpp.jpg` in the current directory.

### stb_image

Uses the same single-header libraries as the C version: `stb_image.h` and `stb_image_write.h` are in this folder. Refresh from upstream if needed:

```bash
curl -sL -o stb_image.h "https://raw.githubusercontent.com/nothings/stb/master/stb_image.h"
curl -sL -o stb_image_write.h "https://raw.githubusercontent.com/nothings/stb/master/stb_image_write.h"
```
