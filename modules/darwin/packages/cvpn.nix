{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  python3,
  openconnect,
  cacert,
}:

stdenvNoCC.mkDerivation {
  pname = "cvpn";
  version = "0.2-unstable-2025-06-28";

  src = fetchFromGitHub {
    owner = "MikhailRyazanov";
    repo = "oc-sso";
    rev = "6083c619b8958ff17fa788f9718c0a6c4eaa3814";
    hash = "sha256-PWG++gu5Tfcrjdod4KlWMbNeZOUv93tIQRjrTXtx8Dg=";
  };

  # Reuse the regular Zen profile for SSO, then reopen Zen without automation.
  patches = [ ./cvpn-macos.patch ];
  nativeBuildInputs = [ makeWrapper ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/libexec" "$out/bin"
    cp Firefox/oc-sso "$out/libexec/oc-sso.py"
    substituteInPlace "$out/libexec/oc-sso.py" \
      --replace-fail "'sudo', 'openconnect'," "'/usr/bin/sudo', '${lib.getExe openconnect}',"
    makeWrapper ${lib.getExe python3} "$out/bin/cvpn" \
      --add-flags "$out/libexec/oc-sso.py" \
      --add-flags "--sso-timeout 300 cvpn.uchicago.edu" \
      --set-default SSL_CERT_FILE ${cacert}/etc/ssl/certs/ca-bundle.crt
    runHook postInstall
  '';

  meta = {
    description = "UChicago cVPN terminal client with browser SSO";
    homepage = "https://github.com/MikhailRyazanov/oc-sso";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.darwin;
    mainProgram = "cvpn";
  };
}
