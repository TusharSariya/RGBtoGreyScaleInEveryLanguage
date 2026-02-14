# Learning Path: GPU Kernel Engineer

A roadmap from where you are now (basic CUDA kernels with shared memory) to employable kernel engineer. Roughly 6-12 months of focused work depending on pace.

---

## Phase 1: CUDA Fundamentals (You Are Here)

**Goal:** Comfortable writing correct kernels with shared memory and understanding the execution model.

### What you've done
- [x] Per-element kernel (greyscale — one thread per pixel, independent)
- [x] Shared memory tiling with halo (blur — cooperative loading, `__syncthreads`)
- [x] Host-device memory management (`cudaMalloc`, `cudaMemcpy`)
- [x] 2D grid/block indexing, bounds checking

### What to do next
- [ ] **Parallel reduction** — sum an array of N numbers down to a single value
  - Start naive (global memory, tree reduction)
  - Optimize: sequential addressing to avoid bank conflicts
  - Optimize: warp-level with `__shfl_down_sync` (no shared memory needed for last 32 elements)
  - This is the single most important primitive for ML kernels
- [ ] **Prefix scan (parallel scan)** — given [1,2,3,4], produce [1,3,6,10]
  - Blelloch scan algorithm
  - Used in stream compaction, radix sort, and attention masks
- [ ] **Histogram** — introduces atomics (`atomicAdd`)
  - Then optimize with shared memory privatization to reduce contention

### Resources
- NVIDIA CUDA C Programming Guide, chapters 1-5 (the actual manual — dense but authoritative)
- "Programming Massively Parallel Processors" by Hwu, Kirk & El Hajj (the textbook)
- NVIDIA's cuda-samples repo on GitHub (working examples of every pattern)

---

## Phase 2: The Core ML Kernels

**Goal:** Write the 5 kernels that make up a transformer, from scratch.

### Kernels to implement (in order)

- [ ] **Tiled GEMM (matrix multiply)**
  - Naive version first (one thread computes one output element)
  - Tiled with shared memory (same pattern as your blur — load tiles, compute, write back)
  - Verify correctness against cuBLAS
  - Profile with `nsys` or `ncu` and understand where the bottleneck is
  - Stretch: vectorized loads (`float4`), double buffering, register tiling

- [ ] **Softmax**
  - Online softmax (numerical stability: subtract max before exp)
  - Warp-level reduction for max and sum
  - One block per row, threads cooperate on the reduction
  - Verify against PyTorch's `F.softmax`

- [ ] **LayerNorm**
  - Two-pass: mean reduction, then variance reduction, then normalize+scale
  - Fuse into fewer passes (Welford's online algorithm for single-pass mean+variance)
  - Verify against PyTorch's `nn.LayerNorm`

- [ ] **Element-wise activations** (easy wins)
  - ReLU, GELU, SiLU/Swish
  - Fused residual + activation (avoid extra global memory round-trip)

- [ ] **Fused attention (FlashAttention-style)**
  - Tiled Q, K, V in shared memory
  - Online softmax to avoid materializing the full N×N attention matrix
  - This is the boss fight — combines tiled GEMM + online softmax + careful bookkeeping
  - Read the FlashAttention-2 paper and Tri Dao's blog post

### How to verify
- Write a small PyTorch script that runs the equivalent operation
- Dump the input tensors to binary files, load them in your CUDA code
- Compare outputs element-wise (allow small floating-point tolerance)

### Resources
- Simon Boehm's "How to Optimize a CUDA Matmul" blog post (best GEMM tutorial that exists)
- Lei Mao's blog (great CUDA kernel walkthroughs)
- FlashAttention-2 paper (Tri Dao, 2023)
- CUTLASS source code (NVIDIA's template library for GEMM — study it, don't use it blindly)

---

## Phase 3: Profiling and Optimization

**Goal:** Understand *why* a kernel is slow and know how to fix it.

### Skills to build

- [ ] **nsys (Nsight Systems)** — timeline view of kernel launches, memcpys, gaps
  - Learn to spot: kernel launch overhead, unnecessary memcpys, idle GPU time
- [ ] **ncu (Nsight Compute)** — deep kernel analysis
  - Memory throughput vs peak (are you bandwidth-bound?)
  - Compute throughput vs peak (are you compute-bound?)
  - Occupancy (are enough warps in flight to hide latency?)
  - Warp stall reasons (what are threads actually waiting on?)
- [ ] **Roofline model** — the mental framework for all optimization
  - Compute arithmetic intensity (FLOPs / bytes loaded)
  - Plot against the roofline to see if you're memory-bound or compute-bound
  - This tells you which optimization to try next

### Optimization techniques to learn

- [ ] **Memory coalescing** — adjacent threads access adjacent memory
- [ ] **Bank conflict avoidance** — pad shared memory to avoid serialization
- [ ] **Occupancy tuning** — balance registers, shared memory, and block size
- [ ] **Instruction-level parallelism** — unroll loops, use independent instructions
- [ ] **Double buffering** — overlap compute with next tile's memory load
- [ ] **Vectorized loads** — `float4` loads 128 bits at once instead of 32

### Benchmarks to hit
- Tiled GEMM should reach 50-70% of cuBLAS performance
- Softmax should match or beat PyTorch's native implementation
- If you can explain *why* the remaining gap exists, that's interview-ready

### Resources
- NVIDIA Nsight Compute documentation
- "Roofline: An Insightful Visual Performance Model" (Williams et al.)
- NVIDIA GPU architecture whitepapers (Ampere, Hopper — understand the hardware)

---

## Phase 4: Advanced Topics (Pick Your Direction)

**Goal:** Specialize in the area that interests you most.

### Option A: Tensor Cores and Mixed Precision
- [ ] Understand FP16, BF16, TF32, FP8 — what each sacrifices and why it's worth it
- [ ] `wmma` API (warp matrix multiply-accumulate) — use tensor cores directly
- [ ] Mixed precision GEMM: FP16 inputs, FP32 accumulation
- [ ] Study CUTLASS deeply — it's the reference implementation
- [ ] Quantized kernels: INT8/INT4 GEMM with dequantization (powers LLM inference)

### Option B: Kernel Fusion and Code Generation
- [ ] Learn Triton (OpenAI) — write kernels in Python that compile to efficient GPU code
- [ ] Understand how PyTorch's `torch.compile` fuses operations
- [ ] Study TVM or MLIR for how ML compilers work
- [ ] Write a custom PyTorch extension using `torch.utils.cpp_extension`

### Option C: Distributed / Multi-GPU
- [ ] NCCL — collective communication (all-reduce, all-gather)
- [ ] Tensor parallelism — split a single GEMM across GPUs
- [ ] Pipeline parallelism — split model layers across GPUs
- [ ] Overlap communication with computation
- [ ] NVLink, InfiniBand — understand the interconnect

### Option D: Inference Optimization
- [ ] KV-cache management for LLM serving (PagedAttention / vLLM)
- [ ] Speculative decoding
- [ ] Continuous batching
- [ ] Weight quantization (GPTQ, AWQ) and writing the dequant kernels
- [ ] Study llama.cpp and TensorRT-LLM source code

---

## Phase 5: Portfolio and Job Readiness

**Goal:** Have tangible proof of your skills.

### Projects that get you hired

- [ ] **Transformer inference in CUDA from scratch**
  - Load real GPT-2 weights, run inference, produce correct text
  - All kernels written by you (GEMM, softmax, layernorm, GELU, attention)
  - Benchmark against PyTorch baseline and explain the performance gaps
  - This alone is a standout portfolio piece

- [ ] **FlashAttention implementation**
  - Your own version, with benchmarks showing the memory savings
  - Blog post explaining the algorithm and your implementation choices

- [ ] **Contribute to an open-source project**
  - Good targets: CUTLASS, vLLM, llama.cpp, Triton, FlashAttention
  - Even small PRs (fix a bug, add a benchmark, optimize a kernel) show you can work in real codebases

### Interview prep
- Be ready to whiteboard a tiled GEMM and explain every optimization
- Know the memory hierarchy cold: registers → shared memory → L1/L2 → HBM
- Be able to look at a kernel and identify whether it's memory-bound or compute-bound
- Understand warp execution: SIMT, warp divergence, predication

### Companies to target
- **Hardware:** NVIDIA, AMD, Intel, Apple, Qualcomm
- **AI labs:** OpenAI, Anthropic, Google DeepMind, Meta FAIR, xAI, DeepSeek
- **Inference/serving:** vLLM team, Anyscale, Together AI, Fireworks AI, Groq
- **ML frameworks:** PyTorch team (Meta), JAX team (Google), Modular (Mojo)
- **Quant finance:** Citadel, Two Sigma, Jane Street (HPC/GPU roles)

---

## Suggested Timeline

| Month | Focus | Milestone |
|-------|-------|-----------|
| 1 | Phase 1: reductions, scan, histogram | Can reduce an array and explain warp shuffles |
| 2 | Phase 2: tiled GEMM | GEMM hits >50% cuBLAS, verified against PyTorch |
| 3 | Phase 2: softmax + layernorm + activations | All kernels correct, profiled with ncu |
| 4 | Phase 3: profiling deep dive | Can read an ncu report and identify bottlenecks |
| 5 | Phase 2: fused attention | Working FlashAttention-style kernel |
| 6 | Phase 5: full transformer inference | GPT-2 runs on your code, produces real text |
| 7-9 | Phase 4: pick a specialization | Depth in tensor cores, Triton, or distributed |
| 10-12 | Phase 5: open-source contributions + job prep | PR merged, blog posts written, interviewing |

---

## Key Principle

Every kernel is just simple math wrapped in memory choreography. The math never gets harder than multiply-add. What gets harder is making thousands of threads move data efficiently. That's the entire game.
