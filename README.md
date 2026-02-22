# Front CDT — App Flutter (CDT Biometría)

Aplicación en Flutter que se conecta al backend en Python para verificar identidad (selfie + foto de cédula) y obtener una probabilidad de que sea la misma persona, en el flujo de apertura de un CDT.

---

## Índice

1. [Requisitos](#1-requisitos)
2. [Instalación](#2-instalación)
3. [Configurar la URL del backend](#3-configurar-la-url-del-backend)
4. [Ejecutar la app](#4-ejecutar-la-app)
5. [Estructura del proyecto y fases](#5-estructura-del-proyecto-y-fases)
6. [Validaciones del formulario](#6-validaciones-del-formulario)
7. [Permisos (cámara y galería)](#7-permisos-cámara-y-galería)
8. [Integración con el backend](#8-integración-con-el-backend)
9. [Errores frecuentes y qué significan](#9-errores-frecuentes-y-qué-significan)

---

## 1. Requisitos

- **Flutter SDK** instalado en tu equipo.  
  Si aún no lo tienes: [Instalación de Flutter](https://docs.flutter.dev/get-started/install).  
  Comprueba con `flutter doctor` que no falte nada.

- **Backend en Python** en ejecución (proyecto en la carpeta `backend_cdt` del repositorio).  
  Consulta `../backend_cdt/README.md` para levantarlo. La app envía los datos y las imágenes a ese backend.

- **PostgreSQL** configurado y usado por el backend. La app Flutter **no** se conecta directamente a la base de datos; todo pasa por la API del backend.

---

## 2. Instalación

1. Abre una terminal en la raíz del repositorio (donde está la carpeta `front_cdt`).

2. Entra en la carpeta de la app:
   ```bash
   cd front_cdt
   ```

3. Instala las dependencias (paquetes que usa el proyecto):
   ```bash
   flutter pub get
   ```
   Esto lee el archivo `pubspec.yaml` y descarga, por ejemplo, `http` e `image_picker`.

Si algo falla, revisa que la versión de Dart/Flutter sea la indicada en `pubspec.yaml` (por ejemplo `sdk: ^3.10.8`).

---

## 3. Configurar la URL del backend

La app debe saber **dónde** está corriendo el backend para enviar el formulario y las fotos.

1. Abre el archivo **`lib/config.dart`**.

2. Modifica la variable **`kBackendBaseUrl`** según tu caso:

   | Dónde corre el backend | Valor recomendado |
   |------------------------|--------------------|
   | En el **mismo PC** donde ejecutas Flutter | `http://localhost:8000` |
   | En **emulador Android**: el emulador usa `10.0.2.2` para referirse a tu PC | `http://10.0.2.2:8000` |
   | En **otro equipo** de la red (ej. otra PC o servidor) | `http://IP_DEL_EQUIPO:8000` (ej: `http://192.168.1.100:8000`) |

3. **No** pongas barra al final de la URL (correcto: `http://localhost:8000`, incorrecto: `http://localhost:8000/`).

El resto de rutas de la API (por ejemplo `/v1/verifications`) ya están definidas en `config.dart` en función de esta URL base.

---

## 4. Ejecutar la app

Desde la carpeta `front_cdt`:

```bash
flutter run
```

Si tienes varios dispositivos (móvil, emulador, navegador), Flutter te pedirá elegir uno. Ejemplos:

- **Chrome (web):**  
  `flutter run -d chrome`
- **Emulador o dispositivo Android:**  
  `flutter run -d android`
- **iOS (solo en macOS):**  
  `flutter run -d ios`

En la primera pantalla verás el **formulario de datos** (nombre, apellido, documento, fecha). Al pulsar "Siguiente" irás a la pantalla de **selfie y foto de cédula**. El botón "Enviar verificación" se activa cuando hay ambas fotos y envía todo al backend. Si el backend responde correctamente, verás la **pantalla de resultado** con probabilidad (%), decisión e ID de verificación. Desde ahí o desde el inicio puedes usar **Consultar por ID** para buscar una verificación ya guardada.

---

## 5. Estructura del proyecto y fases

- **`lib/main.dart`**  
  Punto de entrada de la app y pantallas:
  - Formulario de datos (nombre, apellido, documento, fecha).
  - Pantalla de captura de selfie y foto frontal de la cédula (cámara o galería).
  - Validaciones y navegación entre pantallas.

- **`lib/config.dart`**  
  Configuración: URL base del backend y rutas de la API (`/v1/verifications`, etc.).

Las fases del plan (formulario, fotos, envío al backend, consulta por ID, etc.) se van implementando sobre esta estructura; la documentación detallada del plan está en **`parametros_y_plan_de_trabajo.md`**.

---

## 6. Validaciones del formulario

Para que los datos sean correctos antes de enviarlos al backend, la app aplica estas reglas (parametrizadas en el código):

- **Nombre y apellido:** no pueden estar vacíos.

- **Número de documento (cédula):**
  - **Solo se aceptan números.**  
  - En el campo no se puede escribir letras ni símbolos (se usa `FilteringTextInputFormatter.digitsOnly`).  
  - Si por algún motivo llegara texto no numérico, el validador muestra: "Solo se permiten números".

- **Fecha de nacimiento:**
  - **Solo formato AAAA-MM-DD**, con guiones (por ejemplo: `1990-01-15`).  
  - En el campo solo se permiten dígitos y el carácter `-` (regla aplicada con `inputFormatters`).  
  - El validador comprueba que la cadena coincida con ese formato; si no, muestra: "Usa el formato AAAA-MM-DD (ej: 1990-01-15)".

Así se evita enviar documento con letras o fechas en otro formato, que el backend podría rechazar o interpretar mal.

---

## 7. Permisos (cámara y galería)

Para tomar la selfie y la foto de la cédula (o elegirlas desde la galería), la app pide permisos:

- **Android** (`android/app/src/main/AndroidManifest.xml`):  
  - `CAMERA`  
  - `READ_EXTERNAL_STORAGE` / `READ_MEDIA_IMAGES` (según versión de Android)

- **iOS** (`ios/Runner/Info.plist`):  
  - `NSCameraUsageDescription`: mensaje que ve el usuario al pedir permiso de cámara.  
  - `NSPhotoLibraryUsageDescription`: mensaje para acceso a la galería.

En Android 13+ puede ser necesario conceder también acceso a fotos desde la configuración de la app si la galería no abre. Los textos están en español para que el usuario entienda para qué se usan cámara y fotos.

---

## 8. Integración con el backend

- El backend expone **POST /v1/verifications** con `multipart/form-data` (campos de texto + archivos `selfie` y `cedula_front`).  
- La app envía los mismos campos que define el backend: `first_name`, `last_name`, `document_number`, `birth_date`, más los dos archivos de imagen.  
- La respuesta incluye `verification_id`, `probability_same_person`, `decision`, etc.  
- En la **Fase 4** se implementa el envío real desde Flutter y el manejo de la respuesta; la documentación técnica del backend está en **`../backend_cdt/funcionamiento.md`** y **`../backend_cdt/README.md`**.

Para una lista de comprobación de que backend, base de datos y app están bien configurados, ver el apartado "Checklist rápido de integración" en `../backend_cdt/funcionamiento.md`.

---

## 9. Errores frecuentes y qué significan

| Mensaje en la app | Causa | Qué hacer |
|-------------------|--------|-----------|
| **No se pudo conectar al backend** | La app no alcanza la URL del backend (red, backend apagado o URL incorrecta). | Revisa que el backend esté en marcha (`/health` debe dar "ok") y que en `lib/config.dart` la URL sea correcta (localhost en PC, 10.0.2.2 en emulador Android). |
| **Verificación facial no disponible en el backend...** (503) | El backend recibe la petición pero no tiene instalada la IA (InsightFace). | En la carpeta `backend_cdt`, con el venv activado: `pip install -r requirements-ai.txt`. Reinicia el backend. |
| **No se pudo detectar el rostro** (422 al enviar) | Las fotos no tienen un rostro detectable o hay más de uno. | Usa fotos donde se vea claramente un solo rostro (selfie y cédula). En el celular real suele funcionar mejor. |
| **ID con formato inválido** (422 al buscar) | El ID pegado no es un UUID válido (espacios, texto cortado, etc.). | Pega el ID completo que aparece en el resultado de una verificación (ej: 550e8400-e29b-41d4-a716-446655440000). |
| **No se encontró ninguna verificación con ese ID** (404) | Ese ID no existe en la base de datos del backend. | Comprueba que el ID sea el de una verificación que ya hiciste y que el backend use la misma base de datos. |

**Probar en el celular (APK):** Genera el APK con `flutter build apk`, instálalo en el móvil y en `lib/config.dart` pon la IP de tu PC (ej: `http://192.168.1.100:8000`). El backend debe estar en marcha con `--host 0.0.0.0` para aceptar conexiones desde la red.
