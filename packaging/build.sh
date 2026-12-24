#!/usr/bin/env bash
# Build every release package into dist/: Fedora .rpm, Debian/Ubuntu .deb, Arch .pkg.tar.zst,
# Windows installer and portable zip, and their checksums.
# Needs: the engine in .tools/godot, its export templates in .tools/templates, podman and rpmbuild.
# Only dist/ is ever shared with a container.
set -euo pipefail
cd "$(dirname "$0")/.."
G=.tools/godot/godot
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
S=$PWD/dist/stage
rm -rf "$S" dist/*"$V"*; mkdir -p "$S"/{linux,windows,arch,rpm}; touch dist/.gdignore
sed -i "s/^application\/\(file\|product\)_version=.*/application\/\1_version=\"$V.0\"/" export_presets.cfg
$G --headless --path . --import >/dev/null 2>&1
for p in Linux Windows; do
  $G --headless --path . --export-release $p >"$S/$p.log" 2>&1
  ! grep -E 'SCRIPT ERROR|^ERROR' "$S/$p.log" || { echo "$p export failed"; exit 1; }
done
$G --headless --path . -s packaging/engine_licenses.gd -- "$S/ENGINE-LICENSES.txt" >/dev/null 2>&1

# the same tree of files goes into all three Linux packages
R=$S/root
install -Dm755 "$S/linux/orbit-runner" "$R/usr/lib/orbit-runner/orbit-runner"
install -Dm644 "$S/linux/orbit-runner.pck" "$R/usr/lib/orbit-runner/orbit-runner.pck"
mkdir -p "$R/usr/bin"; ln -s ../lib/orbit-runner/orbit-runner "$R/usr/bin/orbit-runner"
install -Dm644 packaging/orbit-runner.desktop "$R/usr/share/applications/orbit-runner.desktop"
for n in 512 256 128 64 48 32; do
  mkdir -p "$R/usr/share/icons/hicolor/${n}x$n/apps"
  python3 -c "from PIL import Image; Image.open('art/ui/icon.png').resize(($n,$n), Image.LANCZOS).save('$R/usr/share/icons/hicolor/${n}x$n/apps/orbit-runner.png')"
done
install -Dm644 README.md "$R/usr/share/doc/orbit-runner/README.md"
install -Dm644 LICENSE "$R/usr/share/licenses/orbit-runner/LICENSE"
install -Dm644 art/fonts/OFL.txt "$R/usr/share/licenses/orbit-runner/FONT-LICENSE.txt"
install -Dm644 "$S/ENGINE-LICENSES.txt" "$R/usr/share/licenses/orbit-runner/ENGINE-LICENSES.txt"

rpm_() {
  rpmbuild -bb packaging/orbit-runner.spec --define "_topdir $S/rpm" --define "pkg_version $V" --define "stage $S" --define "dist %{nil}"
  cp "$S"/rpm/RPMS/x86_64/*.rpm dist/
}
deb_() {
  podman run --rm -v "$PWD/dist":/dist:z -e V="$V" docker.io/library/debian:12 bash -euc '
    cp -a /dist/stage/root /tmp/r; mkdir -p /tmp/r/DEBIAN
    mkdir -p /tmp/r/usr/share/doc/orbit-runner; cp /dist/stage/root/usr/share/licenses/orbit-runner/LICENSE /tmp/r/usr/share/doc/orbit-runner/copyright
    printf "%s\n" "Package: orbit-runner" "Version: $V" "Section: games" "Priority: optional" "Architecture: amd64" \
      "Installed-Size: $(du -sk /tmp/r/usr | cut -f1)" \
      "Depends: libc6 (>= 2.28), libvulkan1, libx11-6, libxcursor1, libxext6, libxinerama1, libxrandr2, libxi6, libxkbcommon0, libudev1, libasound2t64 | libasound2" \
      "Recommends: mesa-vulkan-drivers | vulkan-driver, libpulse0, libfontconfig1" \
      "Maintainer: TechyTJ <https://github.com/techytj>" "Homepage: https://github.com/techytj/orbit-runner" \
      "Description: 2.5D space platformer with loops, slingshots and a boss" \
      " Run, loop, stomp and slingshot across a shattered moon. A world of five levels" \
      " with a boss, a hidden exit, original music and two-player co-op. Best with a" \
      " controller. Needs a graphics card with Vulkan." > /tmp/r/DEBIAN/control
    dpkg-deb --root-owner-group -Zxz -z1 --build /tmp/r "/dist/orbit-runner_${V}_amd64.deb"'
}
arch_() {
  sed "s/@VERSION@/$V/" packaging/arch/PKGBUILD > "$S/arch/PKGBUILD"
  podman run --rm -v "$PWD/dist":/dist:z docker.io/library/archlinux:base-devel bash -euc '
    useradd -m b; cp -r /dist/stage /stage; cp /stage/arch/PKGBUILD /home/b/; chown -R b /home/b /stage
    su b -c "cd && PKGEXT=.pkg.tar.zst makepkg --nodeps -f"; cp /home/b/*.pkg.tar.zst /dist/'
}
windows_() {
  local W=$S/windows
  cp art/ui/icon.ico "$W/"; sed 's/$/\r/' LICENSE > "$W/LICENSE.txt"; sed 's/$/\r/' art/fonts/OFL.txt > "$W/FONT-LICENSE.txt"
  sed 's/$/\r/' README.md > "$W/README.txt"; sed 's/$/\r/' "$S/ENGINE-LICENSES.txt" > "$W/ENGINE-LICENSES.txt"
  mkdir -p "$S/nsi"; cp packaging/windows/installer.nsi "$S/nsi/"
  podman run --rm -v "$PWD/dist":/dist:z -e V="$V" registry.fedoraproject.org/fedora:latest bash -euc '
    dnf install -y -q mingw32-nsis >/dev/null 2>&1; cd /dist/stage/nsi
    makensis -V2 -DVERSION=$V -DKB=$(du -sk ../windows | cut -f1) -DSRC=/dist/stage/windows -DOUT=/dist/OrbitRunner-$V-Setup.exe installer.nsi' &
  (cd "$W" && python3 - "$PWD/../../OrbitRunner-$V-windows-portable.zip" <<'P'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED, compresslevel=4) as z:
    for f in ("OrbitRunner.exe", "OrbitRunner.pck", "LICENSE.txt", "FONT-LICENSE.txt", "ENGINE-LICENSES.txt", "README.txt"): z.write(f, "Orbit Runner/" + f)
P
  )
  wait $!
}
pids=()
for j in rpm_ deb_ arch_ windows_; do ( $j ) >"$S/$j.log" 2>&1 & pids+=($!); done
bad=0; for p in "${pids[@]}"; do wait "$p" || bad=1; done
[ $bad = 0 ] || { tail -n 8 "$S"/*_.log; exit 1; }
(cd dist && sha256sum *"$V"* > "SHA256SUMS-$V.txt")
ls -lh dist
