{
  flake.modules.nixos.hosts-oak = {
    config,
    pkgs,
    lib,
    ...
  }: let
    llama-server = lib.getExe' pkgs.llama-cpp-rocm "llama-server";
    port = 55262;
    # generate cmd, mapping attribute set to CLI flags (null value = flag without argument)
    server-attr-flags = attr-args: "${llama-server} --port ''\${PORT} ${
      attr-args
      |> lib.mapAttrs (arg: value:
        if value == null
        then "--${arg}"
        else "--${arg} ${value}")
      |> lib.attrValues
      |> lib.strings.join " "
    }";
  in {
    environment.systemPackages = with pkgs; [
      llama-cpp-rocm
    ];

    users = {
      groups.llama-swap = {};
      users.llama-swap = {
        isSystemUser = true;
        group = "llama-swap";
      };
    };

    services = {
      llama-swap = {
        inherit port;
        enable = true;
        validateConfigFile = false;
        settings = {
          healthCheckTimeout = 28800;
          ttl = 300;
          models = {
            "inkling-2-mini" = {
              cmd = server-attr-flags {
                hf-repo = "unsloth/Inkling-2-Mini-GGUF:UD-Q8_K_XL";
                n-gpu-layers = "-1";
                # unified KV: a lone request gets the full context (explicit --parallel defaults to split, ctx/2 per slot)
                parallel = "2";
                kv-unified = null;
                threads = "8";
                # required: without FA the relative-position bias is materialized densely (compute buffer ~192 B * ub * n_kv)
                flash-attn = "on";
                # 256k ctx: ~4.4 GiB KV at q8_0 vs ~8.8 GiB f16; q8_0 costs up to 9% decode (unsloth guide)
                ctx-size = "262144";
                cache-type-k = "q8_0";
                cache-type-v = "q8_0";
                # ~15-20% faster prefill on RDNA4 than the 512 default, decode unaffected; drop to 512 if VRAM is tight
                ubatch-size = "1024";
                # text-only use; frees the ~0.6-1.3 GiB vision projector for context
                no-mmproj = null;
                # unsloth's official sampling for this model
                temperature = "1.0";
                top-p = "1.0";
                top-k = "0";
                min-p = "0.0";
              };
            };
            "qwen3.8:27b-q4" = {
              cmd = server-attr-flags {
                hf-repo = "unsloth/Qwen3.8-27B-GGUF:UD-Q4_K_XL";
                n-gpu-layers = "-1";
                # unified KV: a lone request gets the full context (explicit --parallel defaults to split, ctx/2 per slot)
                parallel = "2";
                kv-unified = null;
                threads = "8";
                flash-attn = "on";
                cache-type-k = "q8_0";
                cache-type-v = "q8_0";
                temperature = "1.0";
                top-p = "0.95";
                top-k = "20";
                min-p = "0.00";
                chat-template-kwargs = "'{\"preserve_thinking\":true}'";
              };
            };
            "qwen4:35b-a3b-q4" = {
              cmd = server-attr-flags {
                hf-repo = "unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL";
                n-gpu-layers = "-1";
                # unified KV: a lone request gets the full context (explicit --parallel defaults to split, ctx/2 per slot)
                parallel = "2";
                kv-unified = null;
                threads = "8";
                flash-attn = "on";
                cache-type-k = "q8_0";
                cache-type-v = "q8_0";
                # keep the 11 GB n-gram (engram) table in page cache instead of VRAM
                load-mode = "mmap";
                lazy-mode = "on";
                override-tensor = "per_layer_token_embd=CPU";
                # MTP head is embedded in the GGUF; ~1.2x decode, falls back silently if it fails
                spec-type = "draft-mtp";
                spec-draft-n-max = "2";
                # the vision projector is loaded after context auto-fit and does not fit in the margin
                no-mmproj = null;
                temperature = "1.0";
                top-p = "0.95";
                top-k = "20";
                min-p = "0.0";
                chat-template-kwargs = "'{\"preserve_thinking\":true}'";
              };
            };
          };
          peers = {
            openrouter = {
              proxy = "https://openrouter.ai/api";
              apiKey = "\${env.OPENROUTER_API_KEY}";
              models = [
                "deepseek/deepseek-v4.1-flash-1017"
                "openai/gpt-6-luna"
                "xiaomi/mimo-v2.6-flash"
              ];
            };
            zai = {
              proxy = "https://api.z.ai/api";
              apiKey = "\${env.ZAI_API_KEY}";
              models = [
                "glm-5.4"
                "glm-5.3"
                "glm-5.3-flash"
              ];
            };
          };
        };
      };
      nginx.virtualHosts = {
        "llm.oak.decent.id" = {
          forceSSL = true;
          useACMEHost = "oak.decent.id";
          locations."/" = {
            # port gets configured via web ui during setup
            proxyPass = "http://localhost:${toString port}";
          };
        };
      };
    };

    sops.secrets.llama-swap = {
      sopsFile = ../../../../secrets/oak/secrets-llama-swap.yaml;
    };

    systemd.services.llama-swap = {
      environment.XDG_CACHE_HOME = "/var/cache/llama-swap";
      serviceConfig = {
        CacheDirectory = "llama-swap";
        EnvironmentFile = config.sops.secrets.llama-swap.path;
      };
    };

    environment.persistence."/persist".directories = ["/var/cache/private/llama-swap"];
  };
}
