{{flutter_js}}
{{flutter_build_config}}

// Serve glyph fallback fonts locally, even when the browser has no internet.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: new URL('canvaskit/', document.baseURI).href,
    fontFallbackBaseUrl: new URL('fallback/', document.baseURI).href,
  },
});
