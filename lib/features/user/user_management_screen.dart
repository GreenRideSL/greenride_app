import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../models/auth_user.dart';
import '../../services/app_data_store.dart';
import '../../services/greenride_api.dart';
import '../more/more_options_sheet.dart';
import '../profile/profile_screen.dart';
import 'add_user_screen.dart';
import 'edit_user_screen.dart';
import 'user_form_support.dart';

enum _UserFilter { all, riders, providers }

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key, this.api});

  final GreenRideApi? api;

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final _api = widget.api ?? GreenRideApi();
  final _scrollController = ScrollController();
  final _users = <AuthUser>[];
  final _deleting = <int>{};
  Timer? _searchDebounce;
  int _requestId = 0;
  int _page = 0;
  int? _totalUsers;
  bool _hasMore = false;
  bool _loading = true;
  String? _error;
  _UserFilter _selectedFilter = _UserFilter.all;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadUsers();
  }

  Future<void> _loadUsers({bool reset = true}) async {
    if (!reset &&
        (_loading || !_hasMore || (_searchDebounce?.isActive ?? false))) {
      return;
    }
    _searchDebounce?.cancel();
    final requestId = reset ? ++_requestId : _requestId;
    final page = reset ? 1 : _page + 1;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) _users.clear();
    });
    try {
      final response = await _api.users(
        query: _searchController.text.trim(),
        role: switch (_selectedFilter) {
          _UserFilter.all => null,
          _UserFilter.riders => 'rider',
          _UserFilter.providers => 'provider',
        },
        page: page,
      );
      if (!mounted || requestId != _requestId) return;
      final users = (response['data'] as List).map(AuthUser.fromJson).toList();
      final meta = response['meta'] as Map<String, dynamic>;
      setState(() {
        _users.addAll(users);
        _page = page;
        _hasMore = page < (meta['last_page'] as int);
        _totalUsers = meta['total_users'] as int;
      });
    } on ApiException catch (error) {
      if (mounted && requestId == _requestId) {
        setState(() => _error = userErrorMessage(error));
      }
    } on FormatException {
      if (mounted && requestId == _requestId) {
        setState(
          () => _error = 'Unable to read the user list. Please try again.',
        );
      }
    } finally {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 250 && _error == null) {
      _loadUsers(reset: false);
    }
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    // Invalidate in-flight results immediately, including during the debounce.
    _requestId++;
    _searchDebounce = Timer(const Duration(milliseconds: 300), _loadUsers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _api.close();
    super.dispose();
  }

  void _selectFilter(_UserFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() => _selectedFilter = filter);
    _loadUsers();
  }

  void _showFilters() => showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final filter in _UserFilter.values)
            ListTile(
              title: Text(switch (filter) {
                _UserFilter.all => 'All Users',
                _UserFilter.riders => 'Riders',
                _UserFilter.providers => 'Providers',
              }),
              selected: filter == _selectedFilter,
              onTap: () {
                Navigator.pop(context);
                _selectFilter(filter);
              },
            ),
        ],
      ),
    ),
  );

  Widget _buildUsers() => RefreshIndicator(
    onRefresh: _loadUsers,
    child: ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _users.isEmpty ? 1 : _users.length + (_hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        if (_users.isEmpty) {
          return SizedBox(
            height: 220,
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : _error != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: _loadUsers,
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  : const _EmptyUsersState(),
            ),
          );
        }
        if (index == _users.length) {
          return Center(
            child: _loading
                ? const CircularProgressIndicator()
                : TextButton(
                    onPressed: () => _loadUsers(reset: false),
                    child: Text(
                      _error == null ? 'Load more' : 'Retry loading more users',
                    ),
                  ),
          );
        }
        final user = _users[index];
        return _UserCard(
          user: user,
          onEdit: () => _openEditUser(user),
          onDelete: () => _deleteUser(user),
        );
      },
    ),
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteUser(AuthUser user) async {
    if (!_deleting.add(user.id)) return;
    try {
      if (!await confirmUserRemoval(context, user.name) || !mounted) return;
      await _api.deleteUser(user.id);
      if (!mounted) return;
      _showMessage('${user.name} removed.');
      await _loadUsers();
    } on ApiException catch (error) {
      if (mounted) _showMessage(userErrorMessage(error));
    } finally {
      _deleting.remove(user.id);
    }
  }

  Future<void> _openAddUser() async {
    final changed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const AddUserScreen()));
    if (changed == true && mounted) await _loadUsers();
  }

  Future<void> _openEditUser(AuthUser user) async {
    final changed = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => EditUserScreen(user: user)));
    if (changed == true && mounted) await _loadUsers();
  }

  void _openProfile() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));

  void _onNavigationTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 4,
    onMore: () => MoreOptionsSheet.show(context),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: _onNavigationTap,
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                _ManagementHeader(onProfileTap: _openProfile),
                _ManagementControls(
                  selectedFilter: _selectedFilter,
                  searchController: _searchController,
                  onFilterChanged: _selectFilter,
                  onSearchChanged: _onSearchChanged,
                  onAddUser: _openAddUser,
                  onFilterMenu: _showFilters,
                  totalUsers: _totalUsers,
                ),
                Expanded(child: _buildUsers()),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ManagementHeader extends StatelessWidget {
  const _ManagementHeader({required this.onProfileTap});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) => Container(
    height: 79,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(bottom: BorderSide(color: Color(0xFFF0F2F1))),
    ),
    child: Row(
      children: [
        Image.asset(
          AppAssets.greenrideWordmark,
          width: 132,
          height: 50,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
        ),
        const Spacer(),
        Tooltip(
          message: 'Open profile',
          child: InkWell(
            onTap: onProfileTap,
            customBorder: const CircleBorder(),
            child: _AvatarImage(
              avatarUrl:
                  AppDataStore.instance.profileData?['avatar_url'] as String?,
              size: 49,
              borderColor: Color(0xFFC7E2D1),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ManagementControls extends StatelessWidget {
  const _ManagementControls({
    required this.selectedFilter,
    required this.searchController,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onAddUser,
    required this.onFilterMenu,
    required this.totalUsers,
  });

  final _UserFilter selectedFilter;
  final TextEditingController searchController;
  final ValueChanged<_UserFilter> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onAddUser;
  final VoidCallback onFilterMenu;
  final int? totalUsers;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: AppColors.white,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
    child: Column(
      children: [
        _RoleFilterTabs(
          totalUsers: totalUsers,
          selectedFilter: selectedFilter,
          onChanged: onFilterChanged,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Manage Accounts',
                style: TextStyle(
                  color: AppColors.greyText,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(
              height: 34,
              child: FilledButton.icon(
                onPressed: onAddUser,
                style: FilledButton.styleFrom(
                  backgroundColor: _managementGreen,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: const StadiumBorder(),
                  elevation: 0,
                ),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(
                  'Add User',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            textAlignVertical: TextAlignVertical.center,
            style: const TextStyle(color: AppColors.darkText, fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search by name, hub or phone...',
              hintStyle: const TextStyle(
                color: Color(0xFFA3ABB5),
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFFA3ABB5),
                size: 18,
              ),
              prefixIconConstraints: const BoxConstraints.tightFor(
                width: 40,
                height: 36,
              ),
              suffixIcon: IconButton(
                onPressed: onFilterMenu,
                tooltip: 'Filter',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
                icon: const Icon(
                  Icons.filter_alt_outlined,
                  color: Color(0xFFA3ABB5),
                  size: 18,
                ),
              ),
              suffixIconConstraints: const BoxConstraints.tightFor(
                width: 40,
                height: 36,
              ),
              filled: true,
              fillColor: const Color(0xFFFAFBFC),
              contentPadding: EdgeInsets.zero,
              border: _searchBorder(),
              enabledBorder: _searchBorder(),
              focusedBorder: _searchBorder(color: _managementGreen),
            ),
          ),
        ),
      ],
    ),
  );

  OutlineInputBorder _searchBorder({Color color = const Color(0xFFDCE2E0)}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color),
      );
}

class _RoleFilterTabs extends StatelessWidget {
  const _RoleFilterTabs({
    required this.totalUsers,
    required this.selectedFilter,
    required this.onChanged,
  });

  final _UserFilter selectedFilter;
  final int? totalUsers;
  final ValueChanged<_UserFilter> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 45,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: const Color(0xFFF4F5F6),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Expanded(
          flex: 11,
          child: _RoleTab(
            filter: _UserFilter.all,
            label: 'All Users',
            icon: Icons.groups_2_outlined,
            count: totalUsers?.toString() ?? '—',
            selected: selectedFilter == _UserFilter.all,
            onTap: onChanged,
          ),
        ),
        Expanded(
          flex: 9,
          child: _RoleTab(
            filter: _UserFilter.riders,
            label: 'Riders',
            icon: Icons.person_outline_rounded,
            selected: selectedFilter == _UserFilter.riders,
            onTap: onChanged,
          ),
        ),
        Expanded(
          flex: 9,
          child: _RoleTab(
            filter: _UserFilter.providers,
            label: 'Providers',
            icon: Icons.business_outlined,
            selected: selectedFilter == _UserFilter.providers,
            onTap: onChanged,
          ),
        ),
      ],
    ),
  );
}

class _RoleTab extends StatelessWidget {
  const _RoleTab({
    required this.filter,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final _UserFilter filter;
  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<_UserFilter> onTap;
  final String? count;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? _managementGreen : Colors.transparent,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => onTap(filter),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? AppColors.white : const Color(0xFF7D8792),
                size: 17,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.white : const Color(0xFF5B6570),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFBDECCF)
                        : const Color(0xFFE1E6E8),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    count!,
                    style: TextStyle(
                      color: selected ? _managementGreen : AppColors.greyText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.onEdit,
    required this.onDelete,
  });

  final AuthUser user;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    height: 89,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xFFF0F2F1)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D101828),
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      children: [
        _AvatarImage(
          avatarUrl: user.avatarUrl,
          size: 58,
          borderColor: user.role == UserRole.provider
              ? const Color(0xFFC9DDF4)
              : const Color(0xFFC5EEDB),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkText,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _RoleBadge(role: user.role),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'ID: #${switch (user.role) {
                  UserRole.rider => 'U',
                  UserRole.provider => 'P',
                  UserRole.admin => 'A',
                }}-${user.id}',
                style: const TextStyle(color: AppColors.greyText, fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _UserActionButton(
          icon: Icons.edit_outlined,
          tooltip: 'Edit ${user.name}',
          onTap: onEdit,
        ),
        const SizedBox(width: 8),
        _UserActionButton(
          icon: Icons.delete_outline_rounded,
          tooltip: 'Delete ${user.name}',
          destructive: true,
          onTap: onDelete,
        ),
      ],
    ),
  );
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({
    this.avatarUrl,
    required this.size,
    required this.borderColor,
  });

  final String? avatarUrl;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: AppColors.white,
      shape: BoxShape.circle,
      border: Border.all(color: borderColor, width: 1.5),
    ),
    child: ClipOval(
      child: UserPhoto(url: avatarUrl, size: size - 7),
    ),
  );
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final isProvider = role == UserRole.provider;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isProvider ? const Color(0xFFF0F6FF) : const Color(0xFFCFF5DE),
        borderRadius: BorderRadius.circular(13),
        border: isProvider ? Border.all(color: const Color(0xFFBDD7F2)) : null,
      ),
      child: Text(
        role.label,
        style: TextStyle(
          color: isProvider ? const Color(0xFF2C66C7) : const Color(0xFF208152),
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _UserActionButton extends StatelessWidget {
  const _UserActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: destructive
              ? const Color(0xFFFFF3F3)
              : const Color(0xFFF4F6F6),
          borderRadius: BorderRadius.circular(10),
          border: destructive
              ? Border.all(color: const Color(0xFFF2C4C8), width: 1)
              : null,
        ),
        child: Icon(
          icon,
          size: 18,
          color: destructive
              ? const Color(0xFFD63945)
              : const Color(0xFF344054),
        ),
      ),
    ),
  );
}

class _EmptyUsersState extends StatelessWidget {
  const _EmptyUsersState();

  @override
  Widget build(BuildContext context) => const Center(
    child: Text(
      'No users found',
      style: TextStyle(
        color: AppColors.greyText,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

const _managementGreen = Color(0xFF108348);
