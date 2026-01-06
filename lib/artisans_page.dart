// ignore_for_file: deprecated_member_use

import 'package:catbalogan_online_market/models/product.dart';
import 'package:flutter/material.dart';
import 'about_page.dart';
import 'products_pages.dart';

// Professional color palette matching LandingPage and AboutPage
class AppColors {
  static const Color primaryColor = Color(0xFF1A5D1A);
  static const Color secondaryColor = Color(0xFF2E8B2E);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF212529);
  static const Color textSecondary = Color(0xFF6C757D);
  static const Color borderColor = Color(0xFFE9ECEF);
  static const Color successColor = Color(0xFF28A745);
  static const Color warningColor = Color(0xFFFFC107);
  static const Color infoColor = Color(0xFF17A2B8);
  static const Color quoteColor = Color.fromARGB(76, 26, 93, 26); // primaryColor with 0.3 opacity
}

class ArtisansPage extends StatefulWidget {
  const ArtisansPage({super.key});

  @override
  State<ArtisansPage> createState() => _ArtisansPageState();
}

class _ArtisansPageState extends State<ArtisansPage> {
  final ScrollController _scrollController = ScrollController();
  bool _isWeb = false;
  int _hoveredSection = -1;

  // Navigation items matching LandingPage and AboutPage
  final List<Map<String, dynamic>> _sections = [
    {'id': 'home', 'name': 'Home', 'icon': Icons.home_rounded},
    {'id': 'about', 'name': 'About', 'icon': Icons.info_rounded},
    {'id': 'products', 'name': 'Products', 'icon': Icons.shopping_bag_rounded},
    {'id': 'artisans', 'name': 'Artisans', 'icon': Icons.people_rounded},
    {'id': 'login', 'name': 'Login', 'icon': Icons.login_rounded},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isWeb = MediaQuery.of(context).size.width >= 768;
      setState(() {});
    });
  }

  void _navigateToSection(String sectionId) {
    switch (sectionId) {
      case 'home':
        Navigator.pop(context);
        break;
      case 'about':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const AboutPage(),
          ),
        );
        break;
      case 'products':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ProductsPage(onAddToCart: (Product product) async { return; }, sellerName: '',),
          ),
        );
        break;
      case 'login':
        // Handle login navigation
        break;
    }
  }

  Widget _buildWebHeader() {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Logo
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primaryColor, AppColors.secondaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryColor.withOpacity(0.3),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.store_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Catbalogan',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      'Online Market',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Navigation
          Row(
            children: _sections.where((s) => s['id'] != 'login').map((section) {
              return Container(
                margin: const EdgeInsets.only(left: 32),
                child: MouseRegion(
                  onEnter: (_) => setState(() => _hoveredSection = _sections.indexOf(section)),
                  onExit: (_) => setState(() => _hoveredSection = -1),
                  child: InkWell(
                    onTap: () => _navigateToSection(section['id']),
                    hoverColor: Colors.transparent,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          section['name'] as String,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: section['id'] == 'artisans'
                                ? AppColors.primaryColor
                                : _hoveredSection == _sections.indexOf(section)
                                    ? AppColors.primaryColor
                                    : AppColors.textSecondary,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 24,
                          height: 2,
                          decoration: BoxDecoration(
                            color: section['id'] == 'artisans' || _hoveredSection == _sections.indexOf(section)
                                ? AppColors.primaryColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          
          // Login Button
          Container(
            margin: const EdgeInsets.only(left: 32),
            child: ElevatedButton(
              onPressed: () => _navigateToSection('login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
                shadowColor: Colors.transparent,
              ),
              child: const Text(
                'Login',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebLayout(Size size) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          children: [
            // Professional Header
            _buildWebHeader(),
            
            // Hero Section
            _buildHeroSection(size),
            
            // Featured Artisans Grid
            _buildFeaturedArtisansSection(size),
            
            // Artisan Categories
            _buildCategoriesSection(size),
            
            // Success Stories
            _buildSuccessStoriesSection(size),
            
            // Become an Artisan
            _buildJoinSection(size),
            
            // Benefits
            _buildBenefitsSection(size),
            
            // CTA Section
            _buildCTASection(size),
            
            // Footer
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection(Size size) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.1,
        vertical: 100,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primaryColor.withOpacity(0.03),
            AppColors.backgroundColor,
          ],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primaryColor.withOpacity(0.2),
              ),
            ),
            child: Text(
              'MEET OUR PARTNERS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryColor,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Professional Artisans &\nLocal Business Partners',
            style: TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.1,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 800,
            child: Text(
              'We partner with skilled artisans and established local businesses across Samar. '
              'Each partner brings unique expertise, traditional knowledge, and professional '
              'craftsmanship to create exceptional products.',
              style: TextStyle(
                fontSize: 18,
                color: AppColors.textSecondary,
                height: 1.7,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 48),
          Container(
            width: 600,
            height: 400,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=800&h=600&fit=crop',
                ),
                fit: BoxFit.cover,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryColor.withOpacity(0.2),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedArtisansSection(Size size) {
    final List<Map<String, dynamic>> artisans = [
      {
        'name': 'Maria Santos',
        'title': 'Master Artisan',
        'business': 'Santos Handicrafts',
        'specialty': 'Basket Weaving & Traditional Crafts',
        'location': 'Catbalogan City',
        'experience': '25+ years',
        'image': 'https://randomuser.me/api/portraits/women/44.jpg',
      },
      {
        'name': 'Juan Dela Cruz',
        'title': 'Woodworking Specialist',
        'business': 'Cruz Woodcrafts',
        'specialty': 'Traditional Wood Carving',
        'location': 'Basey, Samar',
        'experience': '18+ years',
        'image': 'https://randomuser.me/api/portraits/men/32.jpg',
      },
      {
        'name': 'Ana Reyes',
        'title': 'Textile Expert',
        'business': 'Reyes Weaving Studio',
        'specialty': 'Handloom Weaving',
        'location': 'Calbayog City',
        'experience': '15+ years',
        'image': 'https://randomuser.me/api/portraits/women/68.jpg',
      },
      {
        'name': 'Pedro Garcia',
        'title': 'Ceramics Master',
        'business': 'Garcia Pottery',
        'specialty': 'Traditional Pottery',
        'location': 'Gandara, Samar',
        'experience': '22+ years',
        'image': 'https://randomuser.me/api/portraits/men/65.jpg',
      },
      {
        'name': 'Lourdes Lim',
        'title': 'Food Artisan',
        'business': 'Lim\'s Kitchen',
        'specialty': 'Traditional Samar Cuisine',
        'location': 'Catbalogan City',
        'experience': '12+ years',
        'image': 'https://randomuser.me/api/portraits/women/33.jpg',
      },
      {
        'name': 'Carlos Tan',
        'title': 'Metal Craftsman',
        'business': 'Tan Metalworks',
        'specialty': 'Traditional Blacksmithing',
        'location': 'Daram, Samar',
        'experience': '20+ years',
        'image': 'https://randomuser.me/api/portraits/men/22.jpg',
      },
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.1,
        vertical: 80,
      ),
      color: AppColors.surfaceColor,
      child: Column(
        children: [
          const Text(
            'Featured Business Partners',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Skilled professionals driving local economic growth',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 60),
          Wrap(
            spacing: 30,
            runSpacing: 30,
            children: artisans.map((artisan) {
              return Container(
                width: 350,
                child: MouseRegion(
                  onEnter: (_) => setState(() {
                    artisan['hovered'] = true;
                  }),
                  onExit: (_) => setState(() {
                    artisan['hovered'] = false;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: (artisan['hovered'] ?? false)
                            ? AppColors.primaryColor.withOpacity(0.3)
                            : AppColors.borderColor,
                        width: 1.5,
                      ),
                      boxShadow: (artisan['hovered'] ?? false)
                          ? [
                              BoxShadow(
                                color: AppColors.primaryColor.withOpacity(0.1),
                                blurRadius: 40,
                                offset: const Offset(0, 10),
                              ),
                            ]
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 20,
                                offset: const Offset(0, 5),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 200,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                            image: DecorationImage(
                              image: NetworkImage(artisan['image'] as String),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          artisan['name'] as String,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          artisan['title'] as String,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: AppColors.primaryColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.successColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      artisan['experience'] as String,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.successColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                artisan['business'] as String,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                artisan['specialty'] as String,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on_rounded,
                                    size: 16,
                                    color: AppColors.primaryColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    artisan['location'] as String,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary,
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
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesSection(Size size) {
    final List<Map<String, dynamic>> categories = [
      {
        'title': 'Handicrafts',
        'count': '85+ Artisans',
        'icon': Icons.brush_rounded,
        'color': AppColors.primaryColor,
      },
      {
        'title': 'Textiles',
        'count': '45+ Weavers',
        'icon': Icons.style_rounded,
        'color': AppColors.secondaryColor,
      },
      {
        'title': 'Food Products',
        'count': '60+ Producers',
        'icon': Icons.restaurant_rounded,
        'color': AppColors.warningColor,
      },
      {
        'title': 'Woodcraft',
        'count': '35+ Craftsmen',
        'icon': Icons.forest_rounded,
        'color': Color(0xFF8B4513),
      },
      {
        'title': 'Metalwork',
        'count': '25+ Artisans',
        'icon': Icons.build_rounded,
        'color': AppColors.infoColor,
      },
      {
        'title': 'Ceramics',
        'count': '30+ Potters',
        'icon': Icons.palette_rounded,
        'color': Color(0xFF9C27B0),
      },
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.1,
        vertical: 80,
      ),
      color: AppColors.backgroundColor,
      child: Column(
        children: [
          const Text(
            'Artisan Categories',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Professional skills and traditional crafts',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 60),
          Wrap(
            spacing: 30,
            runSpacing: 30,
            children: categories.map((category) {
              return Container(
                width: 250,
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.borderColor,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: (category['color'] as Color).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          category['icon'] as IconData,
                          color: category['color'] as Color,
                          size: 40,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        category['title'] as String,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        category['count'] as String,
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      )
    );
  }

  Widget _buildSuccessStoriesSection(Size size) {
    final List<Map<String, dynamic>> stories = [
      {
        'name': 'Maria Santos',
        'business': 'Santos Handicrafts',
        'achievement': 'Increased sales by 300%',
        'story': 'The platform helped me transform my small home workshop into a thriving business with national reach.',
        'year': '2023 Success Story',
      },
      {
        'name': 'Juan Dela Cruz',
        'business': 'Cruz Woodcrafts',
        'achievement': 'Hired 5 additional craftsmen',
        'story': 'I went from struggling to find local buyers to shipping orders across the country every week.',
        'year': '2023 Success Story',
      },
      {
        'name': 'Ana Reyes',
        'business': 'Reyes Weaving Studio',
        'achievement': 'Preserved traditional techniques',
        'story': 'Not only did my business grow, but I was able to train the next generation in our weaving traditions.',
        'year': '2023 Success Story',
      },
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.1,
        vertical: 80,
      ),
      color: AppColors.surfaceColor,
      child: Column(
        children: [
          const Text(
            'Success Stories',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Real impact on local businesses',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 60),
          Row(
            children: stories.map((story) {
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.borderColor,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.format_quote_rounded,
                          color: AppColors.quoteColor,
                          size: 40,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          '"${story['story']}"',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                            height: 1.7,
                            fontWeight: FontWeight.w400,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.primaryColor.withOpacity(0.1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.borderColor,
                                    width: 2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      story['name'] as String,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      story['business'] as String,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            story['achievement'] as String,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.successColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinSection(Size size) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.1,
        vertical: 80,
      ),
      color: AppColors.backgroundColor,
      child: Column(
        children: [
          const Text(
            'Join Our Professional Network',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Grow your business with our platform',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 60),
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryColor.withOpacity(0.1),
                  AppColors.secondaryColor.withOpacity(0.1),
                ],
              ),
              border: Border.all(
                color: AppColors.primaryColor.withOpacity(0.2),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.handshake_rounded,
                          color: AppColors.primaryColor,
                          size: 40,
                        ),
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        'Why Partner With Us?',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'We provide professional tools and market access to help local businesses thrive. '
                        'Join our network of successful Samar entrepreneurs.',
                        style: TextStyle(
                          fontSize: 18,
                          color: AppColors.textSecondary,
                          height: 1.7,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 40),
                      SizedBox(
                        width: 250,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 4,
                          ),
                          child: const Text(
                            'Apply Now',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: size.width * 0.05),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Requirements:',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildRequirement('Registered local business in Samar'),
                      _buildRequirement('Quality products meeting standards'),
                      _buildRequirement('Professional business practices'),
                      _buildRequirement('Commitment to sustainability'),
                      _buildRequirement('Digital presence (we can help!)'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequirement(String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: AppColors.successColor,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      )
    );
  }

  Widget _buildBenefitsSection(Size size) {
    final List<Map<String, dynamic>> benefits = [
      {
        'title': 'Market Access',
        'description': 'Reach customers nationwide through our professional platform',
        'icon': Icons.public_rounded,
        'metric': '+200%',
      },
      {
        'title': 'Business Tools',
        'description': 'Professional dashboard, analytics, and sales management',
        'icon': Icons.analytics_rounded,
        'metric': '24/7 Access',
      },
      {
        'title': 'Fair Revenue',
        'description': 'Competitive commission rates and transparent pricing',
        'icon': Icons.attach_money_rounded,
        'metric': '85% to You',
      },
      {
        'title': 'Community Support',
        'description': 'Network with successful local businesses and mentors',
        'icon': Icons.people_alt_rounded,
        'metric': '500+ Partners',
      },
      {
        'title': 'Training & Growth',
        'description': 'Regular workshops and business development programs',
        'icon': Icons.school_rounded,
        'metric': 'Monthly',
      },
      {
        'title': 'Logistics Support',
        'description': 'Streamlined shipping and order fulfillment',
        'icon': Icons.local_shipping_rounded,
        'metric': 'Nationwide',
      },
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.1,
        vertical: 80,
      ),
      color: AppColors.surfaceColor,
      child: Column(
        children: [
          const Text(
            'Partner Benefits',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Everything you need to grow professionally',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 60),
          Wrap(
            spacing: 30,
            runSpacing: 30,
            children: benefits.map((benefit) {
              return Container(
                width: 350,
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.borderColor,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              benefit['icon'] as IconData,
                              color: AppColors.primaryColor,
                              size: 30,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              benefit['metric'] as String,
                              style: TextStyle(
                                fontSize: 16,
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        benefit['title'] as String,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        benefit['description'] as String,
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textSecondary,
                          height: 1.6,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      )
    );
  }

  Widget _buildCTASection(Size size) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.1,
        vertical: 100,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryColor,
            AppColors.secondaryColor,
          ],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'GROW WITH US',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Ready to Take Your Business\nto the Next Level?',
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.1,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 600,
            child: Text(
              'Join hundreds of successful Samar businesses already growing through our professional platform.',
              style: TextStyle(
                fontSize: 18,
                color: Colors.white70,
                height: 1.6,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 48),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 200,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                  ),
                  child: const Text(
                    'Apply Now',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              SizedBox(
                width: 200,
                height: 56,
                child: OutlinedButton(
                  onPressed: () => _navigateToSection('products'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(
                      color: Colors.white,
                      width: 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'View Products',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
      color: AppColors.textPrimary,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Company Info
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primaryColor, AppColors.secondaryColor],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.store_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catbalogan',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Online Market',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 300,
                    child: Text(
                      'Empowering local businesses in Samar through technology and innovation.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                        height: 1.6,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),

              // Quick Links
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quick Links',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ..._sections.where((s) => s['id'] != 'login').map((section) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => _navigateToSection(section['id']),
                        hoverColor: Colors.transparent,
                        child: Text(
                          section['name'] as String,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),

              // Contact Info
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Partner Support',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(Icons.email_rounded, size: 16, color: Colors.white70),
                      const SizedBox(width: 12),
                      Text(
                        'partners@catbaloganmarket.com',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.phone_rounded, size: 16, color: Colors.white70),
                      const SizedBox(width: 12),
                      Text(
                        '+63 987 654 3210',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: 16, color: Colors.white70),
                      const SizedBox(width: 12),
                      Text(
                        'Catbalogan City, Samar',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 60),
          const Divider(color: Colors.white12),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '© 2024 Catbalogan Online Market. All rights reserved.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Row(
                children: [
                  Text(
                    'Partner Agreement',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Container(
                    width: 4,
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    'Terms of Service',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout() {
    // Mobile layout - keeping it simple but matching the professional style
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceColor,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.arrow_back_rounded,
              color: AppColors.primaryColor,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Artisan Partners',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Simplified mobile content sections would go here
            Container(
              padding: const EdgeInsets.all(24),
              child: const Text(
                'Professional artisan partners content for mobile...',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    _isWeb = size.width >= 768;
    
    return _isWeb ? _buildWebLayout(size) : _buildMobileLayout();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}