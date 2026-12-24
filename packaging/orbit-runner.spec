%global debug_package %{nil}
%global __os_install_post %{nil}
%global _build_id_links none
%define _binary_payload w3.zstdio
Name:           orbit-runner
Version:        %{pkg_version}
Release:        1
Summary:        2.5D space platformer with loops, slingshots and a boss
License:        MIT AND OFL-1.1 AND CC0-1.0
URL:            https://github.com/techytj/orbit-runner
ExclusiveArch:  x86_64
Requires:       alsa-lib pulseaudio-libs vulkan-loader libX11 libXcursor libXext libXinerama libXrandr libXi libxkbcommon hicolor-icon-theme
Recommends:     mesa-vulkan-drivers

%description
Run, loop, stomp and slingshot across a shattered moon. A world of five levels
with a boss, a hidden exit, original music and two-player co-op. Best with a
controller. Needs a graphics card with Vulkan.

%install
cp -a %{stage}/root/. %{buildroot}/

%files
%license /usr/share/licenses/orbit-runner
%doc /usr/share/doc/orbit-runner
/usr/bin/orbit-runner
/usr/lib/orbit-runner
/usr/share/applications/orbit-runner.desktop
/usr/share/icons/hicolor/*/apps/orbit-runner.png
