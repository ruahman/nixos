{ pkgs, ... }:

{
  # Ollama — local LLM server on 127.0.0.1:11434.
  # CPU build: on this machine (i9-13900H, Iris Xe) WSL only offers Vulkan through
  # Mesa's experimental Direct3D 12 driver, and llama3.2:3b timed out on it, while
  # the CPU did ~16 tok/s generation, ~113 tok/s prompt (757-token prompt).
  # Speeds below are CPU generation with a short prompt.
  services.ollama = {
    enable = true;
    package = pkgs.ollama-cpu;
    # Pulled automatically by ollama-model-loader.service after ollama starts.
    loadModels = [
      "qwen3.5:4b" # ~3.3 GB; default, better writing (~17 tok/s)
      "qwen2.5-coder:3b" # ~1.9 GB; coding, fast (~23 tok/s)
    ];
  };
}
