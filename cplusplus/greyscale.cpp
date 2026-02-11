#include <iostream>
#include <vector>
#include <chrono>
#include <filesystem>

#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"

int main() {
    std::string input_path = "../HeathJoker.png";
    int width, height, channels;

    // 1. Load using raw pointer (stb is a C library)
    unsigned char* raw_data = stbi_load(input_path.c_str(), &width, &height, &channels, 3);
    if (!raw_data) return -1;

    // 2. Immediately wrap in a vector for safety
    std::vector<unsigned char> img_data(raw_data, raw_data + (width * height * 3));
    stbi_image_free(raw_data); // Free the raw pointer immediately

    // 3. Prepare output vector
    std::vector<unsigned char> gray_data(width * height);

    // 4. Conversion with timing
    auto start = std::chrono::high_resolution_clock::now();

    for (size_t i = 0; i < (size_t)width * height; ++i) {
        float r = img_data[i * 3];
        float g = img_data[i * 3 + 1];
        float b = img_data[i * 3 + 2];
        gray_data[i] = static_cast<unsigned char>(0.299f * r + 0.587f * g + 0.114f * b);
    }

    auto end = std::chrono::high_resolution_clock::now();
    std::chrono::duration<double, std::milli> duration = end - start;

    std::cout << "CPU Conversion took: " << duration.count() << " ms" << std::endl;

    // 5. Save
    stbi_write_jpg("output_cpp.jpg", width, height, 1, gray_data.data(), 100);

    return 0;
}