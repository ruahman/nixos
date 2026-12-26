{ pkgs, ... }:

{
  # Ollama — local LLM server on 127.0.0.1:11434.
  # Vulkan build: the Ryzen 3500U's Vega 8 iGPU (gfx902) isn't supported by ROCm.
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;
    # Ollama skips iGPUs by default; on this machine the iGPU benchmarked faster than
    # the CPU for qwen3.5:4b (7.7 vs 6.3 tok/s generation, 71 vs 52 tok/s prompt).
    environmentVariables.OLLAMA_IGPU_ENABLE = "1";
    # Pulled automatically by ollama-model-loader.service after ollama starts.
    loadModels = [
      "qwen3.5:4b" # ~3.3 GB; default, better writing (~7.5 tok/s on the iGPU)
      "llama3.2:3b" # ~2.0 GB; faster replies (~11.8 tok/s on the iGPU)
      "hermes3:3b" # ~2.0 GB; Nous Research Hermes 3 (Llama 3.2 base), ~12.8 tok/s
      "ministral-3:3b" # ~3.0 GB; Mistral Ministral 3 (vision + tools), ~10 tok/s
      "gemma3:4b" # ~3.3 GB; Google Gemma 3 (vision), ~8.1 tok/s on the iGPU
      "qwen2.5-coder:3b" # ~1.9 GB; coding, fast (~12.9 tok/s on the iGPU)
      "qwen2.5-coder:7b" # ~4.7 GB; coding, better code (~5.6 tok/s on the iGPU)
    ];
  };
}
