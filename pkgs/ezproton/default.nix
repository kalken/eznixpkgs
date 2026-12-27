# ezproton/default.nix
{
  lib,
  stdenvNoCC,
  python3,
}:

stdenvNoCC.mkDerivation {
  pname = "ezproton";
  version = builtins.substring 0 7 (baseNameOf "${./.}"); # hash of this folder, changes only when the package does

  src = ./.;

  # Only Python's standard library is used; the shebang is patched to python3
  buildInputs = [ python3 ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cp ezproton.py $out/bin/ezproton
    chmod +x $out/bin/ezproton
    substituteInPlace $out/bin/ezproton --replace-fail '@version@' "$version"
    patchShebangs $out/bin/ezproton
    runHook postInstall
  '';

  meta = with lib; {
    description = "Installs the latest Proton-GE and/or CachyOS Proton into Steam's compatibilitytools.d, always presented as GE-Proton-Latest / Proton-CachyOS-Latest";
    homepage = "https://github.com/GloriousEggroll/proton-ge-custom";
    license = licenses.gpl3;
    platforms = platforms.linux;
    mainProgram = "ezproton";
  };
}
