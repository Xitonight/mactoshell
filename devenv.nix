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

  scripts.hello.exec = ''
    echo hello from $GREET
  '';

  # https://devenv.sh/basics/
  enterShell = ''
    hello         # Run scripts directly
    git --version # Use packages
  '';

  # https://devenv.sh/tasks/
  # tasks = {
  #   "myproj:setup".exec = "mytool build";
  #   "devenv:enterShell".after = [ "myproj:setup" ];
  # };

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
      entry = "${pkgs.kdePackages.qtdeclarative}/bin/qmlformat -i --semicolon-rule essential";
      files = "\\.qml$";
    };
  };

  # See full reference at https://devenv.sh/reference/options/
}
