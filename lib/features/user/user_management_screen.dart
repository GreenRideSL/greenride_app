import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../more/more_options_sheet.dart';
import '../profile/profile_screen.dart';
import 'add_user_screen.dart';
import 'edit_user_screen.dart';

enum _UserFilter { all, riders, providers }

enum _UserRole {
  rider('Rider'),
  provider('Provider');

  const _UserRole(this.label);

  final String label;
}

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final List<_UserRecord> _users = List<_UserRecord>.of(_initialUsers);

  _UserFilter _selectedFilter = _UserFilter.all;

  List<_UserRecord> get _visibleUsers {
    final query = _searchController.text.trim().toLowerCase();

    return _users.where((user) {
      final matchesRole = switch (_selectedFilter) {
        _UserFilter.all => true,
        _UserFilter.riders => user.role == _UserRole.rider,
        _UserFilter.providers => user.role == _UserRole.provider,
      };

      if (!matchesRole) return false;
      if (query.isEmpty) return true;

      return user.name.toLowerCase().contains(query) ||
          user.id.toLowerCase().contains(query) ||
          user.role.label.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectFilter(_UserFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() => _selectedFilter = filter);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _deleteUser(_UserRecord user) {
    setState(() => _users.remove(user));
    _showMessage('${user.name} removed from the list.');
  }

  void _openAddUser() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const AddUserScreen()));

  void _openEditUser() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const EditUserScreen()));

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
                  onSearchChanged: (_) => setState(() {}),
                  onAddUser: _openAddUser,
                ),
                Expanded(
                  child: _visibleUsers.isEmpty
                      ? const _EmptyUsersState()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: _visibleUsers.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final user = _visibleUsers[index];
                            return _UserCard(
                              user: user,
                              onEdit: _openEditUser,
                              onDelete: () => _deleteUser(user),
                            );
                          },
                        ),
                ),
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
            child: const _AvatarImage(
              assetPath: AppAssets.userManagementHeader,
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
  });

  final _UserFilter selectedFilter;
  final TextEditingController searchController;
  final ValueChanged<_UserFilter> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onAddUser;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: AppColors.white,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
    child: Column(
      children: [
        _RoleFilterTabs(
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
                onPressed: () {},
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
    required this.selectedFilter,
    required this.onChanged,
  });

  final _UserFilter selectedFilter;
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
            count: '1,420',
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

  final _UserRecord user;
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
          assetPath: user.assetPath,
          size: 58,
          borderColor: user.role == _UserRole.provider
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
                'ID: ${user.id}',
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
    required this.assetPath,
    required this.size,
    required this.borderColor,
  });

  final String assetPath;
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
      child: Image.asset(
        assetPath,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
      ),
    ),
  );
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final _UserRole role;

  @override
  Widget build(BuildContext context) {
    final isProvider = role == _UserRole.provider;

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

class _UserRecord {
  const _UserRecord({
    required this.name,
    required this.role,
    required this.id,
    required this.assetPath,
  });

  final String name;
  final _UserRole role;
  final String id;
  final String assetPath;
}

const _managementGreen = Color(0xFF108348);

const _initialUsers = <_UserRecord>[
  _UserRecord(
    name: 'Kasun Perera',
    role: _UserRole.rider,
    id: '#U-8421',
    assetPath: AppAssets.userKasun,
  ),
  _UserRecord(
    name: "Mark's Bike Hub",
    role: _UserRole.provider,
    id: '#P-1092',
    assetPath: AppAssets.userMarksBikeHub,
  ),
  _UserRecord(
    name: 'Alex Morgan',
    role: _UserRole.rider,
    id: '#U-5529',
    assetPath: AppAssets.userAlex,
  ),
  _UserRecord(
    name: 'Sarah Jenkins',
    role: _UserRole.rider,
    id: '#U-9204',
    assetPath: AppAssets.userSarah,
  ),
  _UserRecord(
    name: 'David Silva',
    role: _UserRole.provider,
    id: '#P-3341',
    assetPath: AppAssets.userDavid,
  ),
  _UserRecord(
    name: 'Elena Rostova',
    role: _UserRole.rider,
    id: '#U-4712',
    assetPath: AppAssets.userElena,
  ),
  _UserRecord(
    name: 'Marcus Vance',
    role: _UserRole.provider,
    id: '#P-8820',
    assetPath: AppAssets.userMarcus,
  ),
  _UserRecord(
    name: 'Priya Sharma',
    role: _UserRole.rider,
    id: '#U-3195',
    assetPath: AppAssets.userPriya,
  ),
  _UserRecord(
    name: 'Daniel Chen',
    role: _UserRole.rider,
    id: '#U-6204',
    assetPath: AppAssets.userDaniel,
  ),
  _UserRecord(
    name: 'EcoWheel Solutions',
    role: _UserRole.provider,
    id: '#P-5140',
    assetPath: AppAssets.userEcoWheel,
  ),
];
