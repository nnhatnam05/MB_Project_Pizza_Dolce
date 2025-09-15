import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/url_utils.dart';
import '../foods/food_api.dart';
import '../foods/food_models.dart';
import '../widgets/home_header.dart';
import '../widgets/home_footer.dart';
import '../cart/cart_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _api = FoodApi();
  int _activeSlide = 0;
  late PageController _heroController;
  Timer? _heroTimer;
  List<Food> _allFoods = [];
  List<Food> _popular = [];
  bool _loading = true;
  int _currentIndex = 0;
  int _pageIndex = 0;
  late PageController _pageController;
  Timer? _autoScrollTimer;
  String? _selectedType;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _listHeaderKey = GlobalKey();
  
  // Auto-slide control
  bool _isUserInteracting = false;
  bool _isAppInForeground = true;
  
  // Mini-cart state
  bool _showMiniCart = false;
  Timer? _miniCartTimer;
  
  // Debounce for category selection
  Timer? _debounceTimer;
  bool _isUnavailable(String? status) {
    final s = (status ?? '').trim().toUpperCase();
    return s == 'UNAVAILABLE' || s == 'UNVAILABLE' || s == 'SOLD_OUT' || s == 'OUT_OF_STOCK';
  }
  // Alias mapping to support BE/Web variations
  static const Map<String, List<String>> _typeAliases = {
    'PIZZA': ['PIZZA'],
    'APPETIZERS': ['APPETIZERS', 'APPERTIZER', 'APPETIZER', 'APPETIZER(S)'],
    'SALADS': ['SALADS', 'SALAD'],
    'DRINKS': ['DRINKS', 'DRINK', 'BEVERAGES', 'BEVERAGE'],
    'PASTA_MAIN': ['PASTA_MAIN', 'PASTA/MAIN', 'PASTA-MAIN', 'PASTA MAIN'],
    'OTHER': ['OTHER', 'OTHERS', 'DESSERT', 'DESSERTS'],
  };

  final _slides = const [
    {'title': 'Summer Collection', 'desc': 'Experience the joy with our Summer Collection', 'image': 'assets/images/pizza_slide_1.png'},
    {'title': 'Gift Voucher', 'desc': 'Give your loved ones more than just a gift', 'image': 'assets/images/pizza_slide_2.png'},
    {'title': 'New Arrivals', 'desc': 'Discover our latest additions to the menu', 'image': 'assets/images/pizza_slide_3.png'},
    {'title': 'Special Offers', 'desc': 'Grab our limited time offers and discounts', 'image': 'assets/images/pizza_slide_4.jpg'},
    {'title': 'Family Packs', 'desc': 'Enjoy meals with your family with our special packs', 'image': 'assets/images/pizza_slide_5.jpg'},
    {'title': 'New Flavors', 'desc': 'Try our latest seasonal specialties', 'image': 'assets/images/pizza_slide_6.jpg'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(viewportFraction: 0.9);
    _heroController = PageController(viewportFraction: 0.9);
    _loadFoods();
    _restoreLastCategory();
  }

  Future<void> _loadFoods() async {
    setState(() => _loading = true);
    try {
      final data = await _api.getAll();
      if (!mounted) return;
      setState(() {
        _allFoods = data;
        _popular = data.where((f) => f.status?.toUpperCase() == 'AVAILABLE').take(10).toList();
      });
      if (_popular.length > 1) {
        _startAutoSlides();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải dữ liệu: $e'),
            action: SnackBarAction(
              label: 'Thử lại',
              onPressed: _loadFoods,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _scrollController.dispose();
    _heroController.dispose();
    _autoScrollTimer?.cancel();
    _heroTimer?.cancel();
    _miniCartTimer?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    _isAppInForeground = state == AppLifecycleState.resumed;
    if (_isAppInForeground) {
      _startAutoSlides();
    } else {
      _stopAutoSlides();
    }
  }

  void _restoreLastCategory() {
    // TODO: Implement with SharedPreferences
    // For now, keep null (All)
  }

  void _saveLastCategory() {
    // TODO: Implement with SharedPreferences
  }

  void _startAutoSlides() {
    if (_isUserInteracting || !_isAppInForeground) return;
    
    // Start hero auto-slide
    _heroTimer?.cancel();
    if (_slides.length > 1) {
      _heroTimer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!mounted || _isUserInteracting || !_isAppInForeground) return;
        final next = (_activeSlide + 1) % _slides.length;
        _heroController.animateToPage(
          next,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
        setState(() => _activeSlide = next);
      });
    }

    // Start popular auto-scroll
    _autoScrollTimer?.cancel();
    if (_popular.length > 1) {
      _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
        if (!mounted || _isUserInteracting || !_isAppInForeground) return;
        final nextPage = (_pageIndex + 1) % _popular.length;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
        setState(() => _pageIndex = nextPage);
      });
    }
  }

  void _stopAutoSlides() {
    _heroTimer?.cancel();
    _autoScrollTimer?.cancel();
  }





  void _onPageChanged(int index) {
    if (mounted) {
      setState(() => _pageIndex = index);
    }
    // Reset auto-scroll timer after user interaction
    _autoScrollTimer?.cancel();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && !_isUserInteracting && _isAppInForeground) {
        _startAutoSlides();
      }
    });
  }

  void _onHeroPageChanged(int index) {
    if (!mounted) return;
    setState(() => _activeSlide = index);
    // Reset hero timer after user interaction
    _heroTimer?.cancel();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && !_isUserInteracting && _isAppInForeground) {
        _startAutoSlides();
      }
    });
  }



  void _onTabTapped(int index) {
    switch (index) {
      case 0: 
        setState(() => _currentIndex = index);
        break;
      case 1: 
        Navigator.of(context).pushNamed('/orders'); 
        break;
      case 2: 
        Navigator.of(context).pushNamed('/chat'); 
        break;
      case 3: 
        Navigator.of(context).pushNamed('/vouchers'); 
        break;
      case 4: 
        Navigator.of(context).pushNamed('/profile'); 
        break;
    }
  }

  void _addToCart(Food food) {
    cartState.add(food);
    HapticFeedback.lightImpact();
    
    // Show mini-cart
    setState(() => _showMiniCart = true);
    _miniCartTimer?.cancel();
    _miniCartTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showMiniCart = false);
    });

    // Show snackbar with undo
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã thêm ${food.name} (x1)'),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () {
            cartState.remove(food.id);
            setState(() => _showMiniCart = false);
            _miniCartTimer?.cancel();
          },
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _scrollToHeader() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      if (!mounted) return;
      final ctx = _listHeaderKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFF232F54),
      appBar: const HomeHeader(title: 'Dolce'),
      body: RefreshIndicator(
        onRefresh: _loadFoods,
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            // Hero slider
            SizedBox(
              height: 200,
              child: Listener(
                onPointerDown: (_) => _isUserInteracting = true,
                onPointerUp: (_) {
                  _isUserInteracting = false;
                  Future.delayed(const Duration(seconds: 2), () {
                    if (mounted && _isAppInForeground) _startAutoSlides();
                  });
                },
                child: PageView.builder(
                  controller: _heroController,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: _onHeroPageChanged,
                  itemCount: _slides.length,
                  itemBuilder: (ctx, i) {
                    final s = _slides[i];
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeInOut,
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        image: DecorationImage(
                          image: AssetImage(s['image']!),
                          fit: BoxFit.cover,
                        ),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 6))],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.7),
                              Colors.black.withValues(alpha: 0.4),
                              Colors.transparent,
                            ],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                        ),
                        padding: const EdgeInsets.all(16),
                        alignment: Alignment.bottomLeft,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s['title']!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                shadows: [
                                  Shadow(
                                    offset: Offset(0, 1),
                                    blurRadius: 3,
                                    color: Colors.black54,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s['desc']!,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 14,
                                shadows: const [
                                  Shadow(
                                    offset: Offset(0, 1),
                                    blurRadius: 2,
                                    color: Colors.black54,
                                  ),
                                ],
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            
            // Category filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('Tất cả', null, Icons.all_inclusive),
                    const SizedBox(width: 8),
                    _buildFilterChip('Pizza', 'PIZZA', Icons.local_pizza),
                    const SizedBox(width: 8),
                    _buildFilterChip('Khai vị', 'APPETIZERS', Icons.restaurant_menu),
                    const SizedBox(width: 8),
                    _buildFilterChip('Salad', 'SALADS', Icons.eco),
                    const SizedBox(width: 8),
                    _buildFilterChip('Đồ uống', 'DRINKS', Icons.local_drink),
                    const SizedBox(width: 8),
                    _buildFilterChip('Pasta/Main', 'PASTA_MAIN', Icons.restaurant),
                    const SizedBox(width: 8),
                    _buildFilterChip('Khác', 'OTHER', Icons.more_horiz),
                  ],
                ),
              ),
            ),
            
            // Popular section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Popular', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ),
            
            const SizedBox(height: 12),
            
                        // Popular items
            SizedBox(
              height: (MediaQuery.of(context).size.width - 32) + 125,
              child: _loading
                  ? _buildPopularSkeleton()
                  : Column(
                      children: [
                        Expanded(
                          child: Listener(
                            onPointerDown: (_) => _isUserInteracting = true,
                            onPointerUp: (_) {
                              _isUserInteracting = false;
                              Future.delayed(const Duration(seconds: 2), () {
                                if (mounted && _isAppInForeground) _startAutoSlides();
                              });
                            },
                            child: PageView.builder(
                              controller: _pageController,
                              physics: const BouncingScrollPhysics(),
                              onPageChanged: _onPageChanged,
                              itemCount: _popular.length,
                              itemBuilder: (ctx, i) => _buildPopularCard(_popular[i]),
                            ),
                          ),
                        ),
                        if (_popular.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(_popular.length, (index) {
                                return GestureDetector(
                                  onTap: () {
                                    _pageController.animateToPage(
                                      index,
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  },
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _pageIndex == index 
                                          ? Colors.white 
                                          : Colors.white.withValues(alpha: 0.3),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                      ],
                    ),
            ),
            
            // Dynamic list section: All or selected category
            Padding(
              key: _listHeaderKey,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedType == null ? 'All' : _typeDisplayName(_selectedType!),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  if (_selectedType != null)
                    TextButton(
                      onPressed: () => setState(() => _selectedType = null),
                      child: const Text('Tất cả', style: TextStyle(color: Colors.white70)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ..._buildFilteredFoodCards(),
            
            const SizedBox(height: 100), // Space for bottom navigation
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Mini-cart bar
          if (_showMiniCart && cartState.value.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.shopping_cart, color: scheme.onPrimaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${cartState.value.length} món',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          '\$${cartState.subtotal.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _showMiniCart = false);
                      _miniCartTimer?.cancel();
                      Navigator.of(context).pushNamed('/cart');
                    },
                    child: const Text('Xem giỏ'),
                  ),
                ],
              ),
            ),
          HomeFooter(
            currentIndex: _currentIndex,
            onTabTapped: _onTabTapped,
          ),
        ],
      ),
    );
  }

  Widget _buildPopularSkeleton() {
    return Column(
      children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: Container(color: Colors.grey[300]),
                  ),
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      children: [
                        Container(height: 16, color: Colors.grey[300]),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(width: 60, height: 16, color: Colors.grey[300]),
                            Container(width: 36, height: 36, color: Colors.grey[300]),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) => Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey[300],
            ),
          )),
        ),
      ],
    );
  }

  Widget _buildPopularCard(Food food) {
    final soldOut = _isUnavailable(food.status);
    final scheme = Theme.of(context).colorScheme;
    
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => Navigator.of(context).pushNamed('/food', arguments: food),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                      child: Container(
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          image: food.imageUrl != null && food.imageUrl!.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(buildImageUrl(food.imageUrl!)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: (food.imageUrl == null || food.imageUrl!.isEmpty)
                            ? Icon(Icons.image_not_supported, size: 40, color: scheme.onSurfaceVariant)
                            : null,
                      ),
                    ),
                    // Best Seller badge
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Best Seller',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    // Sold Out badge
                    if (soldOut)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Hết hàng',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    // Quick add button
                    if (!soldOut)
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: FloatingActionButton.small(
                          onPressed: () => _addToCart(food),
                          backgroundColor: scheme.primary,
                          foregroundColor: scheme.onPrimary,
                          child: const Icon(Icons.add),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Text(
                  food.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.black87),
                ),
              ),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '\$${food.price.toStringAsFixed(2)}',
                      style: TextStyle(color: scheme.primary, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    if (!soldOut)
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: ElevatedButton(
                          onPressed: () => _addToCart(food),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: scheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Icon(Icons.add, size: 18, color: scheme.onPrimary),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String? type, IconData icon) {
    final isSelected = _selectedType == type;
    final scheme = Theme.of(context).colorScheme;
    
    return FilterChip(
      selected: isSelected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      onSelected: (selected) {
        setState(() => _selectedType = type);
        _saveLastCategory();
        _scrollToHeader();
      },
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
      backgroundColor: Colors.white.withValues(alpha: 0.1),
      labelStyle: TextStyle(
        color: isSelected ? scheme.onPrimaryContainer : const Color.fromARGB(255, 0, 0, 0),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? scheme.primary : Colors.white.withValues(alpha: 0.3),
      ),
    );
  }



  String _typeDisplayName(String type) {
    switch (type) {
      case 'PIZZA':
        return 'Pizza';
      case 'APPETIZERS':
        return 'Appetizers';
      case 'SALADS':
        return 'Salads';
      case 'DRINKS':
        return 'Drinks';
      case 'PASTA_MAIN':
        return 'Pasta/Main';
      default:
        return 'Other';
    }
  }

  List<Widget> _buildFilteredFoodCards() {
    final List<Food> items = _selectedType == null
        ? _allFoods
        : _allFoods.where((f) {
            final raw = (f.type ?? '').trim().toUpperCase();
            final aliases = _typeAliases[_selectedType!] ?? [_selectedType!];
            return aliases.contains(raw);
          }).toList();
    if (items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(Icons.search_off, size: 48, color: Colors.white.withValues(alpha: 0.5)),
                const SizedBox(height: 16),
                Text(
                  'Không có món phù hợp',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 16),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() => _selectedType = null),
                  child: const Text('Xem tất cả', style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ];
    }



    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: GridView.builder(
          itemCount: items.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) => _buildGridCard(items[index]),
        ),
      ),
      const SizedBox(height: 16),
    ];
  }

  Widget _buildGridCard(Food food) {
    final soldOut = _isUnavailable(food.status);
    final scheme = Theme.of(context).colorScheme;
    
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).pushNamed('/food', arguments: food),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      image: food.imageUrl != null && food.imageUrl!.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(buildImageUrl(food.imageUrl!)),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: (food.imageUrl == null || food.imageUrl!.isEmpty)
                        ? Icon(Icons.image_not_supported, size: 36, color: scheme.onSurfaceVariant)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '\$${food.price.toStringAsFixed(2)}',
                          style: TextStyle(color: scheme.primary, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: ElevatedButton(
                            onPressed: soldOut ? null : () => _addToCart(food),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: soldOut ? Colors.grey : scheme.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Icon(
                              soldOut ? Icons.block : Icons.add,
                              size: 18,
                              color: soldOut ? Colors.grey[600] : scheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 