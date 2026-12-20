{
  lib,
  stdenv,
  cups,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
}:

let
  debFiles =
    builtins.filter
      (
        name:
        lib.hasPrefix "xprinter-58_80_76-Linux-" name
        && lib.hasInfix "_all" name
        && lib.hasSuffix ".deb" name
      )
      (builtins.attrNames (builtins.readDir ./.));

  debFile =
    if builtins.length debFiles == 0 then
      throw ''
        No XPrinter Debian package found in the cloned repository root.
        Download the package for yourself from
        https://www.xprinter.net/companyfile/46.html
        and place exactly one xprinter-58_80_76-Linux-*_all*.deb file there.
      ''
    else if builtins.length debFiles > 1 then
      throw ''
        Multiple XPrinter Debian packages found in the cloned repository root:
        ${builtins.concatStringsSep "\n" debFiles}

        Keep exactly one xprinter-58_80_76-Linux-*_all*.deb file in the
        repository root and retry the build.
      ''
    else
      builtins.head debFiles;
in
stdenv.mkDerivation rec {
  pname = "printer-driver-xprinter";
  version = "local";

  src = ./. + "/${debFile}";

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeWrapper
  ];

  buildInputs = [
    cups.lib
    cups
  ];

  # Don't unpack directly to $out
  unpackPhase = ''
    runHook preUnpack

    mkdir -p $TMPDIR/unpacked
    dpkg-deb -x $src $TMPDIR/unpacked

    runHook postUnpack
  '';

  # No separate build phase
  buildPhase = ''
    runHook preBuild
    runHook postBuild
  '';

  # Create the structure in $out and copy files there
  installPhase = ''
    runHook preInstall

    # Determine architecture
    ARCH=""
    case ${stdenv.hostPlatform.system} in
      x86_64-*) ARCH="-x64" ;;
      i686-*) ARCH="-x86" ;;
      aarch64-*) ARCH="-aarch64" ;;
      arm-*) ARCH="-armv7l" ;;
      *) echo "Unsupported architecture: ${stdenv.hostPlatform.system}" ; exit 1 ;;
    esac

    # Create proper directory structure
    mkdir -p $out/lib/cups/filter
    mkdir -p $out/share/cups/model/xprinter

    DRIVER_DIR="$(find "$TMPDIR/unpacked/opt" -type d -name printer-driver-xprinter -print -quit)"
    if [ -z "$DRIVER_DIR" ]; then
      echo "Could not locate printer-driver-xprinter inside the Debian package"
      exit 1
    fi

    # Copy binary driver files for the correct architecture
    # Use names with the -xprinter suffix as expected in PPD files
    cp -v "$DRIVER_DIR/bin/rastertosnailep$ARCH" $out/lib/cups/filter/rastertosnailep-xprinter
    cp -v "$DRIVER_DIR/bin/mvimg.sh" $out/lib/cups/filter/

    for filter in rastertosnailep2 rastertosnailppli rastertosnailtspl rastertosnailtspl2 rastertosnailxpl rastertosnailzpl rastertosnailzpl2; do
      if [ -e "$DRIVER_DIR/bin/$filter$ARCH" ]; then
        cp -v "$DRIVER_DIR/bin/$filter$ARCH" "$out/lib/cups/filter/$filter-xprinter"
      fi
    done
    chmod +x $out/lib/cups/filter/*

    # Copy printer PPD files
    cp -v $TMPDIR/unpacked/usr/share/cups/model/xprinter/* $out/share/cups/model/xprinter/

    # Make sure paths in PPD files are correct, without changing filter file names
    for file in $out/share/cups/model/xprinter/*.ppd; do
      sed -i "s|/opt/xprinter/printer-driver-xprinter/bin/|$out/lib/cups/filter/|g" "$file"
    done

    runHook postInstall
  '';

  meta = with lib; {
    description = "Printer driver for Xprinter printers";
    homepage = "https://www.xprinter.net/";
    license = licenses.unfree;
    platforms = platforms.linux;
    maintainers = [ maintainers.fnltochka ];
  };
}
