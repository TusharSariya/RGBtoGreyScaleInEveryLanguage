#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"
#include <stdio.h>
#include <stdlib.h>
#include <cuda_runtime.h>

#define N 1024

#define BLOCK_SIZE 16

#define CUDA_CHECK(call)                                                      \
    do {                                                                      \
        cudaError_t err = call;                                               \
        if (err != cudaSuccess) {                                             \
            fprintf(stderr, "CUDA error at %s:%d: %s\n", __FILE__, __LINE__, \
                    cudaGetErrorString(err));                                  \
            exit(1);                                                          \
        }                                                                     \
    } while (0)


__global__ void greyscale(unsigned char *data, unsigned char *grey_img, int width) {
    int row = blockIdx.y * blockDim.y + threadIdx.y;
    int col = blockIdx.x * blockDim.x + threadIdx.x;
    int idx = row*width+col;

    //row and col are the pixel specific pixel we want to change
    unsigned char red = data[idx*3];
    unsigned char green = data[idx*3+1];
    unsigned char blue = data[idx*3+2];

    //luma scale
    grey_img[idx] = (unsigned char)(0.299*red + 0.587*green + 0.114*blue);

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
    unsigned char *grey = static_cast<unsigned char*>(malloc(width*height));
    if (!data) {
        fprintf(stderr, "Failed to load image: %s\n", stbi_failure_reason());
        return 1;
    }

    printf("First pixel: ");
    for (int c = 0; c < channels; c++)
        printf("%u ", data[c]);
    printf("\n");

    size_t bytes_color = width * height * channels *sizeof(unsigned char);
    size_t bytes_grey = width * height * sizeof(unsigned char);


    unsigned char * d_data, *d_grey;

    //malloc to GPU
    CUDA_CHECK(cudaMalloc(&d_data, bytes_color));
    CUDA_CHECK(cudaMalloc(&d_grey, bytes_grey));

    //move from host to gpu
    CUDA_CHECK(cudaMemcpy(d_data, data, bytes_color, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(d_grey, grey, bytes_grey, cudaMemcpyHostToDevice));


    dim3 threads(BLOCK_SIZE, BLOCK_SIZE);
    //although each pixel has three values, each thread needs all three, 
    dim3 blocks((width + BLOCK_SIZE - 1) / BLOCK_SIZE, (height + BLOCK_SIZE - 1) / BLOCK_SIZE);

    greyscale<<<blocks,threads>>>(d_data,d_grey,width);

    CUDA_CHECK(cudaMemcpy(grey, d_grey, bytes_grey, cudaMemcpyDeviceToHost));

    if (!stbi_write_png("output.png", width, height, 1, grey, 0)) {
        fprintf(stderr, "Failed to write PNG\n");
    }

    return 0;
}
