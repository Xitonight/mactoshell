{
  lib,
  stdenvNoCC,
  makeWrapper,
  quickshell,
  networkmanager,
  procps,
  coreutils,
  gawk,
}:
let
  pname = "mactoshell";
  version = "0.5.0"; # x-release-please-version

  # Include only runtime files; excludes .devenv, .git, .qmlls.ini, README.md, etc.
  src = lib.fileset.toSource {
    root = ./..;
    fileset = lib.fileset.unions [
      (lib.fileset.fileFilter (file: file.name != ".qmlls.ini") ./../src)
      ./../matugen/colors-quickshell.json
      ./mactoshell.sh
    ];
  };

  runtimeDeps = [
    networkmanager # nmcli for Network.qml
    procps # pgrep / pkill for CLI stop/restart/status
    coreutils # sleep / dirname / nohup
    gawk # awk for parsing OSD command output
  ];
in
stdenvNoCC.mkDerivation {
  inherit pname version src;

  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/${pname} $out/share/matugen $out/bin
    cp -r src/. $out/share/${pname}/
    cp matugen/colors-quickshell.json $out/share/matugen/colors-quickshell.json

    install -m 755 nix/mactoshell.sh $out/bin/${pname}
    substituteInPlace $out/bin/${pname} \
      --replace-fail "@quickshell@" "${lib.getExe quickshell}" \
      --replace-fail "@shareDir@" "$out/share/${pname}" \
      --replace-fail "@version@" "${version}"

    wrapProgram $out/bin/${pname} \
      --prefix PATH : "${lib.makeBinPath runtimeDeps}"

    runHook postInstall
  '';

  meta = {
    description = "Material Design 3 Quickshell desktop shell for Hyprland";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
