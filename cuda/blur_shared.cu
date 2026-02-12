#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"
#include <stdio.h>
#include <stdlib.h>
#include <cuda_runtime.h>

#define N 1024

#define BLOCK_SIZE 16
#define RADIUS 1
#define TILE (BLOCK_SIZE + 2 * RADIUS)

#define CUDA_CHECK(call)                                                      \
    do {                                                                      \
        cudaError_t err = call;                                               \
        if (err != cudaSuccess) {                                             \
            fprintf(stderr, "CUDA error at %s:%d: %s\n", __FILE__, __LINE__, \
                    cudaGetErrorString(err));                                  \
            exit(1);                                                          \
        }                                                                     \
    } while (0)

// 3x3 blur: radius 1, tile = block + halo on all sides
__global__ void uniform(unsigned char *data, unsigned char *out, int width, int height) {
    // Tile in shared: TILE x TILE pixels (TILE = BLOCK_SIZE + 2*RADIUS)
    __shared__ unsigned char s_data[TILE][TILE * 3];

    int tile_start_x = blockIdx.x * BLOCK_SIZE - RADIUS;
    int tile_start_y = blockIdx.y * BLOCK_SIZE - RADIUS;

    int tid = threadIdx.y * blockDim.x + threadIdx.x;
    int num_threads = blockDim.x * blockDim.y;

    for (int i = tid; i < TILE * TILE; i += num_threads) {
        int ly = i / TILE;
        int lx = i % TILE;
        int gy = tile_start_y + ly;
        int gx = tile_start_x + lx;

        // Clamp to image bounds for halo pixels outside image
        gy = max(0, min(gy, height - 1));
        gx = max(0, min(gx, width - 1));

        int src = (gy * width + gx) * 3;
        s_data[ly][lx * 3 + 0] = data[src + 0];
        s_data[ly][lx * 3 + 1] = data[src + 1];
        s_data[ly][lx * 3 + 2] = data[src + 2];
    }

    __syncthreads();

    int row = blockIdx.y * blockDim.y + threadIdx.y;
    int col = blockIdx.x * blockDim.x + threadIdx.x;
    if (row >= height || col >= width) return;

    // Blur 3x3: center in shared is (threadIdx.y + RADIUS, threadIdx.x + RADIUS)
    int cy = threadIdx.y + RADIUS;
    int cx = threadIdx.x + RADIUS;
    int out_idx = (row * width + col) * 3;

    for (int c = 0; c < 3; c++) {
        float sum = 0.f;
        for (int dy = -RADIUS; dy <= RADIUS; dy++) {
            for (int dx = -RADIUS; dx <= RADIUS; dx++) {
                sum += s_data[cy + dy][(cx + dx) * 3 + c];
            }
        }
        out[out_idx + c] = (unsigned char)(sum / 9.f);
    }
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <image file>\n", argv[0]);
        return 1;
    }

    int width, height, channels;
    // data is a char list where width*height*channels is pixel value at that chanel
    unsigned char *data = stbi_load(argv[1], &width, &height, &channels, 0);
    if (!data) {
        fprintf(stderr, "Failed to load image: %s\n", stbi_failure_reason());
        return 1;
    }

    size_t bytes_color = (size_t)width * height * 3 * sizeof(unsigned char);
    unsigned char *out = static_cast<unsigned char*>(malloc(bytes_color));
    unsigned char *d_data, *d_out;

    CUDA_CHECK(cudaMalloc(&d_data, bytes_color));
    CUDA_CHECK(cudaMalloc(&d_out, bytes_color));

    CUDA_CHECK(cudaMemcpy(d_data, data, bytes_color, cudaMemcpyHostToDevice));

    dim3 threads(BLOCK_SIZE, BLOCK_SIZE);
    dim3 blocks((width + BLOCK_SIZE - 1) / BLOCK_SIZE, (height + BLOCK_SIZE - 1) / BLOCK_SIZE);

    uniform<<<blocks, threads>>>(d_data, d_out, width, height);

    CUDA_CHECK(cudaMemcpy(out, d_out, bytes_color, cudaMemcpyDeviceToHost));

    if (!stbi_write_png("output_blur_uniform.png", width, height, 3, out, 0)) {
        fprintf(stderr, "Failed to write PNG\n");
    }

    cudaFree(d_data);
    cudaFree(d_out);
    free(out);
    stbi_image_free(data);
    return 0;
}
