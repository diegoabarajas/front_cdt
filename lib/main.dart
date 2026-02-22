// =============================================================================
// PUNTO DE ENTRADA DE LA APP - main.dart
// =============================================================================
//
// En Flutter, main.dart es el archivo que se ejecuta al abrir la aplicación.
// La función main() es la primera que se ejecuta (igual que en otros lenguajes).
//

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'dart:convert';
import 'config.dart';

// -----------------------------------------------------------------------------
// Constantes de validación (parametrizadas para mantener reglas en un solo sitio)
// -----------------------------------------------------------------------------
//
// Si quieres cambiar las reglas de validación, lo haces aquí.
// _kFormatoFechaPatron = expresión regular para fecha: exactamente AAAA-MM-DD
// (4 dígitos, guión, 2 dígitos, guión, 2 dígitos). Ejemplo válido: 1990-01-15
const String _kFormatoFechaPatron = r'^\d{4}-\d{2}-\d{2}$';

/// Formateador para el campo fecha: solo dígitos y se insertan los "-" solos (AAAA-MM-DD).
/// Así en el celular con teclado numérico no hace falta escribir el guion.
class _FormateadorFechaNacimiento extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final soloDigitos = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (soloDigitos.length > 8) {
      final ocho = soloDigitos.substring(0, 8);
      final formateado = _aFormatoFecha(ocho);
      return TextEditingValue(
        text: formateado,
        selection: TextSelection.collapsed(offset: formateado.length),
      );
    }
    final formateado = _aFormatoFecha(soloDigitos);
    return TextEditingValue(
      text: formateado,
      selection: TextSelection.collapsed(offset: formateado.length),
    );
  }

  static String _aFormatoFecha(String digitos) {
    if (digitos.isEmpty) return '';
    if (digitos.length <= 4) return digitos;
    if (digitos.length <= 6) return '${digitos.substring(0, 4)}-${digitos.substring(4)}';
    return '${digitos.substring(0, 4)}-${digitos.substring(4, 6)}-${digitos.substring(6)}';
  }
}

/// Convierte un valor del JSON (num, int, double) a double; si falla, devuelve [valorPorDefecto].
double _toDouble(dynamic value, double valorPorDefecto) {
  if (value == null) return valorPorDefecto;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? valorPorDefecto;
  return valorPorDefecto;
}

// -----------------------------------------------------------------------------
// Función principal: aquí empieza todo
// -----------------------------------------------------------------------------
void main() {
  runApp(const MiApp());
}

// -----------------------------------------------------------------------------
// MiApp - La raíz de toda la interfaz
// -----------------------------------------------------------------------------
class MiApp extends StatelessWidget {
  const MiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CDT Biometría',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const PantallaFormulario(),
    );
  }
}

// -----------------------------------------------------------------------------
// PantallaFormulario - Formulario con los datos básicos para el CDT
// -----------------------------------------------------------------------------
class PantallaFormulario extends StatefulWidget {
  const PantallaFormulario({super.key});

  @override
  State<PantallaFormulario> createState() => _PantallaFormularioState();
}

class _PantallaFormularioState extends State<PantallaFormulario> {
  final TextEditingController _controladorNombre = TextEditingController();
  final TextEditingController _controladorApellido = TextEditingController();
  final TextEditingController _controladorDocumento = TextEditingController();
  final TextEditingController _controladorFechaNacimiento = TextEditingController();
  final GlobalKey<FormState> _claveFormulario = GlobalKey<FormState>();

  @override
  void dispose() {
    _controladorNombre.dispose();
    _controladorApellido.dispose();
    _controladorDocumento.dispose();
    _controladorFechaNacimiento.dispose();
    super.dispose();
  }

  void _irASiguientePaso() {
    if (_claveFormulario.currentState?.validate() ?? false) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PantallaFotos(
            nombre: _controladorNombre.text.trim(),
            apellido: _controladorApellido.text.trim(),
            documento: _controladorDocumento.text.trim(),
            fechaNacimiento: _controladorFechaNacimiento.text.trim(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Datos para el CDT'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _claveFormulario,
          child: ListView(
            children: [
              const SizedBox(height: 8),
              TextFormField(
                controller: _controladorNombre,
                decoration: const InputDecoration(
                  labelText: 'Nombre(s)',
                  hintText: 'Ej: Juan Carlos',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'Escribe tu nombre';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controladorApellido,
                decoration: const InputDecoration(
                  labelText: 'Apellido(s)',
                  hintText: 'Ej: Pérez García',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'Escribe tu apellido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // --- Número de documento: solo acepta números ---
              // inputFormatters impiden escribir letras o símbolos; validator refuerza la regla.
              TextFormField(
                controller: _controladorDocumento,
                decoration: const InputDecoration(
                  labelText: 'Número de cédula / documento',
                  hintText: 'Solo números (ej: 123456789)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'Escribe tu número de documento';
                  }
                  if (!RegExp(r'^\d+$').hasMatch(valor.trim())) {
                    return 'Solo se permiten números';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // --- Fecha de nacimiento: solo números; los guiones se agregan solos (AAAA-MM-DD) ---
              // Así en el APK con teclado numérico no hace falta escribir "-".
              TextFormField(
                controller: _controladorFechaNacimiento,
                decoration: const InputDecoration(
                  labelText: 'Fecha de nacimiento',
                  hintText: 'Solo números: AAAAMMDD (ej: 19900115)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  _FormateadorFechaNacimiento(),
                ],
                maxLength: 10,
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'Escribe tu fecha de nacimiento';
                  }
                  final v = valor.trim();
                  if (!RegExp(_kFormatoFechaPatron).hasMatch(v)) {
                    return 'Usa el formato AAAA-MM-DD (ej: 1990-01-15)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _irASiguientePaso,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Siguiente (selfie y cédula)'),
                ),
              ),
              const SizedBox(height: 8),
              // Acceso a consultar una verificación ya guardada por su ID (Fase 5).
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const PantallaConsultarId(),
                    ),
                  );
                },
                child: const Text('Consultar por ID de verificación'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PantallaFotos - Captura de selfie y foto frontal de la cédula (Fase 3)
// -----------------------------------------------------------------------------
//
// StatefulWidget porque guardamos las rutas de las dos imágenes (_archivoSelfie,
// _archivoCedula). image_picker abre la cámara o la galería del dispositivo y
// devuelve la ruta del archivo; con File(ruta) mostramos la vista previa.
//
class PantallaFotos extends StatefulWidget {
  final String nombre;
  final String apellido;
  final String documento;
  final String fechaNacimiento;

  const PantallaFotos({
    super.key,
    required this.nombre,
    required this.apellido,
    required this.documento,
    required this.fechaNacimiento,
  });

  @override
  State<PantallaFotos> createState() => _PantallaFotosState();
}

class _PantallaFotosState extends State<PantallaFotos> {
  File? _archivoSelfie;
  File? _archivoCedula;
  final ImagePicker _picker = ImagePicker();
  /// true mientras se envía la petición al backend; mostramos indicador de carga.
  bool _enviando = false;

  /// Toma o elige la selfie. usarCamara true = cámara, false = galería.
  /// pickImage devuelve un XFile con la ruta; lo convertimos a File para mostrar la imagen.
  Future<void> _elegirSelfie({bool usarCamara = true}) async {
    try {
      final XFile? xFile = usarCamara
          ? await _picker.pickImage(source: ImageSource.camera)
          : await _picker.pickImage(source: ImageSource.gallery);
      if (xFile != null && mounted) {
        setState(() {
          _archivoSelfie = File(xFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al obtener la foto: $e')),
        );
      }
    }
  }

  /// Igual que _elegirSelfie pero para la foto frontal de la cédula.
  Future<void> _elegirCedula({bool usarCamara = true}) async {
    try {
      final XFile? xFile = usarCamara
          ? await _picker.pickImage(source: ImageSource.camera)
          : await _picker.pickImage(source: ImageSource.gallery);
      if (xFile != null && mounted) {
        setState(() {
          _archivoCedula = File(xFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al obtener la foto: $e')),
        );
      }
    }
  }

  bool get _puedeEnviar => _archivoSelfie != null && _archivoCedula != null;

  /// Envía al backend los datos y las dos imágenes (multipart). Si responde 201,
  /// navega a PantallaResultado; si hay error, muestra mensaje en español.
  Future<void> _enviarVerificacion() async {
    if (_archivoSelfie == null || _archivoCedula == null) return;
    setState(() => _enviando = true);
    String? mensajeError;
    try {
      // MultipartRequest = envío multipart/form-data (campos de texto + archivos).
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(verificationPostUrl),
      );
      // Campos de texto que espera el backend (nombres exactos de la API).
      request.fields['first_name'] = widget.nombre;
      request.fields['last_name'] = widget.apellido;
      request.fields['document_number'] = widget.documento;
      request.fields['birth_date'] = widget.fechaNacimiento;
      // Archivos: selfie y cedula_front. fromPath lee el archivo del disco.
      request.files.add(await http.MultipartFile.fromPath('selfie', _archivoSelfie!.path));
      request.files.add(await http.MultipartFile.fromPath('cedula_front', _archivoCedula!.path));

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw Exception('Tiempo de espera agotado. Revisa la red.'),
      );
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;
      if (response.statusCode == 201) {
        final datos = jsonDecode(response.body) as Map<String, dynamic>;
        // El backend devuelve: verification_id (UUID como string), similarity_score,
        // probability_same_person, decision, reasons. Parseo seguro por si algún valor viene distinto.
        final id = datos['verification_id'];
        final reasonsList = datos['reasons'];
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => PantallaResultado(
              verificationId: id != null ? id.toString() : '',
              similarityScore: _toDouble(datos['similarity_score'], 0.0),
              probabilitySamePerson: _toDouble(datos['probability_same_person'], 0.0),
              decision: datos['decision'] is String ? datos['decision'] as String : 'review',
              reasons: reasonsList is List
                  ? reasonsList.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).toList()
                  : [],
            ),
          ),
        );
        return;
      }
      // Mensajes según código HTTP (documentación del backend).
      switch (response.statusCode) {
        case 415:
          mensajeError = 'Formato de imagen no válido. Usa JPG o PNG.';
          break;
        case 413:
          mensajeError = 'La imagen es demasiado grande. Reduce el tamaño.';
          break;
        case 422:
          mensajeError = 'No se pudo detectar el rostro. Asegúrate de que se vea claro.';
          break;
        case 503:
          mensajeError = 'Verificación facial no disponible en el backend. Instala en backend_cdt: pip install -r requirements-ai.txt';
          break;
        case 404:
          mensajeError = 'No se encontró el servicio. Revisa la URL del backend.';
          break;
        default:
          mensajeError = 'Error del servidor (${response.statusCode}). Intenta más tarde.';
      }
    } on Exception catch (_) {
      if (mounted) {
        mensajeError = 'No se pudo conectar al backend. ¿Está encendido? ¿URL correcta en lib/config.dart?';
      }
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
        if (mensajeError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(mensajeError), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Selfie y cédula'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            const Text(
              'Datos ingresados:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text('${widget.nombre} ${widget.apellido} · Doc: ${widget.documento} · ${widget.fechaNacimiento}'),
            const SizedBox(height: 24),
            // --- Selfie ---
            const Text('1. Selfie (tu rostro)', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            if (_archivoSelfie != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(_archivoSelfie!, height: 120, width: double.infinity, fit: BoxFit.cover),
              )
            else
              const Text('Aún no has elegido una foto.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () => _elegirSelfie(usarCamara: true),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Cámara'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _elegirSelfie(usarCamara: false),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galería'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // --- Foto cédula ---
            const Text('2. Foto frontal de la cédula (donde se vea la foto)', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            if (_archivoCedula != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(_archivoCedula!, height: 120, width: double.infinity, fit: BoxFit.cover),
              )
            else
              const Text('Aún no has elegido una foto.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () => _elegirCedula(usarCamara: true),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Cámara'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _elegirCedula(usarCamara: false),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galería'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Botón enviar: llama al backend y, si todo va bien, lleva a la pantalla de resultado.
            if (_enviando)
              const Center(child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ))
            else
              ElevatedButton(
                onPressed: _puedeEnviar ? _enviarVerificacion : null,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Enviar verificación'),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _enviando ? null : () => Navigator.of(context).pop(),
              child: const Text('Volver al formulario'),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PantallaResultado - Muestra el resultado de la verificación (Fase 4 / Fase 5)
// -----------------------------------------------------------------------------
//
// Recibe los datos que devuelve el backend. Si vienes del POST solo tenemos
// verification_id, probabilidad, decisión y reasons. Si vienes del GET
// (consulta por ID) también podemos mostrar nombre, apellido, documento,
// fecha de nacimiento y fecha de creación (parámetros opcionales).
//
class PantallaResultado extends StatelessWidget {
  final String verificationId;
  final double similarityScore;
  final double probabilitySamePerson;
  final String decision;
  final List<String> reasons;
  final String? firstName;
  final String? lastName;
  final String? documentNumber;
  final String? birthDate;
  final String? createdAt;

  const PantallaResultado({
    super.key,
    required this.verificationId,
    required this.similarityScore,
    required this.probabilitySamePerson,
    required this.decision,
    required this.reasons,
    this.firstName,
    this.lastName,
    this.documentNumber,
    this.birthDate,
    this.createdAt,
  });

  /// Convierte la decisión del backend a un texto en español para el usuario.
  static String _textoDecision(String decision) {
    switch (decision) {
      case 'match':
        return 'Coincide (misma persona)';
      case 'review':
        return 'Revisión manual recomendada';
      case 'no_match':
        return 'No coincide';
      default:
        return decision;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Resultado de verificación'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            // Si la consulta fue por GET, mostramos los datos básicos del registro.
            if (firstName != null || lastName != null || documentNumber != null) ...[
              const Text('Datos de la verificación:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              if (firstName != null) Text('Nombre: $firstName'),
              if (lastName != null) Text('Apellido: $lastName'),
              if (documentNumber != null) Text('Documento: $documentNumber'),
              if (birthDate != null) Text('Fecha nacimiento: $birthDate'),
              if (createdAt != null) Text('Fecha de registro: $createdAt'),
              const SizedBox(height: 16),
            ],
            const Text(
              'Probabilidad de que sea la misma persona:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              '${probabilitySamePerson.toStringAsFixed(1)} %',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('Similitud (0-1): ${similarityScore.toStringAsFixed(2)}'),
            const SizedBox(height: 16),
            const Text('Decisión:', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text(
              _textoDecision(decision),
              style: const TextStyle(fontSize: 16),
            ),
            if (reasons.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Detalles:', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              ...reasons.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• $r'),
              )),
            ],
            const SizedBox(height: 24),
            const Text(
              'ID de verificación (guárdalo para consultar después):',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            SelectableText(
              verificationId,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('Nueva verificación'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                // Ir a la pantalla de consultar por ID (sin cerrar esta; al volver volvemos aquí).
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const PantallaConsultarId(),
                  ),
                );
              },
              child: const Text('Consultar otro ID'),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PantallaConsultarId - Consulta una verificación por su ID (Fase 5)
// -----------------------------------------------------------------------------
//
// El usuario escribe o pega el verification_id y pulsa "Buscar". Hacemos GET
// a /v1/verifications/{id}. Si existe, mostramos PantallaResultado con todos
// los datos; si no (404), mostramos mensaje claro.
//
class PantallaConsultarId extends StatefulWidget {
  const PantallaConsultarId({super.key});

  @override
  State<PantallaConsultarId> createState() => _PantallaConsultarIdState();
}

class _PantallaConsultarIdState extends State<PantallaConsultarId> {
  final TextEditingController _controladorId = TextEditingController();
  bool _buscando = false;

  @override
  void dispose() {
    _controladorId.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final id = _controladorId.text.trim();
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe el ID de verificación')),
      );
      return;
    }
    setState(() => _buscando = true);
    String? mensajeError;
    try {
      final uri = Uri.parse(verificationGetUrl(id));
      final response = await http.get(uri).timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw Exception('Tiempo de espera agotado. Revisa la red.'),
      );
      if (!mounted) return;
      if (response.statusCode == 200) {
        final body = response.body;
        if (body.isEmpty) {
          mensajeError = 'El servidor respondió vacío.';
        } else {
          try {
            final datos = jsonDecode(body) as Map<String, dynamic>;
            final reasonsList = datos['reasons'];
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => PantallaResultado(
                  verificationId: datos['verification_id']?.toString() ?? '',
                  similarityScore: _toDouble(datos['similarity_score'], 0.0),
                  probabilitySamePerson: _toDouble(datos['probability_same_person'], 0.0),
                  decision: datos['decision'] is String ? datos['decision'] as String : 'review',
                  reasons: reasonsList is List
                      ? reasonsList.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).toList()
                      : [],
                  firstName: datos['first_name']?.toString(),
                  lastName: datos['last_name']?.toString(),
                  documentNumber: datos['document_number']?.toString(),
                  birthDate: datos['birth_date']?.toString(),
                  createdAt: datos['created_at']?.toString(),
                ),
              ),
            );
            return;
          } on FormatException catch (_) {
            mensajeError = 'La respuesta del servidor no es válida (no es JSON esperado).';
          }
        }
      } else if (response.statusCode == 404) {
        mensajeError = 'No se encontró ninguna verificación con ese ID.';
      } else if (response.statusCode == 422) {
        mensajeError = 'ID con formato inválido. Debe ser un UUID (ej: 550e8400-e29b-41d4-a716-446655440000).';
      } else {
        mensajeError = 'Error del servidor (${response.statusCode}).';
      }
    } on FormatException catch (_) {
      if (mounted) mensajeError = 'URL inválida. Revisa que el ID no tenga espacios ni caracteres raros.';
    } on Exception catch (_) {
      if (mounted) {
        mensajeError = 'No se pudo conectar al backend. ¿Está encendido? ¿URL correcta en lib/config.dart?';
      }
    } finally {
      if (mounted) {
        setState(() => _buscando = false);
        if (mensajeError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(mensajeError), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Consultar por ID'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            const Text(
              'Ingresa el ID de la verificación que quieres consultar (lo puedes copiar desde el resultado de una verificación).',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controladorId,
              decoration: const InputDecoration(
                labelText: 'ID de verificación',
                hintText: 'Ej: 550e8400-e29b-41d4-a716-446655440000',
                border: OutlineInputBorder(),
              ),
              enabled: !_buscando,
            ),
            const SizedBox(height: 16),
            if (_buscando)
              const Center(child: CircularProgressIndicator())
            else
              ElevatedButton(
                onPressed: _buscar,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Buscar'),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _buscando ? null : () => Navigator.of(context).pop(),
              child: const Text('Volver'),
            ),
          ],
        ),
      ),
    );
  }
}
