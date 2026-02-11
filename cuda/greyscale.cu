/*
 * RGB to greyscale on GPU using CUDA.
 * Build: nvcc -o grey_cuda greyscale.cu -lm
 * Run:   ./grey_cuda
 */
#include <iostream>
#include <vector>
#include <cstring>

#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"

__global__ void rgb_to_grey_kernel(const unsigned char* __restrict__ rgb,
                                   unsigned char* __restrict__ grey,
                                   int width, int height)
{
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    int n = width * height;
    if (i >= n) return;

    float r = rgb[i * 3];
    float g = rgb[i * 3 + 1];
    float b = rgb[i * 3 + 2];
    grey[i] = (unsigned char)(0.299f * r + 0.587f * g + 0.114f * b);
}

int main()
{
    const char* input_path = "../HeathJoker.png";
    int width = 0, height = 0, channels = 0;
    unsigned char* raw_data = stbi_load(input_path, &width, &height, &channels, 3);
    if (!raw_data) {
        std::cerr << "Failed to load image: " << stbi_failure_reason() << std::endl;
        return -1;
    }

    size_t rgb_bytes = (size_t)width * height * 3;
    size_t grey_bytes = (size_t)width * height;

    unsigned char* d_rgb = nullptr;
    unsigned char* d_grey = nullptr;
    cudaError_t err;
    int n = 0, block_sz = 256, grid_sz = 0;
    float ms = 0.f;
    std::vector<unsigned char> grey_data;
    cudaEvent_t start = nullptr, stop = nullptr;

    err = cudaMalloc(&d_rgb, rgb_bytes);
    if (err != cudaSuccess) { std::cerr << "cudaMalloc d_rgb: " << cudaGetErrorString(err) << std::endl; goto cleanup_host; }
    err = cudaMalloc(&d_grey, grey_bytes);
    if (err != cudaSuccess) { std::cerr << "cudaMalloc d_grey: " << cudaGetErrorString(err) << std::endl; goto cleanup_device; }

    cudaEventCreate(&start);
    cudaEventCreate(&stop);

    err = cudaMemcpy(d_rgb, raw_data, rgb_bytes, cudaMemcpyHostToDevice);
    if (err != cudaSuccess) { std::cerr << "cudaMemcpy H2D: " << cudaGetErrorString(err) << std::endl; goto cleanup_device; }

    stbi_image_free(raw_data);
    raw_data = nullptr;

    n = width * height;
    grid_sz = (n + block_sz - 1) / block_sz;

    cudaEventRecord(start);
    rgb_to_grey_kernel<<<grid_sz, block_sz>>>(d_rgb, d_grey, width, height);
    err = cudaDeviceSynchronize();
    cudaEventRecord(stop);
    cudaEventSynchronize(stop);

    if (err != cudaSuccess) {
        std::cerr << "Kernel: " << cudaGetErrorString(err) << std::endl;
        goto cleanup_device;
    }

    cudaEventElapsedTime(&ms, start, stop);
    std::cout << "CUDA conversion took: " << ms << " ms" << std::endl;

    grey_data.resize(grey_bytes);
    err = cudaMemcpy(grey_data.data(), d_grey, grey_bytes, cudaMemcpyDeviceToHost);
    if (err != cudaSuccess) { std::cerr << "cudaMemcpy D2H: " << cudaGetErrorString(err) << std::endl; goto cleanup_device; }

    if (!stbi_write_png("output_cuda.png", width, height, 1, grey_data.data(), 0)) {
        std::cerr << "Failed to write output_cuda.png" << std::endl;
    }

cleanup_device:
    if (d_rgb) cudaFree(d_rgb);
    if (d_grey) cudaFree(d_grey);
    if (start) cudaEventDestroy(start);
    if (stop) cudaEventDestroy(stop);
cleanup_host:
    if (raw_data) stbi_image_free(raw_data);
    return 0;
}
