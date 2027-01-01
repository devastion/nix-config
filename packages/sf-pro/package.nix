{
  stdenvNoCC,
  fetchurl,
  _7zz,
}:
stdenvNoCC.mkDerivation {
  name = "sf-pro";
  src = fetchurl {
    url = "https://devimages-cdn.apple.com/design/resources/download/SF-Pro.dmg";
    hash = "sha256-W5FliCV8KIw7PISpE96NUmipbppqCYofjZFgQodGBcY=";
  };
  nativeBuildInputs = [ _7zz ];
  unpackPhase = ''
    runHook preUnpack
    7zz x "$src" SFProFonts.pkg
    7zz x SFProFonts.pkg SFProFontsPackage.pkg/Payload
    7zz x SFProFontsPackage.pkg/Payload
    7zz x 'Payload~'
    runHook postUnpack
  '';
  installPhase = ''
    runHook preInstall
    install -Dm444 -t "$out/share/fonts/opentype" Library/Fonts/*.otf
    install -Dm444 -t "$out/share/fonts/truetype" Library/Fonts/*.ttf
    runHook postInstall
  '';
}
