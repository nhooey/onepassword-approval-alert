{
  lib,
  makeWrapper,
  swift,
  swiftPackages,
  swiftpm,
  terminal-notifier,
  realSsh ? null,
}:

let
  realSshBin = if realSsh == null then "" else "${realSsh}/bin/ssh";
in
swiftPackages.stdenv.mkDerivation {
  pname = "ssh-signing-wait";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ../..;
    fileset = lib.fileset.unions [
      ../../Package.swift
      ../../Sources
      ../../Tests
    ];
  };

  nativeBuildInputs = [
    makeWrapper
    swift
    swiftpm
  ];

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    "$(swiftpmBinPath)/ssh-signing-wait-tests"
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/share/ssh-signing-wait/shim"
    install -D "$(swiftpmBinPath)/ssh-signing-wait" "$out/bin/ssh-signing-wait"
    wrapProgram "$out/bin/ssh-signing-wait" \
      --prefix PATH : ${lib.makeBinPath [ terminal-notifier ]} \
      --set SSH_SIGNING_WAIT_SELF_BIN "$out/bin/ssh-signing-wait" \
      ${lib.optionalString (
        realSsh != null
      ) "--set SSH_SIGNING_WAIT_BAKED_REAL_SSH ${lib.escapeShellArg realSshBin}"}
    ln -s ssh-signing-wait "$out/bin/ssh"
    ln -s ../../../bin/ssh-signing-wait "$out/share/ssh-signing-wait/shim/ssh"
    runHook postInstall
  '';

  meta = {
    description = "SSH wrapper that waits while away, collates 1Password prompts, and retries timeouts";
    platforms = lib.platforms.darwin;
    mainProgram = "ssh-signing-wait";
  };
}
