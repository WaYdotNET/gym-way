#!/bin/sh
# Renders the PNG files in assets/logo/ from assets/logo/gym-way.svg,
# then regenerates the Android and iOS launcher icons.
# Needs rsvg-convert (Homebrew: librsvg).
set -eu

cd "$(dirname "$0")/../assets/logo"

rsvg-convert -w 1024 gym-way.svg -o icon-1024.png
rsvg-convert -w 1024 -s foreground.css gym-way.svg -o icon-foreground-1024.png
rsvg-convert -w 512 -s rounded.css gym-way.svg -o logo-512.png
rsvg-convert -w 96 -s rounded.css gym-way.svg -o logo-mark.png

cd ../..
dart run flutter_launcher_icons -f flutter_launcher_icons.yaml

# flutter_launcher_icons 0.14.4 also rewrites this boolean Xcode setting to
# the icon name, which is not a valid value. Put the original value back.
perl -pi -e 's/(GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = )AppIcon;/${1}YES;/' \
  ios/Runner.xcodeproj/project.pbxproj
