import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'core/constants.dart';
import 'services/tts_service.dart';
import 'services/yolo_service.dart';
import 'settings_model.dart';
import 'settings_page.dart';

class MainPage extends StatefulWidget {
  final CameraDescription camera;

  const MainPage({super.key, required this.camera});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isModelLoaded = false;
  bool _isProcessing = false;

  final YoloService _yoloService = YoloService();
  final TtsService _ttsService = TtsService();
  Timer? _timer;
  String _statusMessage = 'Inicializando...';
  String _lastSpoken = '';

  // Estado do "caminho": true = livre, false = obstáculo detectado.
  bool _caminhoLivre = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _ttsService.initialize();
    try {
      await _yoloService.initializeModel();
    } catch (e) {
      debugPrint('Erro ao carregar modelo: $e');
      if (mounted) {
        setState(() {
          _statusMessage = 'Falha ao carregar o modelo YOLO.';
        });
      }
    }

    if (!mounted) return;
    setState(() {
      _isModelLoaded = _yoloService.isLoaded;
    });

    _cameraController = CameraController(
      widget.camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _statusMessage = 'Análise ativa. Aguardando detecções...';
      });
      _timer = Timer.periodic(const Duration(seconds: 3), (_) => _processCycle());
    } catch (e) {
      debugPrint('Erro ao inicializar câmera: $e');
      if (mounted) {
        setState(() {
          _statusMessage = 'Erro ao inicializar a câmera.';
        });
      }
    }
  }

  Future<void> _processCycle() async {
    if (_isProcessing || !_isModelLoaded) return;
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isTakingPicture) return;

    _isProcessing = true;
    XFile? photo;
    try {
      photo = await controller.takePicture();
      final detections = await _yoloService.runInference(File(photo.path));

      if (!mounted) return;

      if (detections.isEmpty) {
        setState(() {
          _caminhoLivre = true;
          _statusMessage = 'Nenhum obstáculo detectado.';
        });
      } else {
        final messages = detections.map((d) {
          final original = d['objeto'] as String;
          final nome = cocoTranslations[original] ?? original;
          final posicao = d['posicao'] as String;
          return '$nome $posicao';
        }).toList();

        final spokenText = messages.join('. ');
        setState(() {
          _caminhoLivre = false;
          _statusMessage = spokenText;
        });

        // Speak only when enabled and message changed to avoid repetition spam.
        final settings = AppSettings.instance;
        if (settings.textToSpeech && spokenText != _lastSpoken) {
          _lastSpoken = spokenText;
          await _ttsService.speak(spokenText);
        }
      }
    } catch (e) {
      debugPrint('Erro no ciclo de detecção: $e');
    } finally {
      // Clean up captured file to avoid filling storage.
      if (photo != null) {
        try {
          final f = File(photo.path);
          if (await f.exists()) {
            await f.delete();
          }
        } catch (_) {
          // ignore cleanup errors
        }
      }
      _isProcessing = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    _ttsService.stop();
    _yoloService.dispose();
    super.dispose();
  }

  void _abrirConfiguracoes() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const SettingsPage()),
    );
  }

  Future<void> _ativarAudio() async {
    final settings = AppSettings.instance;
    if (!settings.textToSpeech) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ative o Text-to-Speech nas configurações.')),
      );
      return;
    }

    final text = _statusMessage.isNotEmpty
        ? _statusMessage
        : (_caminhoLivre ? 'Caminho livre' : 'Obstáculo à frente');
    await _ttsService.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _caminhoLivre ? const Color(0xFFBFE3CE) : const Color(0xFFF2C9C9);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Linha superior: botão de Configurações + botão de áudio
              Row(
                children: [
                  Expanded(
                    child: _ConfiguracoesButton(onTap: _abrirConfiguracoes),
                  ),
                  const SizedBox(width: 12),
                  _AudioButton(onTap: _ativarAudio),
                ],
              ),
              const SizedBox(height: 16),

              // Painel de notificações e feedback
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Preview da câmera (imagem central)
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    color: Colors.black12,
                    child: _buildCameraArea(),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Status do caminho (CAMINHO LIVRE / OBSTÁCULO)
              Text(
                _caminhoLivre ? 'CAMINHO LIVRE' : 'OBSTÁCULO À FRENTE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: _caminhoLivre ? Colors.black87 : Colors.red[800],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraArea() {
    if (!_isModelLoaded && _statusMessage.startsWith('Falha')) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black87),
          ),
        ),
      );
    }

    if (!_isCameraInitialized || _cameraController == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Iniciando câmera e modelo...'),
          ],
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _cameraController!.value.previewSize!.height,
            height: _cameraController!.value.previewSize!.width,
            child: CameraPreview(_cameraController!),
          ),
        ),
        if (_isProcessing)
          const Positioned(
            top: 12,
            right: 12,
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      ],
    );
  }
}

/// Botão verde "CONFIGURAÇÕES" com ícone de engrenagem.
class _ConfiguracoesButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ConfiguracoesButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF5EB891),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.settings, color: Colors.white, size: 26),
              SizedBox(width: 10),
              Text(
                'CONFIGURAÇÕES',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão quadrado branco com ícone de áudio.
class _AudioButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AudioButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          child: const Icon(
            Icons.volume_up,
            color: Color(0xFF5EB891),
            size: 30,
          ),
        ),
      ),
    );
  }
}
