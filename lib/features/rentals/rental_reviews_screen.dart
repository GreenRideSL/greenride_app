import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_popup.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../services/greenride_api.dart';
import 'catalog_form_support.dart';

/// Shared entry and review flow for bicycles and shops.
class RentalReviewsButton extends StatelessWidget {
  const RentalReviewsButton({
    super.key,
    required this.id,
    required this.name,
    this.shop = false,
    this.onChanged,
  });

  final int id;
  final String name;
  final bool shop;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.star_outline_rounded),
    label: Text(shop ? 'Shop Reviews' : 'Bicycle Reviews'),
    onPressed: () async {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RentalReviewsScreen(id: id, name: name, shop: shop),
        ),
      );
      if (context.mounted) onChanged?.call();
    },
  );
}

class RentalReviewsScreen extends StatefulWidget {
  const RentalReviewsScreen({
    super.key,
    required this.id,
    required this.name,
    this.shop = false,
  });

  final int id;
  final String name;
  final bool shop;

  @override
  State<RentalReviewsScreen> createState() => _RentalReviewsScreenState();
}

class _RentalReviewsScreenState extends State<RentalReviewsScreen> {
  final _api = GreenRideApi();
  final _reviews = <Map<String, dynamic>>[];
  Map<String, dynamic>? _mine;
  Map<String, dynamic> _summary = {};
  bool _canReview = false, _loading = true, _deleting = false;
  int _page = 0, _lastPage = 1;
  String? _error;

  String get _path =>
      '/rental-${widget.shop ? 'shops' : 'bikes'}/${widget.id}/reviews';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loading || _page >= _lastPage)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _api.request(
        'GET',
        _path,
        query: {'page': '${more ? _page + 1 : 1}'},
      );
      if (!mounted) return;
      final values = result['data'];
      if (values is! List) {
        throw const ApiException(0, {}, message: 'Unable to read reviews.');
      }
      setState(() {
        if (!more) _reviews.clear();
        final ids = _reviews.map((r) => r['id']).toSet();
        _reviews.addAll(
          values.whereType<Map<String, dynamic>>().where(
            (r) => !ids.contains(r['id']),
          ),
        );
        _mine = result['my_review'] as Map<String, dynamic>?;
        _summary = result['summary'] as Map<String, dynamic>? ?? {};
        _canReview = result['can_review'] == true;
        _page =
            ((result['meta'] as Map?)?['current_page'] as num?)?.toInt() ?? 1;
        _lastPage =
            ((result['meta'] as Map?)?['last_page'] as num?)?.toInt() ?? 1;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Unable to load reviews.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AppPopup(
        child: _ReviewEditor(api: _api, path: _path, initial: _mine),
      ),
    );
    if (saved == true) {
      invalidateRentalCatalog();
      if (mounted) await _load();
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppPopup(
        child: AlertDialog(
          title: const Text('Delete your review?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await _api.request('DELETE', _path);
      invalidateRentalCatalog();
      if (mounted) await _load();
    } on ApiException catch (error) {
      if (mounted) {
        showFeatureMessage(
          context,
          error.message ?? 'Unable to delete review.',
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    showNavigation: false,
    children: [
      FeatureHeader(
        title: widget.shop ? 'Shop Reviews' : 'Bicycle Reviews',
        subtitle: widget.name,
      ),
      const SizedBox(height: 16),
      GreenCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _summary['rating_count'] == null
                  ? 'Reviews'
                  : '${(_summary['rating_average'] as num?)?.toStringAsFixed(1) ?? '—'} / 5 · ${_summary['rating_count']} reviews',
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: 12),
            if (_canReview)
              FilledButton.icon(
                onPressed: _loading || _deleting ? null : _edit,
                icon: const Icon(Icons.rate_review_outlined),
                label: Text(
                  _mine == null ? 'Write a Review' : 'Edit Your Review',
                ),
              )
            else if (!_loading && _error == null)
              const Text(
                'Reviews are available after a completed rental.',
                style: AppTextStyles.caption,
              ),
            if (_mine != null)
              TextButton(
                onPressed: _deleting || _loading ? null : _delete,
                child: const Text(
                  'Delete Your Review',
                  style: TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null)
        TextButton.icon(
          onPressed: () => _load(),
          icon: const Icon(Icons.refresh),
          label: Text(_error!),
        ),
      if (!_loading && _error == null && _reviews.isEmpty)
        const GreenCard(
          child: Text(
            'No reviews yet. Be the first to share your experience.',
            style: AppTextStyles.body,
          ),
        ),
      for (final review in _reviews) ...[
        const SizedBox(height: 12),
        GreenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if ((review['reviewer_avatar_url'] as String?)
                          ?.trim()
                          .isNotEmpty ==
                      true) ...[
                    ProfileAvatar(
                      size: 32,
                      name:
                          review['reviewer_name'] as String? ?? 'Former rider',
                      imageUrl: review['reviewer_avatar_url'] as String,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      '${review['reviewer_name']}${review['is_mine'] == true ? ' (You)' : ''}',
                      style: AppTextStyles.label,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= ((review['rating'] as num?) ?? 0)
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 20,
                      color: AppColors.orange,
                    ),
                ],
              ),
              if ((review['comment'] as String?)?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(review['comment'] as String, style: AppTextStyles.body),
              ],
              const SizedBox(height: 8),
              Text(
                'Verified rental · ${('${review['created_at']}').split('T').first}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
      ],
      if (!_loading && _page < _lastPage)
        TextButton(
          onPressed: () => _load(more: true),
          child: const Text('Load more'),
        ),
    ],
  );
}

class _ReviewEditor extends StatefulWidget {
  const _ReviewEditor({required this.api, required this.path, this.initial});
  final GreenRideApi api;
  final String path;
  final Map<String, dynamic>? initial;

  @override
  State<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<_ReviewEditor> {
  late final _comment = TextEditingController(
    text: widget.initial?['comment'] as String? ?? '',
  );
  late int _rating = (widget.initial?['rating'] as num?)?.toInt() ?? 0;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_rating < 1) {
      setState(() => _error = 'Choose a rating from 1 to 5 stars.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.request(
        'PUT',
        widget.path,
        body: {'rating': _rating, 'comment': _comment.text.trim()},
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        setState(
          () => _error =
              error.message ?? 'Unable to save your review. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(
        widget.initial == null ? 'Write a Review' : 'Edit Your Review',
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i stars',
                      onPressed: _saving
                          ? null
                          : () => setState(() => _rating = i),
                      icon: Icon(
                        i <= _rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: AppColors.orange,
                        size: 32,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _comment,
                enabled: !_saving,
                maxLength: 1000,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Your experience (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save Review'),
        ),
      ],
    ),
  );
}
