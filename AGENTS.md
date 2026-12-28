# nix-config Conventions

## Repository

nix-config is a public monorepo defining Spencer's home lab and personal computers.

## Delegation
- Decide whether to delegate before you read any code.
- Broad searches (where something is handled, every caller of a function): launch a `scout`.
- A change that touches more than three files: launch a `worker` with the goal; don't read those files first.
- Independent parts: one subagent each, launched in parallel.
- A quick lookup in one file or a one-line edit: do it yourself.
- Don't redo a subagent's work to check it; read only the lines its report cites.
- You keep the decisions and write the final answer.

## Modules Concepts

This repo implements the [dendritic](https://github.com/mightyiam/dendritic) nix pattern. Every file in the modules directory is a flake-parts module, and they are all recursively imported in flake.nix. These modules are grouped by feature sets, and files may contain both nixos or homeManager modules.

Modules named:
- `flake.modules.nixos.<feature> = {...}:` are nixos modules
- `flake.modules.homeManager.<feature> = {...}:` are homeManager modules.
Where `<feature>` describes a program, service, or functional or logical grouping, and generally matches the directory the module lives in. `<feature>` is also an import group.

Import mechanics:
- Paths containing `/_` are excluded from recursive import (escape hatch for non-module helpers).
- Files assigning the same attrpath merge automatically (e.g. many `modules/core/*.nix` set `flake.modules.nixos.core`).
- `core` is a bundle every host imports; any other feature must be added to each host's `imports.nix` explicitly.
- Feature names may differ from their directory: `users/spencer` -> `user-spencer`; hosts use `hosts-<hostname>`.
- Modules with the pattern `hosts-<hostname>` are iterated to define `nixosConfigurations` that define each host. `hosts-<hostname>` modules are iterated and procedurally imported in `modules/flake-parts/host-configurations.nix`, and each of these modules imports its features in turn.
  - Hosts opt into features in `modules/hosts/<hostname>/imports.nix`: nixos via `imports = with config.flake.modules.nixos; [ ... ];`, homeManager via `home-manager.users.<user>.imports = with config.flake.modules.homeManager; [ ... ];`.
- Modules are evaluated twice: once in the flake-parts context, where `config.flake.modules.nixos.<feature>` is an attrset of module *functions* (not evaluated config), and again inside each host's `nixosSystem` (for modules listed in that host's `imports.nix`), where `config.flake` does not exist.
- Feature modules must not read `config.flake.*`. Host-tunable values consumed by a feature module belong in `this.*` option containers — that is why `modules/this/` is pure options.
- Single-host stateful services live in `modules/hosts/<host>/services/<name>.nix` as one self-contained file (service + nginx vhost + sops + persistence), picked up by recursion — no wiring in `imports.nix`. Feature modules under `modules/<feature>/` are for capabilities shared across hosts. Ask which applies before creating a new directory.

## Conventions

- Custom options under `this.*` in `modules/this/`, are pure option containers (no config, only evaluated in other modules to drive config). Use `this-share-home` to mirror nixos options into homeManager users.
- Root filesystem is ephemeral (impermanence): services introducing stateful paths must persist them via `environment.persistence."/persist"` or `home.persistence`.
- Prefer `lib.mkDefault` for values hosts may override.
- `config.assertions` go at the bottom of the config block, not alphabetized with primary config.

## Validating with nix

- `nix flake` / `nix eval` evaluate the flake's git state, not the working tree. New files must be `git add`-ed before they are visible to evaluation.
- Be specific when querying paths:
  - For `flake.module.nixos` nixos modules query `.#nixosConfigurations.<host>.config.<path>`
  - For `flake.module.homeManager` home-manager modules query `.#nixosConfigurations.<host>.config.home-manager.users.spencer.<path>`
- Prefer full paths where possible, `nix eval <path> --json | jq <query>` as a second preference.

## Directory Structure

```
.
├── .sops.yaml                # SOPS keys and file rules
├── flake.nix                 # flake entrypoint, inputs, flake-parts init, and recursive import
├── modules/                  # flake-parts modules
│   ├── <feature>/            # logical grouping, entire module gets imported together
│   │   ├── default.nix       # module entrypoint and primary config
│   │   ├── *.nix             # additional tools, software, or split config
│   ├── ai/                   # AI harnesses: shared system prompt in common/, one module per harness
│   ├── flake-parts/          # flake modules, define attributes of the traditional flake schema
│   ├── hosts/                # host modules, one per nixosConfigurations
│   │   ├── <hostname>/       # per host config (magnolia, oak, pando1, pando2, warden)
│   │   │   ├── default.nix   # host specific external `inputs` imports and config
│   │   │   ├── imports.nix   # host module imports
│   │   │   └── services/     # host specific services
│   ├── hyperparabolic/       # modules structred for import in external flakes
│   └── this/                 # config container modules for re-use in this repo
├── scripts/                  # bootable usb stick debugging and bootstrapping bash scripts
├── secrets/                  # SOPS secrets, structured by hosts and services
└── templates/                # nix flake language specific development templates
```

## Secrets

- Secrets are managed with `sops-nix` (nix module) and `pass` password manager.
  - User keys both are PGP encryption key `C4DCAD1C91E50F606D1622F1C809ED22329061CE` on Spencer's YubiKey.
- **NEVER** attempt to read or derive host AGE keys.
- **NEVER** read secrets into context.
- Ask Spencer to update secrets asynchronously, providing a YAML template or `pass` path as appropriate.

## Code Style

- LF newlines.
- 2 space indentation, no tabs.
- Format files with alejandra, `nix fmt -- -q [files...]`. Format all changed files.
- Nix pipe operators (`|>`) are an experimental feature used in this repo. It is the reverse of function application: `f a` == `a |> f`.
  - Prefer pipe operators over nesting 3+ functions for improved readability.

## Commit messages

Prefer semantic commits - `type(optional scope) - summary`
- types: `feat`, `fix`, `docs`, `refactor`, `chore`, `style`.
- scope: Usually just module, unless there are cross cutting concerns.
- body: short and factual, what changed rather than the reasoning behind it
