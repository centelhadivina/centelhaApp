{{flutter_js}}
{{flutter_build_config}}

// Carrega o Flutter Web sem o antigo flutter_service_worker.js (que se
// desregistra automaticamente e removeria o push-sw.js no mesmo escopo).
_flutter.loader.load();
