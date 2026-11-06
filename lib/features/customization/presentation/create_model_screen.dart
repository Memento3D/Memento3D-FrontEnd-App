import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../reconstruction/data/real_execution_guard.dart';
import 'customization_screen.dart';
import '../data/customization_api.dart';

const _viewLabels = {
  'front': 'Chính diện',
  'left': 'Nghiêng trái',
  'right': 'Nghiêng phải',
  'back': 'Phía sau (tùy chọn)',
};

class CreateModelScreen extends StatefulWidget {
  const CreateModelScreen({super.key, this.scanId, this.scanName, this.api});
  final String? scanId, scanName;
  final ApiClient? api;
  @override
  State<CreateModelScreen> createState() => _CreateModelScreenState();
}

class _CreateModelScreenState extends State<CreateModelScreen> {
  late final ApiClient _api;
  final _picker = ImagePicker();
  final _images = <String, XFile>{}, _uploaded = <String, String>{};
  Map<String, dynamic>? _capabilities;
  String? _scanId, _error;
  bool _busy = false, _consent = false, _submitted = false;
  double _upload = 0;
  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiClient();
    _scanId = widget.scanId;
    unawaited(_loadCapabilities());
  }

  Future<void> _loadCapabilities() async {
    try {
      final value = Map<String, dynamic>.from(
        await _api.get('/api/v1/reconstruction/capabilities') as Map,
      );
      if (value['supportedFormats'] is! List ||
          value['maxFileSizeMb'] is! num ||
          value['maxImages'] is! int) {
        throw const FormatException('Cấu hình ảnh không hợp lệ');
      }
      if (mounted) {
        setState(() {
          _capabilities = value;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : 'Không lấy được cấu hình ảnh. Hãy thử lại.',
        );
      }
    }
  }

  String _mime(XFile file) {
    if (file.mimeType != null) return file.mimeType!;
    final name = file.name.toLowerCase();
    return name.endsWith('.png')
        ? 'image/png'
        : name.endsWith('.webp')
        ? 'image/webp'
        : name.endsWith('.jpg') || name.endsWith('.jpeg')
        ? 'image/jpeg'
        : 'application/octet-stream';
  }

  Future<void> _pick(String view, ImageSource source) async {
    if (_busy || _capabilities == null) return;
    try {
      final file = await _picker.pickImage(source: source);
      if (file == null || !mounted) return;
      if (!(_capabilities!['supportedFormats'] as List).contains(_mime(file))) {
        throw const FormatException('Định dạng ảnh chưa được hỗ trợ.');
      }
      if (await file.length() >
          (_capabilities!['maxFileSizeMb'] as num) * 1024 * 1024) {
        throw FormatException(
          'Ảnh vượt ${_capabilities!['maxFileSizeMb']} MiB.',
        );
      }
      if (!mounted) return;
      setState(() {
        if (_uploaded.isNotEmpty) {
          _scanId = null;
          _uploaded.clear();
          _submitted = false;
        }
        _images[view] = file;
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException ? error.message : 'Không mở được camera/thư viện. Bạn có thể thử chọn ảnh từ thiết bị.',
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_busy ||
        !_consent ||
        _capabilities == null ||
        !['front', 'left', 'right'].every(_images.containsKey)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _upload = 0;
    });
    try {
      if (_scanId == null) {
        final scan = Map<String, dynamic>.from(
          await _api.post(
            '/api/v1/scans',
            body: {
              'name':
                  widget.scanName ??
                  'Kỷ vật 3D ${DateTime.now().toIso8601String().substring(0, 10)}',
              'input_mode': 'image',
            },
          ) as Map,
        );
        _scanId = scan['id'] as String;
      }
      var completed = 0;
      for (final entry in _images.entries) {
        if (!mounted) return;
        if (!_uploaded.containsKey(entry.key)) {
          final file = http.MultipartFile.fromBytes(
            'file',
            await entry.value.readAsBytes(),
            filename: entry.value.name,
            contentType: MediaType.parse(_mime(entry.value)),
          );
          final response = Map<String, dynamic>.from(
            await _api.postMultipart(
              '/api/v1/scans/$_scanId/images?view_hint=${entry.key}',
              files: [file],
              expectedStatusCode: 201,
            ) as Map,
          );
          _uploaded[entry.key] = (response['image'] as Map)['id'] as String;
        }
        completed++;
        if (mounted) setState(() => _upload = completed / _images.length);
      }
      Map<String, dynamic>? job;
      if (!mounted) return;
      if (_submitted) {
        try {
          job = Map<String, dynamic>.from(
            await _api.get('/api/v1/scans/$_scanId/reconstruction-jobs') as Map,
          );
        } on ApiException catch (error) {
          if (error.statusCode != 404) rethrow;
        }
      }
      if (job == null) {
        _submitted = true;
        job = Map<String, dynamic>.from(
          await _api.post(
            '/api/v1/reconstructions/previews',
            body: {
              'scanId': _scanId,
              'inputImageId': _uploaded['front'],
              'profile': 'preview',
            },
          ) as Map,
        );
      }
      requireRealExecution(job);
      final id = job['job_id'] as String;
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ModelProgressScreen(scanId: _scanId!, jobId: id, api: _api),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error is ApiException ? error.message : 'Chưa tạo được tác vụ. Giữ nguyên bộ ảnh và thử lại để tiếp tục phiên tải.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tạo kỷ vật 3D')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Ảnh của bạn, kỷ vật của bạn',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Chọn đủ ba góc chính diện, trái và phải của cùng một người. Giữ nét mặt tự nhiên, đủ sáng; ảnh phía sau là tùy chọn.',
            ),
          ),
          if (_capabilities == null) ...[
            const LinearProgressIndicator(),
            TextButton(
              onPressed: _loadCapabilities,
              child: const Text('Tải lại cấu hình'),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          for (final entry in _viewLabels.entries)
            if (entry.key != 'back' ||
                (_capabilities?['maxImages'] as int? ?? 4) >= 4)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.value,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (_images[entry.key] != null)
                        Image.file(
                          File(_images[entry.key]!.path),
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: _busy || _capabilities == null
                                ? null
                                : () => _pick(entry.key, ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Chọn ảnh'),
                          ),
                          TextButton.icon(
                            onPressed: _busy || _capabilities == null
                                ? null
                                : () => _pick(entry.key, ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Chụp ảnh'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          CheckboxListTile(
            value: _consent,
            onChanged: _busy
                ? null
                : (value) => setState(() => _consent = value ?? false),
            title: const Text(
              'Tôi có quyền sử dụng các ảnh này và đồng ý cho xử lý để tạo mô hình 3D.',
            ),
          ),
          if (_busy) LinearProgressIndicator(value: _upload),
          const Text(
            'Sau khi dựng xong, bạn có thể chọn mũ hoặc tóc, thêm kính và lưu thiết kế mà không tạo lại khuôn mặt.',
          ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed:
              _busy ||
                  _capabilities == null ||
                  !_consent ||
                  !['front', 'left', 'right'].every(_images.containsKey)
              ? null
              : _submit,
          child: Text(_busy ? 'Đang gửi bộ ảnh…' : 'Tạo mô hình xem trước'),
        ),
      ),
    ),
  );
}

class ModelProgressScreen extends StatefulWidget {
  const ModelProgressScreen({
    super.key,
    required this.scanId,
    this.jobId,
    this.api,
  });
  final String scanId;
  final String? jobId;
  final ApiClient? api;
  @override
  State<ModelProgressScreen> createState() => _ModelProgressScreenState();
}

class _ModelProgressScreenState extends State<ModelProgressScreen>
    with WidgetsBindingObserver {
  late final ApiClient _api;
  Timer? _timer;
  bool _polling = false, _opening = false, _paused = false;
  String? _jobId, _error;
  String _status = 'queued', _stage = '';
  num? _progress;
  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiClient();
    _jobId = widget.jobId;
    WidgetsBinding.instance.addObserver(this);
    unawaited(_poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    if (_paused) {
      _timer?.cancel();
    } else {
      unawaited(_poll());
    }
  }

  Future<void> _poll() async {
    if (!mounted || _polling || _opening || _paused) return;
    _timer?.cancel();
    _polling = true;
    try {
      if (_jobId == null) {
        final latest = Map<String, dynamic>.from(
          await _api.get('/api/v1/scans/${widget.scanId}/reconstruction-jobs')
              as Map,
        );
        _jobId = latest['job_id'] as String;
      }
      final job = Map<String, dynamic>.from(
        await _api.get('/api/v1/reconstruction-jobs/$_jobId') as Map,
      );
      requireRealExecution(job);
      if (!mounted) return;
      setState(() {
        _status = (job['status'] as String).toLowerCase();
        _stage = job['stage'] as String? ?? '';
        _progress = job['progress'] as num?;
        _error = null;
      });
      if (_status == 'done' || _status == 'completed') {
        final raw = await _api.get(
          '/api/v1/reconstruction-jobs/$_jobId/outputs',
        );
        if (raw is! List) throw const FormatException('Output list invalid');
        final files = raw
            .whereType<Map>()
            .where((v) => (v['format'] as String? ?? '').toLowerCase() == 'glb')
            .toList();
        if (files.isEmpty) {
          throw const FormatException(
            'Tác vụ đã xong nhưng chưa có model. Bấm Tải lại mô hình.',
          );
        }
        final outputId =
            (files.first['output_id'] ?? files.first['id']) as String;
        if (!mounted) return;
        _opening = true;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CustomizationScreen(
              outputId: outputId,
              api: CustomizationApi(client: _api),
            ),
          ),
        );
        if (mounted) Navigator.of(context).pop();
        return;
      }
      if (_status == 'failed' || _status == 'cancelled') {
        setState(
          () => _error =
              job['error_message'] as String? ??
              'Tác vụ đã dừng. Bạn có thể tạo phiên mới hoặc xem lại sau.',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : error is FormatException
              ? error.message
              : 'Chưa cập nhật được tiến trình. Tác vụ vẫn có thể đang chạy.',
        );
      }
    } finally {
      _polling = false;
      if (mounted &&
          !_paused &&
          !_opening &&
          !['done', 'completed', 'failed', 'cancelled'].contains(_status)) {
        _timer = Timer(const Duration(seconds: 4), () => unawaited(_poll()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final failed = ['failed', 'cancelled'].contains(_status),
        done = ['done', 'completed'].contains(_status);
    final stage =
        {
          'downloading': 'Tải ảnh đầu vào',
          'preprocessing': 'Tiền xử lý ảnh',
          'shape_generation': 'Tạo hình khối',
          'texturing': 'Tạo texture',
          'validating': 'Kiểm tra mô hình',
          'exporting': 'Xuất mô hình',
          'uploading': 'Lưu kết quả',
        }[_stage] ??
        (_status == 'queued' ? 'Đang chờ đến lượt' : 'Đang xử lý');
    return Scaffold(
      appBar: AppBar(title: const Text('Tiến trình tạo 3D')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              failed
                  ? 'Tác vụ đã dừng'
                  : done
                  ? 'Đang mở thiết kế'
                  : 'Đang dựng kỷ vật của bạn',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            if (!failed)
              LinearProgressIndicator(
                value: _progress == null
                    ? null
                    : (_progress! / 100).clamp(0, 1).toDouble(),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(stage),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _polling ? null : _poll,
              child: Text(done ? 'Tải lại mô hình' : 'Kiểm tra lại trạng thái'),
            ),
            const Text(
              'Bạn có thể quay về danh sách và mở lại tác vụ. Đừng gửi lại ảnh chỉ vì mất kết nối.',
            ),
          ],
        ),
      ),
    );
  }
}
