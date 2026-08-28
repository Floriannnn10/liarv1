import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/widgets/index.dart';
import '../../services/audio_service.dart';
import '../../services/friends_service.dart';

/// Friends screen with search, online/all/requests tabs, and messaging.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({Key? key}) : super(key: key);

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  int _selectedNavIndex = 1;
  bool _isAddingFriend = false;

  @override
  void initState() {
    super.initState();
    AudioService().playLobby();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: Stack(
        children: [
          // Nebula background
          Positioned.fill(
            child: _buildNebulaBackground(),
          ),
          // Main content
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'FRIENDS',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                // Search bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: GlassCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: Theme.of(context).textTheme.bodyMedium,
                            decoration: InputDecoration(
                              hintText: 'Enter username to add...',
                              hintStyle: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                              border: InputBorder.none,
                              prefixIcon: const Icon(
                                LucideIcons.search,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            onSubmitted: (_) => _handleAddFriend(),
                          ),
                        ),
                        if (_isAddingFriend)
                          const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        else
                          IconButton(
                            icon: const Icon(
                              LucideIcons.userPlus,
                              color: AppColors.accentHighlight,
                            ),
                            onPressed: _handleAddFriend,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Custom sliding Segmented Tab bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _FriendsSegmentedTab(
                    controller: _tabController,
                    labels: const ['ONLINE', 'ALL', 'REQUESTS'],
                  ),
                ),
                const SizedBox(height: 24),
                // Tab content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // ONLINE
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: FriendsService().getFriendsStream(),
                        builder: (context, snap) {
                          if (!snap.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          final onlineFriends =
                              snap.data!.where((f) => f['isOnline'] as bool).toList();
                          return _buildFriendsList(onlineFriends);
                        },
                      ),
                      // ALL
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: FriendsService().getFriendsStream(),
                        builder: (context, snap) {
                          if (!snap.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          return _buildFriendsList(snap.data!);
                        },
                      ),
                      // REQUESTS
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: FriendsService().getIncomingRequestsStream(),
                        builder: (context, snap) {
                          if (!snap.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          return _buildRequestsList(snap.data!);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Bottom navigation
          BottomNav(
            currentIndex: _selectedNavIndex,
            onTap: (index) {
              if (index == _selectedNavIndex) return;
              setState(() => _selectedNavIndex = index);
              switch (index) {
                case 0:
                  context.go('/home');
                  break;
                case 1:
                  context.go('/friends');
                  break;
                case 2:
                  context.go('/store');
                  break;
                case 3:
                  context.go('/profile');
                  break;
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleAddFriend() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _isAddingFriend = true);
    try {
      await FriendsService().sendFriendRequest(query);
      _searchController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Friend request sent to $query!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.dangerStart,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAddingFriend = false);
    }
  }

  Widget _buildFriendsList(List<Map<String, dynamic>> friends) {
    if (friends.isEmpty) {
      return Center(
        child: Text(
          'No friends found',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
      child: Column(
        children: List.generate(
          friends.length,
          (index) {
            final friend = friends[index];
            final String friendUid = friend['uid'] as String;
            final String friendshipDocId = friend['friendshipDocId'] as String;
            final String friendName = friend['name'] as String;
            final bool isOnline = friend['isOnline'] as bool;
            final String status = friend['status'] as String;
            final String avatarUrl = friend['avatarUrl'] as String;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlassCard(
                child: Row(
                  children: [
                    Avatar(
                      size: AppSizes.avatarMedium,
                      isOnline: isOnline,
                      showGradientRing: isOnline,
                      initials: avatarUrl.isNotEmpty ? avatarUrl : friendName[0].toUpperCase(),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            friendName,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            isOnline ? status : 'Offline',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: isOnline ? AppColors.success : AppColors.textSecondary,
                                  fontWeight: isOnline ? FontWeight.bold : FontWeight.normal,
                                ),
                          ),
                        ],
                      ),
                    ),
                    // Action Buttons (Message & Delete)
                    GlassIconButton(
                      icon: LucideIcons.messageSquare,
                      size: 40,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Chat system coming soon!')),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      icon: LucideIcons.trash2,
                      size: 40,
                      iconColor: AppColors.dangerStart,
                      onPressed: () => _confirmRemoveFriend(friendName, friendshipDocId),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _confirmRemoveFriend(String name, String friendshipDocId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgPrimary,
        title: const Text('Remove Friend', style: TextStyle(color: Colors.white)),
        content: Text('Are you sure you want to remove $name from your friends list?',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FriendsService().removeFriendship(friendshipDocId);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$name removed.')),
                );
              }
            },
            child: const Text('REMOVE', style: TextStyle(color: AppColors.dangerStart, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestsList(List<Map<String, dynamic>> requests) {
    if (requests.isEmpty) {
      return Center(
        child: Text(
          'No pending requests',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
      child: Column(
        children: List.generate(
          requests.length,
          (index) {
            final request = requests[index];
            final String friendshipDocId = request['friendshipDocId'] as String;
            final String name = request['name'] as String;
            final String avatarUrl = request['avatarUrl'] as String;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlassCard(
                child: Row(
                  children: [
                    Avatar(
                      size: AppSizes.avatarMedium,
                      isOnline: false,
                      initials: avatarUrl.isNotEmpty ? avatarUrl : name[0].toUpperCase(),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Wants to be your friend',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      icon: LucideIcons.check,
                      size: 40,
                      iconColor: AppColors.success,
                      onPressed: () async {
                        await FriendsService().acceptFriendRequest(friendshipDocId);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Accepted friend request from $name!')),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      icon: LucideIcons.x,
                      size: 40,
                      iconColor: AppColors.dangerStart,
                      onPressed: () async {
                        await FriendsService().removeFriendship(friendshipDocId);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Declined friend request from $name.')),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNebulaBackground() {
    return Container(
      color: AppColors.bgPrimary,
      child: Stack(
        children: [
          Positioned(
            top: 100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentStart.withOpacity(0.08),
                    AppColors.accentStart.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 200,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentEnd.withOpacity(0.06),
                    AppColors.accentEnd.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean pill-shaped segmented tab control with animated sliding indicator for Friends Screen.
class _FriendsSegmentedTab extends StatefulWidget {
  final TabController controller;
  final List<String> labels;

  const _FriendsSegmentedTab({
    required this.controller,
    required this.labels,
  });

  @override
  State<_FriendsSegmentedTab> createState() => _FriendsSegmentedTabState();
}

class _FriendsSegmentedTabState extends State<_FriendsSegmentedTab> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTabChange);
  }

  void _onTabChange() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_onTabChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.controller.index;
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.glassBorder,
          width: 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = (constraints.maxWidth - 8) / widget.labels.length;
          return Stack(
            children: [
              // Sliding pill indicator
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                left: selectedIndex * tabWidth,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppGradients.primaryGradient,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentStart.withOpacity(0.35),
                        blurRadius: 10,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                ),
              ),
              // Tab labels
              Row(
                children: List.generate(
                  widget.labels.length,
                  (i) => Expanded(
                    child: GestureDetector(
                      onTap: () => widget.controller.animateTo(i),
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: i == selectedIndex
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                    fontWeight: i == selectedIndex
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    letterSpacing: 1.0,
                                  ) ??
                              const TextStyle(),
                          child: Text(widget.labels[i]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
