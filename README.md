# RGB to Greyscale in Every Language

Converting an RGB image to greyscale using the luminance formula — implemented from scratch in as many languages as possible.

```
grey = 0.299 * R + 0.587 * G + 0.114 * B
```

Each implementation loads an image, applies the conversion pixel-by-pixel, and writes the greyscale result. All versions use [stb_image](https://github.com/nothings/stb) (or the language's native image libraries where appropriate) for I/O.

## Progress

| Language | Status | Directory |
|----------|--------|-----------|
| C        | Done   | [`c/`](c/) |
| C++      | Done   | [`cplusplus/`](cplusplus/) |
| CUDA     | Done   | [`cuda/`](cuda/) |
| Python   | Next   | — |
| Java     | Next   | — |
| Rust     | Next   | — |
| Go       | Next   | — |

## Quick Start

Every implementation lives in its own directory with a dedicated README. The general pattern is:

```bash
cd <language>/
# build (see each README for exact commands)
# run with the test image
./<binary> ../HeathJoker.png
```

### C

```bash
cd c/
gcc -o load_image load_image_example.c -lm
./load_image ../HeathJoker.png
```

### C++

```bash
cd cplusplus/
g++ -o grey greyscale.cpp -lm
./grey
```

### CUDA

```bash
cd cuda/
nvcc -O2 -o main main.cu -lm
./main ../HeathJoker.png
```

Requires the [CUDA Toolkit](https://developer.nvidia.com/cuda-downloads). See [`cuda/README.md`](cuda/README.md) for driver troubleshooting.

## The Formula

All implementations use the [ITU-R BT.601](https://en.wikipedia.org/wiki/Rec._601) luma coefficients:

```
Y = 0.299 * R + 0.587 * G + 0.114 * B
```

This weights green most heavily because human vision is most sensitive to green light. The C version also includes a naive average (`R/3 + G/3 + B/3`) for comparison.

## Repository Structure

```
.
├── HeathJoker.png          # Test image
├── c/                      # C implementation
│   ├── load_image_example.c
│   ├── stb_image.h
│   ├── stb_image_write.h
│   └── README.md
├── cplusplus/              # C++ implementation
│   ├── greyscale.cpp
│   ├── stb_image.h
│   ├── stb_image_write.h
│   └── README.md
└── cuda/                   # CUDA implementation
    ├── main.cu
    ├── stb_image.h
    ├── stb_image_write.h
    └── README.md
```

## Note

Boilerplate code written by AI. Logic (mostly) written by me.

## Contributing

Adding a new language? Create a directory, implement the greyscale conversion, include a README with build/run instructions, and open a PR.
