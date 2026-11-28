{
  lib,
  buildGoModule,
  pkg-config,
  makeWrapper,
  libGL,
  libglvnd,
  libpulseaudio,
  libxkbcommon,
  wayland,
  xorg,
  pipewire,
  tailscale,
  ipafont,
}:

let
  # malgo (miniaudio) は libpulse を、GLFW は libGL / Wayland / X11 を実行時に dlopen する。
  # NixOS には /usr/lib が無いため、ラッパーで LD_LIBRARY_PATH に明示的に追加する。
  runtimeLibs = [
    libGL
    libglvnd
    libpulseaudio
    libxkbcommon
    wayland
    xorg.libX11
    xorg.libXcursor
    xorg.libXrandr
    xorg.libXinerama
    xorg.libXi
    xorg.libXxf86vm
    xorg.libXext
  ];
in
buildGoModule rec {
  pname = "mic-relay";
  version = "0.1.1";

  src = lib.cleanSource ./..;

  # 初回ビルド時にハッシュ不一致エラーで正しい値が表示されるので差し替える
  vendorHash = "sha256-0o2AMK1O4cxUyGE1tNssb2UnbTcR8l3t7P63R63BQYE=";

  subPackages = [ "cmd/mic-relay" ];

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];
  buildInputs = runtimeLibs;

  ldflags = [
    "-s"
    "-w"
    "-X main.appVersion=${version}"
  ];

  # UI テストは GL ディスプレイ / オーディオデバイスを要求するためサンドボックスでは実行しない
  doCheck = false;

  postInstall = ''
    install -Dm644 packaging/deb/icon.svg \
      $out/share/icons/hicolor/scalable/apps/mic-relay.svg
    install -Dm644 packaging/deb/mic-relay.desktop \
      $out/share/applications/mic-relay.desktop
    substituteInPlace $out/share/applications/mic-relay.desktop \
      --replace-fail "Exec=/usr/bin/mic-relay" "Exec=$out/bin/mic-relay"

    # pw-loopback / tailscale は PATH から探索される。日本語フォントは MIC_RELAY_FONT で指定。
    wrapProgram $out/bin/mic-relay \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --prefix PATH : ${lib.makeBinPath [ pipewire tailscale ]} \
      --set-default MIC_RELAY_FONT ${ipafont}/share/fonts/opentype/ipag.otf
  '';

  meta = {
    description = "Bidirectional low-latency microphone relay between Linux (PipeWire) and Windows (VB-Cable)";
    mainProgram = "mic-relay";
    platforms = [ "x86_64-linux" "aarch64-linux" ];
  };
}
