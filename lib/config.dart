// =============================================================================
// CONFIGURACIÓN DE LA APP - URL DEL BACKEND
// =============================================================================
//
// La app debe poder alcanzar el backend en tu PC. Según dónde ejecutes la app:
//
// • EMULADOR ANDROID (gphone, etc.): en el emulador "localhost" es el propio
//   emulador, NO tu PC. Usa: http://10.0.2.2:8000
//   (10.0.2.2 es la IP que el emulador usa para referirse a tu máquina).
//
// • CHROME / ESCRITORIO en el mismo PC que el backend: usa http://localhost:8000
//
// • APP EN MÓVIL REAL en la misma red que el PC del backend: usa la IP del PC,
//   ej: http://192.168.1.100:8000 (sustituye por la IP de tu computador).
//
// Sin barra al final. Backend debe estar corriendo (uvicorn) en ese puerto.
//

/// URL base del backend (sin barra al final).
/// Por defecto localhost. Si usas EMULADOR ANDROID, cámbiala a: http://10.0.2.2:8000
const String kBackendBaseUrl = 'http://192.168.2.10:8000';

/// Ruta de la API de verificaciones (se une a la base).
const String kVerificationsPath = '/v1/verifications';

/// URL completa para POST de una nueva verificación.
String get verificationPostUrl => '$kBackendBaseUrl$kVerificationsPath';

/// URL para GET de una verificación por ID.
String verificationGetUrl(String id) => '$kBackendBaseUrl$kVerificationsPath/$id';
