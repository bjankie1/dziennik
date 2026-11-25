{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  onEntrypointLoaded: async function(engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
    const splash = document.getElementById('edusync-splash');
    if (splash) {
      splash.style.opacity = '0';
      setTimeout(function() {
        splash.remove();
      }, 200);
    }
  }
});
