# RGB to Greyscale (CUDA)

GPU version of RGB → greyscale using CUDA. Uses the same luminance formula as the C/C++ versions: `0.299*R + 0.587*G + 0.114*B`.

## Requirements

- [CUDA Toolkit](https://developer.nvidia.com/cuda-downloads) (nvcc)
- Input image at `../HeathJoker.png` (or change path in `greyscale.cu`)

## Build

From this directory:

```bash
nvcc -O2 -o grey_cuda greyscale.cu -lm
```

To target a specific GPU (optional; use the arch that matches your card or an older one for portability):

```bash
nvcc -O2 -arch=sm_50 -o grey_cuda greyscale.cu -lm
/usr/local/cuda-12.4/bin/nvcc -O2 -arch=sm_86 -o main main.cu 
```

**“CUDA driver version is insufficient for CUDA runtime version”:** Your driver is older than the toolkit you used to compile. Use a CUDA toolkit that matches your driver:

1. Check max supported version: `nvidia-smi` (see “CUDA Version” top-right).
2. Install that toolkit from the [CUDA archive](https://developer.nvidia.com/cuda-toolkit-archive) and use its `nvcc` to build (e.g. `/usr/local/cuda-11.8/bin/nvcc -O2 -o grey_cuda greyscale.cu -lm`).

## Run

```bash
./grey_cuda
```

Reads `../HeathJoker.png`, writes `output_cuda.png`, and prints GPU time in ms.

## Output

- `output_cuda.png` — greyscale image
- Console: `CUDA conversion took: X.XX ms`
