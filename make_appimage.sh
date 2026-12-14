#!/usr/bin/env bash
# Build CropCare-x86_64.AppImage from the Flutter Linux release bundle.
# Run from the project root (~/cropcare_flutter), with cropcare.png present there.
set -euo pipefail

cd ~/cropcare_flutter

echo "==> 1/5  flutter build linux --release"
flutter build linux --release

BUNDLE="build/linux/x64/release/bundle"
EXE="$(find "$BUNDLE" -maxdepth 1 -type f -executable | head -1)"
EXE_NAME="$(basename "$EXE")"
echo "==> executable is: $EXE_NAME"

echo "==> 2/5  assembling AppDir"
rm -rf AppDir
mkdir -p AppDir
cp -r "$BUNDLE"/. AppDir/

if [ ! -f cropcare.png ]; then
  echo "ERROR: cropcare.png not found in $(pwd). Put the icon here first." >&2
  exit 1
fi
cp cropcare.png AppDir/cropcare.png
cp cropcare.png AppDir/.DirIcon

cat > AppDir/cropcare.desktop <<EOF
[Desktop Entry]
Type=Application
Name=CropCare
Comment=Offline crop leaf disease doctor
Exec=${EXE_NAME}
Icon=cropcare
Categories=Education;Science;
Terminal=false
EOF

cat > AppDir/AppRun <<EOF
#!/bin/bash
HERE="\$(dirname "\$(readlink -f "\${0}")")"
export LD_LIBRARY_PATH="\$HERE/lib:\${LD_LIBRARY_PATH:-}"
cd "\$HERE"
exec "\$HERE/${EXE_NAME}" "\$@"
EOF
chmod +x AppDir/AppRun

echo "==> 3/5  fetching appimagetool (first time only)"
if [ ! -f appimagetool-x86_64.AppImage ]; then
  wget -q https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
  chmod +x appimagetool-x86_64.AppImage
fi

echo "==> 4/5  packaging AppImage"
ARCH=x86_64 ./appimagetool-x86_64.AppImage --appimage-extract-and-run AppDir CropCare-x86_64.AppImage

echo "==> 5/5  done"
ls -lh "$(pwd)/CropCare-x86_64.AppImage"
echo "Run it with:  ./CropCare-x86_64.AppImage"
