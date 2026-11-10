# Native zLoader icon

The only system app icon is `zLoader/App/Resources/zLoaderIcon.icon`. Its Z/L
monogram is a single SVG foreground with native Default, Dark and Mono layers.
iOS owns masking, materials and Home Screen appearance. There is no alternate
icon declaration or in-app icon picker.

`AppBrand.imageset` contains light/dark exports of this same document for Splash,
Onboarding and the in-app zLoader entry. It follows the native trait appearance;
it does not select or replace the Home Screen icon.

`System/` retains primary-icon rendition previews for inspection. The retired
Mint/Frost/Night alternate documents and legacy catalog are removed in 0.8.12.
