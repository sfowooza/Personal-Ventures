import 'dart:io';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../../../../services/ai/local_llama_service.dart';

part 'model_download_provider.g.dart';

enum DownloadStatus {
  notDownloaded,
  downloading,
  completed,
  error,
}

class ModelInfo {
  final String name;
  final String description;
  final String url;
  final String fileName;
  final int sizeInMB;
  final DownloadStatus status;
  final double progress;
  final String? errorMessage;

  ModelInfo({
    required this.name,
    required this.description,
    required this.url,
    required this.fileName,
    required this.sizeInMB,
    this.status = DownloadStatus.notDownloaded,
    this.progress = 0.0,
    this.errorMessage,
  });

  ModelInfo copyWith({
    String? name,
    String? description,
    String? url,
    String? fileName,
    int? sizeInMB,
    DownloadStatus? status,
    double? progress,
    String? errorMessage,
  }) {
    return ModelInfo(
      name: name ?? this.name,
      description: description ?? this.description,
      url: url ?? this.url,
      fileName: fileName ?? this.fileName,
      sizeInMB: sizeInMB ?? this.sizeInMB,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class ModelDownloadState {
  final Map<String, ModelInfo> models;
  final bool isLoading;
  final String? currentDownload;

  const ModelDownloadState({
    required this.models,
    this.isLoading = false,
    this.currentDownload,
  });

  ModelDownloadState copyWith({
    Map<String, ModelInfo>? models,
    bool? isLoading,
    String? currentDownload,
  }) {
    return ModelDownloadState(
      models: models ?? this.models,
      isLoading: isLoading ?? this.isLoading,
      currentDownload: currentDownload ?? this.currentDownload,
    );
  }
}

@riverpod
class ModelDownload extends _$ModelDownload {
  http.Client? _httpClient;

  @override
  ModelDownloadState build() {
    _checkExistingModels();
    return ModelDownloadState(models: _getAvailableModels());
  }

  Map<String, ModelInfo> _getAvailableModels() {
    final llamaService = LocalLlamaService.instance;
    final models = llamaService.availableModels;

    return models.map((name, url) {
      final fileName = url.split('/').last;
      int sizeMB = 1000;

      if (name.contains('1B') || name.contains('1b')) {
        sizeMB = 1000;
      } else if (name.contains('2B') || name.contains('2b')) {
        sizeMB = 1600;
      } else if (name.contains('3B') || name.contains('3b')) {
        sizeMB = 2000;
      } else if (name.contains('4B') || name.contains('4b')) {
        sizeMB = 2500;
      }

      return MapEntry(
        fileName,
        ModelInfo(
          name: name,
          description: _getModelDescription(name),
          url: url,
          fileName: fileName,
          sizeInMB: sizeMB,
        ),
      );
    });
  }

  String _getModelDescription(String name) {
    if (name.contains('Stable LM')) {
      return 'Fast and efficient. Good for most phones.';
    } else if (name.contains('Phi-3')) {
      return 'High quality, slightly slower.';
    } else if (name.contains('Gemma')) {
      return 'Good balance of speed and quality.';
    }
    return 'AI model for financial advice.';
  }

  Future<void> _checkExistingModels() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final modelDir = Directory('${appDir.path}/models');

      if (!await modelDir.exists()) {
        return;
      }

      final files = await modelDir.list().toList();
      final currentModels = Map<String, ModelInfo>.from(state.models);

      for (var file in files) {
        if (file.path.endsWith('.gguf')) {
          final fileName = file.path.split('/').last;
          if (currentModels.containsKey(fileName)) {
            currentModels[fileName] = currentModels[fileName]!.copyWith(
              status: DownloadStatus.completed,
              progress: 1.0,
            );
          }
        }
      }

      state = state.copyWith(models: currentModels);
    } catch (_) {}
  }

  Future<void> downloadModel(String fileName) async {
    final model = state.models[fileName];
    if (model == null) return;

    state = state.copyWith(
      models: {
        ...state.models,
        fileName: model.copyWith(status: DownloadStatus.downloading, progress: 0.0),
      },
      currentDownload: fileName,
    );

    try {
      final appDir = await getApplicationDocumentsDirectory();
      final modelDir = Directory('${appDir.path}/models');
      if (!await modelDir.exists()) {
        await modelDir.create(recursive: true);
      }

      final savePath = '${modelDir.path}/$fileName';

      _httpClient = http.Client();
      final request = http.Request('GET', Uri.parse(model.url));
      final response = await _httpClient!.send(request);

      if (response.statusCode != 200) {
        throw Exception('Failed to download model: ${response.statusCode}');
      }

      final contentLength = response.contentLength ?? model.sizeInMB * 1024 * 1024;
      final file = File(savePath);
      final sink = file.openWrite();

      int downloadedBytes = 0;

      await response.stream.listen(
        (chunk) {
          sink.add(chunk);
          downloadedBytes += chunk.length;
          final progress = downloadedBytes / contentLength;

          state = state.copyWith(
            models: {
              ...state.models,
              fileName: model.copyWith(progress: progress.clamp(0.0, 1.0)),
            },
          );
        },
        onDone: () async {
          await sink.close();
          _httpClient?.close();
        },
        onError: (e) async {
          await sink.close();
          _httpClient?.close();
        },
        cancelOnError: true,
      ).asFuture();

      state = state.copyWith(
        models: {
          ...state.models,
          fileName: model.copyWith(
            status: DownloadStatus.completed,
            progress: 1.0,
          ),
        },
        currentDownload: null,
      );

      await LocalLlamaService.instance.loadModel(savePath);
    } catch (e) {
      state = state.copyWith(
        models: {
          ...state.models,
          fileName: model.copyWith(
            status: DownloadStatus.error,
            errorMessage: e.toString(),
          ),
        },
        currentDownload: null,
      );
    }
  }

  Future<void> deleteModel(String fileName) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final modelFile = File('${appDir.path}/models/$fileName');

      if (await modelFile.exists()) {
        await modelFile.delete();
      }

      state = state.copyWith(
        models: {
          ...state.models,
          fileName: state.models[fileName]!.copyWith(
            status: DownloadStatus.notDownloaded,
            progress: 0.0,
            errorMessage: null,
          ),
        },
      );
    } catch (_) {}
  }

  Future<void> cancelDownload() async {
    _httpClient?.close();
    state = state.copyWith(currentDownload: null);
  }

  String? getLoadedModel() {
    return LocalLlamaService.instance.modelPath?.split('/').last;
  }

  int getTotalSize() {
    return state.models.values.fold(0, (sum, model) => sum + model.sizeInMB);
  }
}
