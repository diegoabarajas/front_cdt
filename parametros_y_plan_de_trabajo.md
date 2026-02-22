# Parámetros y plan de trabajo — Frontend Flutter (CDT Biometría)

## Resumen del proyecto

- **Backend:** Python (FastAPI), ya implementado en `backend_cdt/`.
- **Frontend:** Flutter (por implementar en `front_cdt/`).
- **Base de datos:** PostgreSQL, usada por el backend.
- **Objetivo:** App que captura datos básicos para abrir un CDT, selfie y foto frontal de cédula; el backend compara rostros y devuelve probabilidad de que sea la misma persona.

---

## 1. Parámetros del proyecto

### 1.1 Alcance técnico

| Parámetro | Valor |
|-----------|--------|
| **Stack frontend** | Flutter (Dart) |
| **Comunicación con backend** | HTTP REST, `multipart/form-data` para envío de datos + imágenes |
| **URL base API** | Configurable (ej. `http://<host>:8000`) |
| **Versión API** | `/v1` |
| **Base de datos** | Solo backend; Flutter no accede directo a PostgreSQL |

### 1.2 Contrato con el backend (API)

**Endpoint de creación:** `POST /v1/verifications`

| Campo | Tipo | Obligatorio | Descripción |
|-------|------|-------------|-------------|
| `first_name` | string | Sí | Nombre(s) |
| `last_name` | string | Sí | Apellido(s) |
| `document_number` | string | Sí | Número de documento/cédula |
| `birth_date` | string | Sí | Fecha de nacimiento (formato esperado por backend, ej. `YYYY-MM-DD`) |
| `selfie` | archivo | Sí | Imagen del rostro (JPG/PNG) |
| `cedula_front` | archivo | Sí | Imagen frontal de la cédula donde se vea la foto |

**Respuesta exitosa (201):**

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `verification_id` | UUID | Identificador para consultar después |
| `similarity_score` | float (0–1) | Similitud entre rostros |
| `probability_same_person` | float (0–100) | Probabilidad de que sea la misma persona |
| `decision` | string | `match` / `review` / `no_match` |
| `reasons` | list[string] | Motivos o advertencias (ej. detección facial) |

**Consulta por ID:** `GET /v1/verifications/{verification_id}`  
Devuelve lo anterior más: `first_name`, `last_name`, `document_number`, `birth_date`, `created_at`.

### 1.3 Códigos HTTP a manejar en Flutter

| Código | Significado | Acción en UI |
|--------|-------------|--------------|
| 201 | Verificación creada | Mostrar resultado (probabilidad y decisión) |
| 404 | Verificación no encontrada | Mensaje “No se encontró la verificación” |
| 415 | Formato de archivo inválido | Pedir reemplazar imagen (JPG/PNG) |
| 413 | Archivo demasiado grande | Pedir reducir tamaño o comprimir |
| 422 | Error en detección facial (ej. no se detecta rostro) | Mensaje claro y opción de reintentar |
| 503 | Servicio de IA no disponible | Mensaje de “servicio no disponible, intente más tarde” |
| Otros (red, 5xx) | Error genérico | Mensaje genérico y reintentar |

### 1.4 Límites y validaciones (frontend)

- **Formatos de imagen:** JPG, PNG (alineado al backend).
- **Tamaño:** Respetar límites del backend; en Flutter: validar antes de enviar y, si se desea, comprimir sin perder calidad usable.
- **Datos obligatorios:** No enviar hasta tener todos los campos y ambas imágenes.
- **Fecha de nacimiento:** Usar formato consistente con el backend (ej. `YYYY-MM-DD`).

### 1.5 Estructura de carpetas del repositorio

- `backend_cdt/` — Backend Python (ya hecho).
- `front_cdt/` — App Flutter (por hacer).
- Base de datos: configurada y usada solo por el backend (PostgreSQL).

### 1.6 Criterios de “completado” por fase

- **Funcional:** Pantallas navegables, formulario enviado correctamente, resultado mostrado.
- **Robusto:** Manejo de errores HTTP y mensajes claros al usuario.
- **Documentado:** README en `front_cdt/` con cómo ejecutar y configurar URL del backend.

---

## 2. Plan de trabajo por fases

### Fase 1: Configuración inicial del proyecto Flutter

**Objetivo:** Tener un proyecto Flutter base en `front_cdt/` listo para integrar con el backend.

**Entregables:**

- Proyecto Flutter creado en `front_cdt/` (estructura estándar).
- Dependencias básicas: HTTP cliente (ej. `http` o `dio`) para multipart.
- Configuración de URL base del backend (env o config) para distintos entornos (desarrollo/producción).
- README en `front_cdt/` con: requisitos (Flutter SDK), instalación, cómo configurar la URL del backend y ejecutar la app.

**Criterios de aceptación:**

- `flutter run` ejecuta la app sin errores.
- La URL del backend es configurable sin tocar código de negocio.

---

### Fase 2: Formulario de datos básicos para el CDT

**Objetivo:** Pantalla(s) que capturen los datos básicos requeridos por la API.

**Entregables:**

- Pantalla con campos:
  - Nombre(s) — `first_name`
  - Apellido(s) — `last_name`
  - Número de documento — `document_number`
  - Fecha de nacimiento — `birth_date` (selector o input en formato acordado).
- Validación básica (no vacío, formato de fecha).
- Navegación hacia la captura de imágenes (siguiente paso).

**Criterios de aceptación:**

- Usuario puede ingresar y editar todos los campos.
- No se puede avanzar sin datos válidos (según reglas definidas).
- Los valores se conservan al pasar al siguiente paso (estado local o modelo de flujo).

---

### Fase 3: Captura de selfie y foto de cédula

**Objetivo:** Capturar y adjuntar la selfie y la foto frontal de la cédula antes de enviar.

**Entregables:**

- Captura o selección de **selfie** (cámara o galería).
- Captura o selección de **foto frontal de cédula** (donde se vea la foto del documento).
- Validación en cliente: tipo de archivo (JPG/PNG), existencia de ambas imágenes.
- Opcional: compresión de imágenes antes de enviar para evitar 413.
- Vista previa de ambas imágenes y posibilidad de repetir captura.
- Integración con el flujo del formulario (datos básicos + selfie + cédula = un solo envío).

**Criterios de aceptación:**

- Usuario puede tomar o elegir selfie y foto de cédula.
- Solo se permite enviar cuando ambas imágenes están presentes y en formato válido.
- El usuario puede reemplazar una imagen antes de enviar.

---

### Fase 4: Integración con el backend (envío y respuesta)

**Objetivo:** Enviar el formulario completo al backend y mostrar el resultado de la verificación.

**Entregables:**

- Cliente HTTP que arme `multipart/form-data` con:
  - Campos: `first_name`, `last_name`, `document_number`, `birth_date`.
  - Archivos: `selfie`, `cedula_front`.
- `POST` a `/v1/verifications` con manejo de:
  - 201: parsear JSON y mostrar `verification_id`, `similarity_score`, `probability_same_person`, `decision`, `reasons`.
  - 404, 415, 413, 422, 503 y otros: mostrar mensajes claros según el código (ver tabla en 1.3).
- Pantalla o sección de “resultado” que muestre:
  - Probabilidad (ej. “X% de similitud” o “probability_same_person”).
  - Decisión: `match` / `review` / `no_match` con texto amigable.
  - Si aplica, mensajes de `reasons` (ej. advertencias de detección).

**Criterios de aceptación:**

- Envío correcto desde Flutter y respuesta 201 con datos mostrados.
- Errores HTTP mapeados a mensajes entendibles.
- Usuario ve claramente si la verificación fue exitosa y cuál es la decisión.

---

### Fase 5: Consulta por verification_id (opcional pero recomendado)

**Objetivo:** Poder consultar un resultado ya guardado por su ID.

**Entregables:**

- Llamada `GET /v1/verifications/{verification_id}`.
- Pantalla o diálogo para ingresar `verification_id` (o enlace desde el resultado del POST).
- Visualización de los mismos datos que devuelve el GET (incl. datos básicos y `created_at` si se muestran).

**Criterios de aceptación:**

- Tras una verificación exitosa, el usuario puede ver/guardar el ID y consultarlo después.
- 404 manejado con mensaje claro.

---

### Fase 6: Ajustes de UX, accesibilidad y documentación

**Objetivo:** Dejar la app usable, comprensible y documentada según los requerimientos.

**Entregables:**

- Mensajes de error y estados de carga coherentes en todo el flujo.
- Indicadores de carga durante el envío al backend.
- Textos y etiquetas que expliquen: “Selfie”, “Foto frontal de cédula donde se vea la foto”.
- README de `front_cdt/` actualizado: flujo de la app, configuración del backend, y checklist de integración (PostgreSQL, backend, Flutter) según `backend_cdt/funcionamiento.md`.
- Revisión de que se cumple el checklist de integración del backend (punto 9 de funcionamiento.md), desde el punto de vista Flutter.

**Criterios de aceptación:**

- Flujo completo (datos → selfie → cédula → envío → resultado) sin pasos confusos.
- Documentación suficiente para que otro desarrollador levante backend + Flutter y pruebe el flujo.

---

## 3. Resumen de fases y dependencias

| Fase | Nombre | Depende de |
|------|--------|------------|
| 1 | Configuración inicial Flutter | — |
| 2 | Formulario datos básicos | Fase 1 |
| 3 | Captura selfie y cédula | Fase 1 |
| 4 | Integración backend (POST + resultado) | Fases 1, 2, 3 |
| 5 | Consulta por verification_id | Fase 4 |
| 6 | UX y documentación | Fases 2–5 |

---

## 4. Requerimientos cubiertos (checklist)

- [ ] Aplicación con backend (Python), frontend (Flutter) y base de datos (PostgreSQL, vía backend).
- [ ] App pide datos básicos para abrir un CDT (`first_name`, `last_name`, `document_number`, `birth_date`).
- [ ] App pide foto tipo selfie y foto de la cédula donde se vea la cédula (foto frontal).
- [ ] Se devuelve una probabilidad de qué tanto se parecen la selfie y la foto de la cédula (score y decisión).
- [ ] Frontend sigue la documentación de `backend_cdt/` y mantiene carpetas separadas frontend/backend.
- [ ] Plan por fases que completan todos los requerimientos anteriores.

---

*Documento generado a partir de `front_cdt/requerimientos.md` y `backend_cdt/funcionamiento.md` + `backend_cdt/README.md`. Sin código; solo parámetros y plan de trabajo.*
