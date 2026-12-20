# Plan: migrate XPrinter driver setup to local NixOS configuration

## Problem

The repository currently assumes GitHub/Flake-based distribution and hard-codes a `.deb`
filename that is absent from the checkout. It also includes network-oriented `fetchurl`
and Flake instructions even though the desired setup is a cloned local repository and a
directly downloaded printer package.

## Approach

1. Replace the Flake/fetch-based installation flow with a `configuration.nix` example that:
   - instructs the user to clone the repository and keep it local;
   - uses `pkgs.callPackage /path/to/xprinter-cups-nix/default.nix {}`;
   - installs the resulting derivation under `services.printing.drivers`;
   - does not use `fetchFromGitHub`, flakes, or network package retrieval.
2. Update `default.nix` so `src` is selected automatically from the clone by enumerating
   local `.deb` files. Define and enforce one unambiguous package: require exactly one
   matching `xprinter-58_80_76-Linux-*_all*.deb` file and fail with a clear message if
   zero or multiple candidates are present. Remove unused `fetchurl` input and any
   absolute/hard-coded package name.
3. Keep the package as the XPrinter CUPS 58/80/76 mm driver package. State explicitly
   that it is suitable for all supported 58 mm, 80 mm, and 76 mm XPrinter printer models.
4. Update [README.md](/home/wynz/CodeProjectsHP/xprinter-cups-nix/README.md) to:
   - make local cloning and offline use the primary workflow;
   - direct users to download the Debian package themselves from
     `https://www.xprinter.net/companyfile/46.html`;
   - explain to place exactly one downloaded package in the cloned repository root;
   - remove all Flake installation and `fetchFromGitHub` examples;
   - document classic NixOS usage and CUPS setup.
5. Remove `flake.nix` so Flake support is no longer part of the repository. Adjust or
   remove other obsolete Flake-specific tooling/documentation if it conflicts with the
   local-configuration workflow.

## Verification

- Confirm no Flake or `fetchFromGitHub` references remain in repository documentation.
- Confirm only one supported local `.deb` is present for the build, or test the package
  detection failure paths without changing the host system.
- Build with the classic tools enabled only by runtime options, because the work machine
  does not enable Nix experimental commands:

  ```bash
  nix-build \
    --option sandbox true \
    --option allow-unfree true \
    -E 'let pkgs = import <nixpkgs> { config.allowUnfree = true; }; in pkgs.callPackage ./default.nix {}'
  ```

- Check the build output contains CUPS filter executables and XPrinter PPD files.
- Use the existing repository worktree without modifying host NixOS configuration and
  remove only build outputs created during testing.
