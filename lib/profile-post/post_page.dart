import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:repair_mobile/barter/barter_page.dart';
import 'package:repair_mobile/cart/screens/cart_page.dart';

import 'models/profile_post_models.dart';
import 'screens/post_detail_page.dart';
import 'screens/post_form_page.dart';
import 'services/http_profile_post_repository.dart';
import 'services/profile_post_repository.dart';
import 'theme/profile_post_theme.dart';
import 'widgets/post_filter_sheet.dart';
import 'widgets/profile_banner.dart';
import 'widgets/profile_post_card.dart';
import 'widgets/repair_bottom_navbar.dart';
import 'widgets/repair_header_bar.dart';
import 'widgets/repair_toast.dart';

/// Main Profile Post screen (`Unggahan Saya` / `Barang yang Anda Unggah`).
class PostPage extends StatefulWidget {
  const PostPage({
    super.key,
    this.repository,
    this.onNavTabSelected,
    this.showHeaderBar = true,
    this.showNavBar = true,
  });

  /// Defaults to the live Django DRF client when not injected.
  final ProfilePostRepository? repository;

  /// Optional override for bottom navbar tab taps (useful for testing/shell integration).
  final ValueChanged<RepairNavTab>? onNavTabSelected;

  /// Whether to render the top [RepairHeaderBar]; disabled when [MainShell]
  /// already renders the unified app header above all tabs.
  final bool showHeaderBar;

  /// False inside the app's main shell, which draws the shared navbar for
  /// every tab so the Posts tab looks the same as the others.
  final bool showNavBar;

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  late ProfilePostRepository _repository;
  late bool _ownsRepository;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;

  ProfileUserSummary _userSummary = const ProfileUserSummary(
    displayName: 'Pengguna RePair',
    defaultLocationCode: '3276',
    defaultLocationLabel: 'Kota Depok, Jawa Barat',
  );
  ProfileStats _stats = const ProfileStats(
    period: StatsPeriod.all,
    showDelta: false,
    rating: StatMetric(value: 0),
    posts: StatMetric(value: 0),
  );
  StatsPeriod _selectedPeriod = StatsPeriod.all;
  PostFilterQuery _filter = const PostFilterQuery();

  final List<ProfilePost> _posts = [];
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasNextPage = false;
  String? _errorMessage;
  bool _isAuthError = false;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? HttpProfilePostRepository();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void didUpdateWidget(covariant PostPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.repository != oldWidget.repository) {
      final previous = _repository;
      if (_ownsRepository && previous is HttpProfilePostRepository) {
        previous.dispose();
      }
      _ownsRepository = widget.repository == null;
      _repository = widget.repository ?? HttpProfilePostRepository();
      _posts.clear();
      _filter = const PostFilterQuery();
      _hasNextPage = false;
      _errorMessage = null;
      _isAuthError = false;
      _loadInitial();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    final repository = _repository;
    if (_ownsRepository && repository is HttpProfilePostRepository) {
      repository.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isLoadingMore || !_hasNextPage) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 180) {
      _loadPosts(reset: false);
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isInitialLoading = true;
      _errorMessage = null;
      _isAuthError = false;
    });

    try {
      final summary = await _repository.fetchUserSummary();
      if (!mounted) return;
      setState(() => _userSummary = summary);
    } catch (_) {
      // Keep fallback user summary if summary lookup fails.
    }

    await Future.wait([_loadStats(_selectedPeriod), _loadPosts(reset: true)]);
  }

  Future<void> _loadStats(StatsPeriod period) async {
    try {
      final stats = await _repository.fetchStats(period);
      if (!mounted) return;
      setState(() {
        _selectedPeriod = period;
        _stats = stats;
      });
    } on ProfilePostException {
      // Stats error is non-fatal when post list already communicates auth/network state.
    }
  }

  Future<void> _loadPosts({required bool reset}) async {
    if (!reset && (_isLoadingMore || !_hasNextPage)) return;

    final nextPage = reset ? 1 : _filter.page + 1;
    setState(() {
      if (reset) {
        _isInitialLoading = true;
        _errorMessage = null;
        _isAuthError = false;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      final query = _filter.copyWith(page: nextPage);
      final result = await _repository.fetchPosts(query);
      if (!mounted) return;

      setState(() {
        if (reset) {
          _posts
            ..clear()
            ..addAll(result.results);
        } else {
          _posts.addAll(result.results);
        }
        _filter = query;
        _hasNextPage = result.hasNext;
        _isInitialLoading = false;
        _isLoadingMore = false;
        _errorMessage = null;
        _isAuthError = false;
      });
    } on ProfilePostException catch (error) {
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _isLoadingMore = false;
        _errorMessage = error.message;
        _isAuthError = error.isAuthError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _isLoadingMore = false;
        _errorMessage = 'Terjadi kesalahan saat memuat daftar post.';
        _isAuthError = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _filter = _filter.copyWith(query: value.trim(), page: 1);
      _loadPosts(reset: true);
    });
  }

  Future<void> _openFilterSheet() async {
    final updated = await showPostFilterSheet(
      context,
      currentFilter: _filter,
      repository: _repository,
    );
    if (updated == null || !mounted) return;
    setState(() => _filter = updated);
    await _loadPosts(reset: true);
  }

  void _handleNavTap(RepairNavTab tab) {
    if (widget.onNavTabSelected != null) {
      widget.onNavTabSelected!(tab);
      return;
    }

    switch (tab) {
      case RepairNavTab.posts:
        return;
      case RepairNavTab.home:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const BarterPage()),
        );
      case RepairNavTab.cart:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const CartPage()));
      case RepairNavTab.settings:
        showRepairToast(
          context,
          message: 'Buka tab Settings dari halaman utama untuk mengelola akun.',
          isError: true,
        );
    }
  }

  Future<void> _openCreatePost() async {
    final created = await Navigator.of(context).push<ProfilePost>(
      MaterialPageRoute(
        builder: (_) =>
            PostFormPage(repository: _repository, userSummary: _userSummary),
      ),
    );
    if (created != null && mounted) {
      await Future.wait([_loadStats(_selectedPeriod), _loadPosts(reset: true)]);
    }
  }

  Future<void> _openPostDetail(ProfilePost post) async {
    final changed = await Navigator.of(context).push<bool>(
      // TODO: RASYA UBAH INI YA, sesuaiin sama route ke Detail Page
      MaterialPageRoute(
        builder: (_) => PostDetailPage(
          initialPost: post,
          repository: _repository,
          userSummary: _userSummary,
        ),
      ),
    );
    if (changed == true && mounted) {
      await Future.wait([_loadStats(_selectedPeriod), _loadPosts(reset: true)]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brandGreen = ProfilePostColors.brandGreenOf(context);
    return Scaffold(
      extendBodyBehindAppBar: widget.showHeaderBar,
      backgroundColor: ProfilePostColors.pageBackgroundOf(context),
      appBar: widget.showHeaderBar
          ? RepairHeaderBar(
              showBackButton: Navigator.canPop(context),
              roundedBottom: true,
            )
          : null,
      body: RefreshIndicator(
        color: brandGreen,
        edgeOffset: MediaQuery.paddingOf(context).top,
        onRefresh: _loadInitial,
        child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: ProfileBanner(
                      user: _userSummary,
                      stats: _stats,
                      selectedPeriod: _selectedPeriod,
                      onSelectPeriod: _loadStats,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Barang yang Anda Unggah',
                            style: TextStyle(
                              color: ProfilePostColors.textPrimaryOf(context),
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _SearchBar(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            onClear: () {
                              _searchController.clear();
                              _filter = _filter.copyWith(query: '', page: 1);
                              _loadPosts(reset: true);
                            },
                          ),
                          const SizedBox(height: 10),
                          _FilterChipsRow(
                            filter: _filter,
                            onOpenFilter: _openFilterSheet,
                            onClearLocation: () {
                              setState(() {
                                _filter = _filter.copyWith(
                                  locationCode: '',
                                  location: '',
                                  page: 1,
                                );
                              });
                              _loadPosts(reset: true);
                            },
                            onClearCondition: () {
                              setState(() {
                                _filter = _filter.copyWith(
                                  clearCondition: true,
                                  page: 1,
                                );
                              });
                              _loadPosts(reset: true);
                            },
                            onClearStatus: () {
                              setState(() {
                                _filter = _filter.copyWith(
                                  clearStatus: true,
                                  page: 1,
                                );
                              });
                              _loadPosts(reset: true);
                            },
                            onCycleSort: () {
                              final values = PostSortOrder.values;
                              final nextSort =
                                  values[(values.indexOf(_filter.sort) + 1) %
                                      values.length];
                              setState(() {
                                _filter = _filter.copyWith(
                                  sort: nextSort,
                                  page: 1,
                                );
                              });
                              _loadPosts(reset: true);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  ..._buildPostsSlivers(),
                  const SliverToBoxAdapter(child: SizedBox(height: 92)),
                ],
              ),
      ),
      floatingActionButton: _CreatePostFab(onPressed: _openCreatePost),
      bottomNavigationBar: widget.showNavBar
          ? RepairBottomNavBar(
              activeTab: RepairNavTab.posts,
              onSelectTab: _handleNavTap,
            )
          : null,
    );
  }

  List<Widget> _buildPostsSlivers() {
    final brandGreen = ProfilePostColors.brandGreenOf(context);
    if (_isInitialLoading) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: brandGreen),
          ),
        ),
      ];
    }

    if (_errorMessage != null && _posts.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _ErrorStateCard(
            message: _errorMessage!,
            isAuthError: _isAuthError,
            onRetry: _loadInitial,
            onOpenLogin: _isAuthError
                ? () => _handleNavTap(RepairNavTab.settings)
                : null,
          ),
        ),
      ];
    }

    if (_posts.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _EmptyPostsState(
            hasActiveFilters: _filter.hasActiveFilters,
            onResetFilters: () {
              _searchController.clear();
              setState(() => _filter = const PostFilterQuery());
              _loadPosts(reset: true);
            },
            onCreatePost: _openCreatePost,
          ),
        ),
      ];
    }

    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.5);
    final cardExtent = 120.0 + (164.0 * textScale);

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: cardExtent,
          ),
          delegate: SliverChildBuilderDelegate((context, index) {
            final post = _posts[index];
            return ProfilePostCard(
              post: post,
              onTap: () => _openPostDetail(post),
            );
          }, childCount: _posts.length),
        ),
      ),
      if (_isLoadingMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: brandGreen,
                ),
              ),
            ),
          ),
        )
      else if (_hasNextPage)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Center(
              child: OutlinedButton(
                key: const ValueKey('load_more_posts_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: brandGreen,
                  side: BorderSide(color: brandGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: () => _loadPosts(reset: false),
                child: const Text('Muat lebih banyak'),
              ),
            ),
          ),
        ),
    ];
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = ProfilePostColors.isDark(context);
    final muted = ProfilePostColors.mutedTextOf(context);
    final textPrimary = ProfilePostColors.textPrimaryOf(context);

    return Container(
      decoration: BoxDecoration(
        color: ProfilePostColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? Border.all(color: ProfilePostColors.borderOf(context))
            : null,
        boxShadow: [
          BoxShadow(
            color: ProfilePostColors.black.withValues(
              alpha: isDark ? 0.25 : 0.05,
            ),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            key: const ValueKey('posts_search_input'),
            controller: controller,
            onChanged: onChanged,
            style: TextStyle(color: textPrimary, fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Cari barang, deskripsi, atau barang tukaran',
              hintStyle: TextStyle(color: muted, fontSize: 13),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: muted,
                size: 20,
              ),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close_rounded, size: 18, color: muted),
                      onPressed: onClear,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.filter,
    required this.onOpenFilter,
    required this.onClearLocation,
    required this.onClearCondition,
    required this.onClearStatus,
    required this.onCycleSort,
  });

  final PostFilterQuery filter;
  final VoidCallback onOpenFilter;
  final VoidCallback onClearLocation;
  final VoidCallback onClearCondition;
  final VoidCallback onClearStatus;
  final VoidCallback onCycleSort;

  @override
  Widget build(BuildContext context) {
    final textPrimary = ProfilePostColors.textPrimaryOf(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Material(
            color: ProfilePostColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: const ValueKey('open_filter_sheet_btn'),
              borderRadius: BorderRadius.circular(20),
              onTap: onOpenFilter,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: ProfilePostColors.borderOf(context),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: textPrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Filter',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _YellowChip(
            key: const ValueKey('sort_cycle_chip'),
            label: filter.sort.label,
            onTap: onCycleSort,
          ),
          if (filter.status != null) ...[
            const SizedBox(width: 8),
            _YellowChip(label: filter.status!.label, onRemove: onClearStatus),
          ],
          if (filter.condition != null) ...[
            const SizedBox(width: 8),
            _YellowChip(
              label: filter.condition!.label,
              onRemove: onClearCondition,
            ),
          ],
          if (filter.location.trim().isNotEmpty) ...[
            const SizedBox(width: 8),
            _YellowChip(
              label: filter.location.trim(),
              onRemove: onClearLocation,
            ),
          ],
        ],
      ),
    );
  }
}

class _YellowChip extends StatelessWidget {
  const _YellowChip({
    super.key,
    required this.label,
    this.onTap,
    this.onRemove,
  });

  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final fg = ProfilePostColors.filterYellowForegroundOf(context);
    return Material(
      color: ProfilePostColors.filterYellow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap ?? onRemove,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.close_rounded, size: 14, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatePostFab extends StatelessWidget {
  const _CreatePostFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        gradient: ProfilePostColors.bannerGradientOf(context),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: ProfilePostColors.brandFillOf(context).withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          key: const ValueKey('create_post_fab'),
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: const Icon(
            Icons.add_rounded,
            color: ProfilePostColors.white,
            size: 30,
          ),
        ),
      ),
    );
  }
}

class _EmptyPostsState extends StatelessWidget {
  const _EmptyPostsState({
    required this.hasActiveFilters,
    required this.onResetFilters,
    required this.onCreatePost,
  });

  final bool hasActiveFilters;
  final VoidCallback onResetFilters;
  final VoidCallback onCreatePost;

  @override
  Widget build(BuildContext context) {
    final muted = ProfilePostColors.mutedTextOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: ProfilePostColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ProfilePostColors.borderOf(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: ProfilePostColors.inputFillOf(context),
              child: Icon(
                Icons.inventory_2_outlined,
                color: muted,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Belum ada post yang cocok',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ProfilePostColors.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasActiveFilters
                  ? 'Ubah filter pencarian atau reset untuk melihat semua barang Anda.'
                  : 'Tekan tombol + untuk mulai mengunggah barang barter pertama Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: muted),
            ),
            const SizedBox(height: 16),
            if (hasActiveFilters)
              OutlinedButton(
                onPressed: onResetFilters,
                child: const Text('Reset Filter'),
              )
            else
              FilledButton.icon(
                style: ProfilePostStyles.primaryButton(context: context),
                onPressed: onCreatePost,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah Barang'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  const _ErrorStateCard({
    required this.message,
    required this.isAuthError,
    required this.onRetry,
    this.onOpenLogin,
  });

  final String message;
  final bool isAuthError;
  final VoidCallback onRetry;
  final VoidCallback? onOpenLogin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: ProfilePostColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ProfilePostColors.borderOf(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: ProfilePostColors.dangerSoftOf(context),
              child: Icon(
                isAuthError ? Icons.lock_outline : Icons.cloud_off_rounded,
                color: ProfilePostColors.dangerTextOf(context),
                size: 26,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ProfilePostColors.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (onOpenLogin != null)
                  FilledButton(
                    style: ProfilePostStyles.primaryButton(context: context),
                    onPressed: onOpenLogin,
                    child: const Text('Buka Pengaturan Akun'),
                  ),
                OutlinedButton(
                  onPressed: onRetry,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
