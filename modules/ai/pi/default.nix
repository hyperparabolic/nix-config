{
  flake.modules.homeManager.ai-pi = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.this.pi;
    # contextWindow in tokens. Local models must fit what llama-server serves
    # (hosts/oak/services/ai.nix); peers are all 1M.
    llamaSwapModels =
      [
        # Locally hosted first, so defaultModel lands on one.
        {
          id = "qwen4:35b-a3b-q4";
          # native 1M; oak auto-fits to 366336, margin left for fit variance
          contextWindow = 327680;
        }
        {
          id = "inkling-2-mini";
          # matches ctx-size in ai.nix
          contextWindow = 262144;
        }
        {
          id = "qwen3.8:27b-q4";
          # native; fits in VRAM at q8_0 KV
          contextWindow = 262144;
        }
      ]
      ++ map (id: {
        inherit id;
        contextWindow = 1000000;
      }) [
        "deepseek/deepseek-v4.1-flash-1017"
        "openai/gpt-6-luna"
        "xiaomi/mimo-v2.6-flash"
        "zai/glm-5.3"
        "zai/glm-5.3-flash"
        "zai/glm-5.4"
      ];

    # Build a pi package that has no build step: the source tree is copied as-is
    # and pi discovers resources from its package.json pi manifest at load time.
    piPackage = {
      src,
      pname,
      version,
      npmDepsHash,
      npmInstallFlags ? ["--omit=dev"],
      lockFile ? null,
      forceEmptyCache ? false,
    }:
      pkgs.buildNpmPackage {
        inherit pname version npmDepsHash;
        inherit src npmInstallFlags forceEmptyCache;
        dontNpmBuild = true;
        # Packages without an upstream lockfile vendor one; npm ci requires it.
        postPatch = lib.optionalString (lockFile != null) ''
          cp ${lockFile} package-lock.json
        '';
        installPhase = ''
          mkdir -p $out
          cp -r . $out
        '';
      };

    # Build a pi package from a hash-checked pinned artifact: a git rev
    # (fetchFromGitHub) or, via tarballUrl, an immutable npm registry tarball
    # for when upstream's git tree needs a build step the sandbox cannot run
    # (e.g. its prepare downloads grammars). A moved or overwritten upstream
    # tag cannot change the built contents; a re-fetch fails the hash check.
    pinnedPackage = {
      owner ? null,
      repo ? null,
      rev ? null,
      tarballUrl ? null,
      version,
      hash,
      npmDepsHash,
      subdir ? null,
      pname ? repo,
      npmInstallFlags ? ["--omit=dev"],
      lockFile ? null,
      forceEmptyCache ? false,
    }:
      piPackage {
        inherit version npmDepsHash npmInstallFlags pname lockFile forceEmptyCache;
        src =
          if tarballUrl != null
          then
            pkgs.fetchzip {
              inherit hash;
              url = tarballUrl;
            }
          else if subdir != null
          then
            pkgs.runCommand "${pname}-${version}" {} ''
              cp -r ${
                pkgs.fetchFromGitHub {
                  inherit owner repo rev hash;
                }
              }/${subdir} $out
            ''
          else
            pkgs.fetchFromGitHub {
              inherit owner repo rev hash;
            };
      };

    # Third-party pi packages pinned to hash-checked artifacts. To upgrade,
    # bump version and hashes together after checking the upstream tag.
    pinnedPackages = [
      {
        # v0.48.0
        owner = "nicobailon";
        repo = "pi-web-access";
        rev = "896d75bec55e316726db287a870eb166c4e3f40c";
        version = "0.48.0";
        hash = "sha256-kvxwqQzvUEvBU8URxTCe4hGbWiUa41TbsdtdiM6+GqE=";
        npmDepsHash = "sha256-kmyoh7lvHssAhSBU2qKqk9ElGgm6Z5BZUtBjy1+hri4=";
      }
      {
        # v2.16.0 (no upstream release tag; pinned to a main commit)
        owner = "juicesharp";
        repo = "rpiv-mono";
        rev = "7c669d0837cd08497dc34c53a7a17fdfa1a949ee";
        version = "2.16.0";
        hash = "sha256-hmPAfdiw4M1/c6rRFPJNLJ4KZFyY17ukXg3APDNrPrM=";
        npmDepsHash = "sha256-Jyq650gApsdtpS6zO+AolHaorVrVJCtY+nQ2vnDDCKk=";
        subdir = "packages/rpiv-ask-user-question";
        pname = "rpiv-ask-user-question";
        # Pi supplies pi-coding-agent/pi-tui/typebox at runtime; do not bundle peers.
        npmInstallFlags = ["--omit=dev" "--omit=peer"];
        # The package ships no lockfile; vendor one (generated with the same
        # flags) so npm ci can compute npmDepsHash.
        lockFile = ./extensions/rpiv-ask-user-question.package-lock.json;
      }
      {
        # v5.3.3
        owner = "DietrichGebert";
        repo = "ponytail";
        rev = "7801d061243d7b753bad0e0b3c057cd250b11755";
        version = "5.3.3";
        hash = "sha256-CY0EifTY0UVc6/FPGVJjEfYEf/8QLsINQmoYYKZYh98=";
        npmDepsHash = "sha256-K39qZ0Ymq3Md3kHyfj2Gv6crFR9hRKhNgMDMbpvvVo8=";
        # The package ships no lockfile; vendor one (generated with the same
        # flags) so npm ci can run. It has no dependencies.
        lockFile = ./extensions/ponytail.package-lock.json;
        forceEmptyCache = true;
      }
      {
        # v4.9.0. Built from the registry tarball: the published package ships
        # the prepared dist/ and grammars/, the git tree does not.
        tarballUrl = "https://registry.npmjs.org/pi-lens/-/pi-lens-4.9.0.tgz";
        pname = "pi-lens";
        version = "4.9.0";
        hash = "sha256-opkJja7J53rhcD268/9W3pFYxEpWVFWaZNxvCs/J0oY=";
        npmDepsHash = "sha256-Krt2G+xKhueU7WKMxRyiQ+feDQw0M04VmeZDjIOVGRA=";
        # Pi supplies pi-coding-agent/pi-tui/typebox at runtime; do not bundle peers.
        npmInstallFlags = ["--omit=dev" "--omit=peer"];
        # The package ships no lockfile; vendor one (generated with the same
        # flags) so npm ci can compute npmDepsHash.
        lockFile = ./extensions/pi-lens.package-lock.json;
      }
      {
        # v0.91.0. Built from the registry tarball: the published package ships
        # the prepared bundle/, the git tree does not.
        tarballUrl = "https://registry.npmjs.org/pi-subagents/-/pi-subagents-0.91.0.tgz";
        pname = "pi-subagents";
        version = "0.91.0";
        hash = "sha256-rifteajbsiTHj2inbjiIrXsCHGxQkKDchPhr537sUpI=";
        npmDepsHash = "sha256-0kWxmrUjM5cIjNnXyR3GVfsVmUrWrUoZIMU9KngJY1w=";
        # Pi supplies pi-coding-agent/pi-tui/typebox at runtime; do not bundle peers.
        npmInstallFlags = ["--omit=dev" "--omit=peer"];
        # The package ships no lockfile; vendor one (generated with the same
        # flags) so npm ci can compute npmDepsHash.
        lockFile = ./extensions/pi-subagents.package-lock.json;
      }
    ];
  in {
    options.this.pi = {
      sandbox = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to enable the sandbox extensions, context, and skills.";
      };
    };

    config = {
      home.packages = with pkgs; [
        # gondolin image build deps
        cpio
        lz4
        e2fsprogs
      ];

      home.sessionVariables = {
        # pi-lens: LSPs and tools come from PATH (helix languages, dev shells);
        # never auto-install into ~/.pi-lens.
        PI_LENS_DISABLE_LSP_INSTALL = "1";
        PI_LENS_DISABLE_TOOL_INSTALL = "1";
      };

      xdg.configFile."pi/web-search.json".text = builtins.toJSON {
        searxngBaseUrl = "https://search.oak.decent.id";
        provider = "searxng";
        ssrf = {
          # SSRF guard blocks tailscale CGNAT addresses, permit these.
          allowRanges = ["100.64.0.0/10"];
        };
      };

      programs.pi-coding-agent = {
        enable = true;
        extraPackages = with pkgs; [
          (python3.withPackages (ps:
            with ps; [
              html2text
            ]))
        ];
        models = {
          providers = {
            llama-swap = {
              baseUrl = "https://llm.oak.decent.id/v1";
              api = "openai-responses";
              apiKey = "dummy";
              models = llamaSwapModels;
            };
          };
        };
        settings = {
          defaultModel = "llama-swap/${(builtins.head llamaSwapModels).id}";
          enabledModels = llamaSwapModels |> map (m: "llama-swap/${m.id}");

          skills = [./skills];

          # pi-subagents model tiering, cheapest-capable first. Builtin agents
          # otherwise inherit the parent session model. Tweak per role with
          # /subagents-models to inspect the live mapping.
          subagents = {
            # Tier 1 fast workhorse: recon, lookups, mechanical edits.
            defaultModel = "qwen4:35b-a3b-q4";
            defaultThinking = "medium";
            agentOverrides = {
              # Tier 1: cheap recon.
              scout = {
                model = "qwen4:35b-a3b-q4";
                thinking = "low";
              };
              researcher = {
                model = "qwen4:35b-a3b-q4";
                thinking = "medium";
              };
              # Tier 2 standard well-scoped: routine edits, focused review.
              worker = {
                model = "llama-swap/zai/glm-5.3";
                thinking = "medium";
              };
              reviewer = {
                model = "llama-swap/zai/glm-5.3";
                thinking = "high";
              };
              evidence-auditor = {
                model = "llama-swap/zai/glm-5.3";
                thinking = "medium";
              };
              delegate = {
                model = "qwen4:35b-a3b-q4";
                thinking = "medium";
              };
              # Tier 3 deep but bounded: hard, well-specified decisions only.
              oracle = {
                model = "llama-swap/zai/glm-5.4";
                thinking = "high";
              };
            };
          };

          packages =
            [
              # Currently have no local packages, but keeping this structure around for
              # writing more later if wanted.
              # (piPackage {
              #   pname = "pi-extensions-main";
              #   version = "unstable";
              #   src = ./extensions/main;
              #   # npmDepsHash = "sha256-5eMwGOLbqUyRWxOwZ8tZ2uFabE8y1fs3X4f7HTd2+9w=";
              # })
            ]
            ++ lib.optionals cfg.sandbox [
              (piPackage {
                pname = "pi-extensions-sandbox";
                version = "unstable";
                src = ./extensions/sandbox;
                npmDepsHash = "sha256-5eMwGOLbqUyRWxOwZ8tZ2uFabE8y1fs3X4f7HTd2+9w=";
              })
            ]
            ++ (pinnedPackages |> map pinnedPackage);
        };
      };
    };
  };
}
