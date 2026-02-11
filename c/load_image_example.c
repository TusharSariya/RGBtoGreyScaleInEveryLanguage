/*
 * Minimal example: load an image with stb_image and print its dimensions.
 * Compile: gcc -o load_image load_image_example.c
 * Run:     ./load_image <image.png|image.jpg|...>
 */
#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv)
{
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <image file>\n", argv[0]);
        return 1;
    }

    int width, height, channels;
    // data is a char list where width*height*channels is pixel value at that chanel
    unsigned char *data = stbi_load(argv[1], &width, &height, &channels, 0);
    unsigned char *grey_img_luma = malloc(width*height);
    unsigned char *grey_img = malloc(width*height);
    if (!data) {
        fprintf(stderr, "Failed to load image: %s\n", stbi_failure_reason());
        return 1;
    }
    printf("First pixel: ");
    for (int c = 0; c < channels; c++)
        printf("%u ", data[c]);
    printf("\n");

    for (int i=0; i < width*height;i++) {
        unsigned char red = data[i*3];
        unsigned char green = data[i*3+1];
        unsigned char blue = data[i*3+2];
        //these magic numbers are standard
        grey_img_luma[i] = (unsigned char)(0.299*red + 0.587*green + 0.114*blue);
        grey_img[i] = (unsigned char)(red/3 + green/3 + blue/3);
    }

    printf("Loaded: %dx%d, %d channels\n", width, height, channels);

    // stbi_write_png(filename, width, height, channels, data, row_stride)
    // row_stride = 0 means "tight" (width * channels)
    if (!stbi_write_png("output.png", width, height, channels, data, 0)) {
        fprintf(stderr, "Failed to write PNG\n");
    }
    if (!stbi_write_png("output_grey.png", width, height, 1, grey_img, 0)) {
        fprintf(stderr, "Failed to write PNG\n");
    }
    if (!stbi_write_png("output_grey_luma.png", width, height, 1, grey_img_luma, 0)) {
        fprintf(stderr, "Failed to write PNG\n");
    }
    stbi_image_free(data);
    return 0;
}
