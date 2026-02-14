#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"
#include <stdio.h>
#include <stdlib.h>
#include <cuda_runtime.h>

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

// 3x3 uniform blur using shared memory with halo region
__global__ void uniform_blur(unsigned char *image, unsigned char *out, int width, int height) {
    __shared__ unsigned char tile[TILE][TILE * 3];

    // Where this tile starts in the full image (shifted by RADIUS for halo)
    int tile_start_col = blockIdx.x * BLOCK_SIZE - RADIUS;
    int tile_start_row = blockIdx.y * BLOCK_SIZE - RADIUS;

    // --- Phase 1: Cooperatively load the tile (including halo) into shared memory ---
    int thread_id = threadIdx.y * blockDim.x + threadIdx.x;
    int threads_per_block = blockDim.x * blockDim.y;

    if (thread_id == 0 && blockIdx.x == 0 && blockIdx.y == 0) {
        printf("TILE*TILE = %d\n", TILE * TILE);
        printf("threads_per_block = %d\n", threads_per_block);
    }

    //this starts at the lower radi, and effectively iterates once* to find the upper side
    for (int i = thread_id; i < TILE * TILE; i += threads_per_block) {
        int local_row = i / TILE;
        int local_col = i % TILE;
        int global_row = tile_start_row + local_row;
        int global_col = tile_start_col + local_col;

        // Clamp to image bounds for halo pixels outside image
        global_row = max(0, min(global_row, height - 1));
        global_col = max(0, min(global_col, width - 1));

        int src_idx = (global_row * width + global_col) * 3;
        tile[local_row][local_col * 3 + 0] = image[src_idx + 0];
        tile[local_row][local_col * 3 + 1] = image[src_idx + 1];
        tile[local_row][local_col * 3 + 2] = image[src_idx + 2];
    }

    __syncthreads();

    // --- Phase 2: Each thread computes the blur for one output pixel ---
    int pixel_row = blockIdx.y * blockDim.y + threadIdx.y;
    int pixel_col = blockIdx.x * blockDim.x + threadIdx.x;
    if (pixel_row >= height || pixel_col >= width) return;

    // This thread's pixel center in the tile (offset by RADIUS due to halo)
    int center_row = threadIdx.y + RADIUS;
    int center_col = threadIdx.x + RADIUS;
    int out_idx = (pixel_row * width + pixel_col) * 3;

    for (int channel = 0; channel < 3; channel++) {
        float sum = 0.f;
        for (int offset_row = -RADIUS; offset_row <= RADIUS; offset_row++) {
            for (int offset_col = -RADIUS; offset_col <= RADIUS; offset_col++) {
                sum += tile[center_row + offset_row][(center_col + offset_col) * 3 + channel];
            }
        }
        out[out_idx + channel] = (unsigned char)(sum / 9.f);
    }
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <image file>\n", argv[0]);
        return 1;
    }

    int width, height, channels;
    unsigned char *image = stbi_load(argv[1], &width, &height, &channels, 0);
    if (!image) {
        fprintf(stderr, "Failed to load image: %s\n", stbi_failure_reason());
        return 1;
    }

    size_t image_bytes = (size_t)width * height * 3 * sizeof(unsigned char);
    unsigned char *result = static_cast<unsigned char*>(malloc(image_bytes));

    unsigned char *d_image, *d_result;
    CUDA_CHECK(cudaMalloc(&d_image, image_bytes));
    CUDA_CHECK(cudaMalloc(&d_result, image_bytes));
    CUDA_CHECK(cudaMemcpy(d_image, image, image_bytes, cudaMemcpyHostToDevice));

    dim3 threads(BLOCK_SIZE, BLOCK_SIZE);
    dim3 blocks((width + BLOCK_SIZE - 1) / BLOCK_SIZE, (height + BLOCK_SIZE - 1) / BLOCK_SIZE);

    uniform_blur<<<blocks, threads>>>(d_image, d_result, width, height);

    CUDA_CHECK(cudaMemcpy(result, d_result, image_bytes, cudaMemcpyDeviceToHost));

    if (!stbi_write_png("output_blur_uniform.png", width, height, 3, result, 0)) {
        fprintf(stderr, "Failed to write PNG\n");
    }

    cudaFree(d_image);
    cudaFree(d_result);
    free(result);
    stbi_image_free(image);
    return 0;
}
