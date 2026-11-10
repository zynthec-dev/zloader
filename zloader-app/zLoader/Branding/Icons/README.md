# Native zLoader icon

The editable primary icon is `zLoader/App/Resources/zLoaderIcon.icon`. The Z
diagonal and L corner form a single SVG foreground with a shared baseline.
Default and Dark use the fixed brand accent and its specified contrasting
foreground. Mono lets iOS apply the user-selected Home Screen tint. Native
background, masking, lighting and materials are produced by Icon Composer.

`System/` contains inspected Icon Composer exports for Default, Dark,
ClearLight, ClearDark, TintedLight and TintedDark. These are previews, not
substitutes for the layered document. Export with Xcode Icon Composer's ictool:

```sh
"/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" \
  "$PWD/zLoader/App/Resources/zLoaderIcon.icon" --export-image \
  --output-file /tmp/zloader-default.png --platform iOS --rendition Default \
  --width 1024 --height 1024 --scale 1
```

The original BlueIcon, SnowIcon and DarkIcon names are retained for saved user
choices. Each now has its own layered Icon Composer document, explicitly listed
in Alternate App Icon Sets. Xcode generates its Home Screen resources and plist
entries; the old asset-catalog icon sets are no longer used as system alternates.
Static in-app previews use the same geometry. The primary icon is zLoaderIcon.
