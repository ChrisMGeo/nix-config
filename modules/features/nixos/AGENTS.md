# features/nixos

Settings for NixOS hosts. These files load on top of the shared `features/*.nix` files, and only for NixOS hosts. The `wsl` platform counts as NixOS too.

## Files

| File | What it does |
| --- | --- |
| `base.nix` | Turns on NetworkManager, sets loose reverse-path filtering in the firewall, makes vim the default editor ($EDITOR) for every user, runs programs built for other Linux systems through nix-ld, sets the US English locale, and hard-links identical files in the store. |
| `nh.nix` | Installs nh, the Nix helper, and has it delete old generations and unused store paths every week. It keeps the last 30 days and at least the 5 newest generations. Sets no flake path, so run `nh os switch .` from the repository root. |
| `form-factor.nix` | Declares `machine.formFactor`, "desktop" or "laptop". On laptops it switches to the performance profile on the charger and to power-saver on battery. |

## Rules

- Put only NixOS options here. An option from nix-darwin does not exist on NixOS, so it fails.
- Declare an option here, but set a machine-specific value in the machine folder. For example, `reatan-x7-00/nixos/form-factor.nix` sets `machine.formFactor` for reatan-x7-00.

## Keeping this file current

When you change the files in this folder, update this file in the same change. If you add a subdirectory, give it an AGENTS.md and link it under Subdirectories. If you remove one, delete its AGENTS.md and its link. The full rules are in the root `AGENTS.md`.
