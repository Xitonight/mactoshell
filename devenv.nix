{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:

let
  quickshell = inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default;
  qmlImportDirs = lib.concatStringsSep ":" [
    "${pkgs.kdePackages.qtdeclarative}/lib/qt-6/qml"
    "${quickshell}/lib/qt-6/qml"
  ];
in
{
  packages = [
    pkgs.kdePackages.qtdeclarative
    quickshell
  ];

  env = {
    QMLLS_BUILD_DIRS = qmlImportDirs;
    QML_IMPORT_PATH = "${config.devenv.root}/src:${qmlImportDirs}";
  };

  scripts."shell:run".exec = ''
    devenv tasks run "shell:run"
  '';

  # https://devenv.sh/tasks/
  tasks = {
    "shell:build" = {
      exec = "nix build";
      before = [ "shell:run" ];
    };
    "shell:run".exec = "./result/bin/mactoshell";
  };

  # https://devenv.sh/tests/
  enterTest = ''
    echo "Running tests"
    git --version | grep --color=auto "${pkgs.git.version}"
  '';

  # https://devenv.sh/git-hooks/
  git-hooks.hooks = {
    nixfmt.enable = true;
    shfmt = {
      enable = true;
      settings.indent = 2;
    };
    qmlformat = {
      enable = true;
      name = "qmlformat";
      description = "Format QML files with qmlformat";
      entry = "${pkgs.kdePackages.qtdeclarative}/bin/qmlformat -i";
      files = "\\.qml$";
    };
  };
}
