# XPrinter CUPS Driver for NixOS

This repository packages the official XPrinter CUPS Debian driver for NixOS. The
package is suitable for XPrinter models in the 58 mm, 80 mm, and 76 mm families.
For a true offline installation, clone this repository and keep the clone on the
target machine. This repository does not download or redistribute the Debian
package.

## Prepare the package

1. Clone the repository:

   ```bash
   git clone https://github.com/kekneus373/xprinter-cups-nix.git
   cd xprinter-cups-nix
   ```

2. Download the Debian package yourself from
   [XPrinter's official download page](https://www.xprinter.net/companyfile/46.html).
3. Place exactly one file matching `xprinter-58_80_76-Linux-*_all*.deb` in the
   repository root. The Nix expression finds it automatically.

No `fetchFromGitHub` source or Flake is used. Building after cloning is an offline,
local-path installation as long as dependencies are already present in the Nix store.

## Add it to `configuration.nix`

Edit `/etc/nixos/configuration.nix` and add the local package:

```nix
{ config, pkgs, ... }:

let
  xprinter-driver = pkgs.callPackage
    /home/your-user/xprinter-cups-nix/default.nix
    {};
in
{
  nixpkgs.config.allowUnfree = true;

  services.printing = {
    enable = true;
    drivers = [ xprinter-driver ];
  };
}
```

Replace `/home/your-user/xprinter-cups-nix` with the actual clone path. Rebuild the
system normally with `sudo nixos-rebuild switch`.

## Supported Architectures

The package supports the following architectures:

- x86_64 (x64)
- i686 (x86)
- aarch64 (ARM64)
- armv7l (ARM 32-bit)

## CUPS Setup

After installing the driver, you need to:

1. Make sure the CUPS service is running: `sudo systemctl restart cups`
2. Open the CUPS web interface: `http://localhost:631`
3. Add a printer through the CUPS interface
4. When selecting a driver, find your model in the XPrinter list

## Troubleshooting

If you encounter issues with the driver:

1. Check CUPS logs: `journalctl -u cups`
2. Ensure your printer model is in the supported list (PPD files)
3. Make sure you selected the correct driver for your printer model
4. Build a local package with classic Nix tools (which work without enabling Nix
   experimental commands):

   ```bash
   nix-build \
     --option sandbox true \
     --option allow-unfree true \
     -E 'let pkgs = import <nixpkgs> { config.allowUnfree = true; }; in pkgs.callPackage ./default.nix {}'
   ```

   The command only builds in the current worktree and does not change host NixOS
   configuration.

## License

This package is distributed under the same license as the original XPrinter driver.
