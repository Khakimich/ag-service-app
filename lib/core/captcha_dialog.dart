// AG_CAPTCHA1 — капча перед отправкой кода по звонку/SMS (защита от SMS-бомберов)
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'api_client.dart';
import 'i18n.dart';

/// Корневой навигатор приложения: нужен, чтобы показать капчу
/// из репозитория, где нет BuildContext.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Показывает окно с картинкой. Возвращает поля для запроса
/// (`captcha_id`, `captcha_answer`) или `null`, если пользователь закрыл окно.
Future<Map<String, String>?> askCaptcha(ApiClient api, {String? error}) async {
  final context = rootNavigatorKey.currentContext;
  if (context == null) return null;

  return showDialog<Map<String, String>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _CaptchaDialog(api: api, error: error),
  );
}

class _CaptchaDialog extends StatefulWidget {
  const _CaptchaDialog({required this.api, this.error});

  final ApiClient api;
  final String? error;

  @override
  State<_CaptchaDialog> createState() => _CaptchaDialogState();
}

class _CaptchaDialogState extends State<_CaptchaDialog> {
  final _answer = TextEditingController();
  String? _id;
  String? _svg;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.error;
    _load();
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _answer.clear();
    });
    try {
      final data = await widget.api.get('/api/auth/captcha') as Map;
      if (!mounted) return;
      setState(() {
        _id = data['captcha_id']?.toString();
        _svg = data['svg']?.toString();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _svg = null;
        _error = tr('Не удалось загрузить картинку. Нажмите «обновить».');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _submit() {
    final answer = _answer.text.trim();
    if (_id == null || answer.length != 5) {
      setState(() => _error = tr('Введите 5 цифр с картинки'));
      return;
    }
    Navigator.of(context).pop({'captcha_id': _id!, 'captcha_answer': answer});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('Подтвердите, что вы не робот')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Введите цифры с картинки')),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 170,
                height: 64,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F1EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _loading
                    ? const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : (_svg == null
                        ? const Icon(Icons.image_not_supported_outlined)
                        : SvgPicture.string(_svg!, width: 170, height: 64)),
              ),
              IconButton(
                tooltip: tr('Другая картинка'),
                icon: const Icon(Icons.refresh),
                onPressed: _loading ? null : _load,
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _answer,
            autofocus: true,
            keyboardType: TextInputType.number,
            maxLength: 5,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: tr('5 цифр'),
              counterText: '',
              border: const OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Отмена')),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: Text(tr('Продолжить')),
        ),
      ],
    );
  }
}
