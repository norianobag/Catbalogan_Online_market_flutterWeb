import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'catbalogan_hub_layout.dart';
import 'landing_page.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('🚀 Starting Catbalogan Market App');
  print('🌐 Platform: Web');
  
  // Initialize Firebase with better error handling
  try {
    print('🔄 Initializing Firebase...');
    print('📋 Using config from firebase_options.dart');
    print('🔑 API Key starts with: ${DefaultFirebaseOptions.web.apiKey.substring(0, 10)}...');
    print('🏢 Project ID: ${DefaultFirebaseOptions.web.projectId}');
    
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 10));
    
    print('✅ Firebase initialized successfully');
    print('📊 Measurement ID: ${DefaultFirebaseOptions.web.measurementId}');
    
  } catch (e, stackTrace) {
    print('❌ Firebase initialization FAILED: $e');
    print('📋 Stack trace: $stackTrace');
    print('⚠️ App will continue in limited mode');
    
    // Try to initialize with minimal configuration as fallback
    try {
      print('🔄 Attempting fallback Firebase initialization...');
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "AIzaSyCw63Ukhyi47MlEfAru3KtQxKZP3Yk1x5E",
          appId: "1:953565878370:web:e6f0fdee84dcd0d78f593b",
          messagingSenderId: "953565878370",
          projectId: "catbaloganonlinemarket-7ce40",
          authDomain: "catbaloganonlinemarket-7ce40.firebaseapp.com",
          storageBucket: "catbaloganonlinemarket-7ce40.firebasestorage.app",
        ),
      );
      print('✅ Fallback Firebase initialization successful');
    } catch (e2) {
      print('❌ Fallback also failed: $e2');
      print('⚠️ Running completely without Firebase');
    }
  }
  
  runApp(const CatbaloganMarketApp());
}

class CatbaloganMarketApp extends StatefulWidget {
  const CatbaloganMarketApp({super.key});

  @override
  State<CatbaloganMarketApp> createState() => _CatbaloganMarketAppState();
}

class _CatbaloganMarketAppState extends State<CatbaloganMarketApp> {
  bool _isLoading = true;
  bool _isLoggedIn = false;
  String? _errorMessage;
  bool _firebaseInitialized = false;

  @override
  void initState() {
    super.initState();
    print('📱 App widget initialized');
    _initializeApp();
  }

  void _initializeApp() async {
    try {
      print('🔄 Starting app initialization...');
      
      // Check if Firebase is properly initialized
      if (Firebase.apps.isNotEmpty) {
        print('✅ Firebase app found: ${Firebase.apps[0].name}');
        _firebaseInitialized = true;
      } else {
        print('⚠️ No Firebase apps found');
        _firebaseInitialized = false;
      }
      
      // Simulate some loading time for the splash screen
      await Future.delayed(const Duration(seconds: 2));
      
      print('✅ App setup complete');
      
      setState(() {
        _isLoading = false;
      });
      
    } catch (e, stackTrace) {
      print('❌ Error in _initializeApp: $e');
      print('📋 Stack trace: $stackTrace');
      
      setState(() {
        _isLoading = false;
        _errorMessage = 'App initialization failed. Please try again.';
      });
    }
  }

  Widget _buildLoadingScreen() {
    print('🔄 Showing loading screen');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A5D1A),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1A5D1A).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.store,
                  color: Colors.white,
                  size: 50,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Catbalogan Business Hub',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _firebaseInitialized 
                  ? 'Setting up app...' 
                  : 'Initializing app services...',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 30),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A5D1A)),
              ),
              const SizedBox(height: 20),
              Text(
                'Loading...',
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              if (!_firebaseInitialized)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    'Running in limited mode',
                    style: TextStyle(
                      color: Colors.orange[700],
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    print('❌ Showing error screen: $_errorMessage');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.red[100],
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'App Initialization Error',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _errorMessage ?? 'Unknown error occurred',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  'Firebase Status: ${_firebaseInitialized ? '✅ Ready' : '❌ Failed'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: _firebaseInitialized ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: () {
                    print('🔄 Retrying app initialization...');
                    setState(() {
                      _isLoading = true;
                      _errorMessage = null;
                    });
                    _initializeApp();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A5D1A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 15,
                    ),
                  ),
                  child: const Text(
                    'Try Again',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    print('⚠️ Continuing without full initialization');
                    setState(() {
                      _isLoading = false;
                      _errorMessage = null;
                      _firebaseInitialized = false;
                    });
                  },
                  child: const Text(
                    'Continue Anyway (Offline Mode)',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainApp() {
    print('🏠 Building main app, logged in: $_isLoggedIn');
    print('🔧 Firebase status: ${_firebaseInitialized ? 'Ready' : 'Not available'}');
    
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Catbalogan Business Hub',
      theme: ThemeData(
        primaryColor: const Color(0xFF1A5D1A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A5D1A),
          primary: const Color(0xFF1A5D1A),
          secondary: const Color(0xFF2E8B2E),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: _isLoggedIn
          ? CatbaloganHubLayout(
              onAddToCart: (product) {
                print('🛒 Adding to cart: ${product.name}');
                
                // Check Firebase availability before trying to save
                if (_firebaseInitialized) {
                  print('✅ Firebase available - would save to Firestore');
                  // You can implement Firestore save here
                } else {
                  print('⚠️ Firebase not available - saving locally');
                  // Save to local storage instead
                }
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${product.name} added to cart!'),
                    duration: const Duration(seconds: 2),
                    backgroundColor: const Color(0xFF1A5D1A),
                  ),
                );
              },
              onLogout: _handleLogout, sellerName: '',
            )
          : LandingPage(
              onLoginSuccess: _handleLoginSuccess,
            ),
    );
  }

  void _handleLoginSuccess() {
    print('✅ Login successful, navigating to hub');
    setState(() {
      _isLoggedIn = true;
    });
  }

  void _handleLogout() {
    print('👋 Logging out');
    setState(() {
      _isLoggedIn = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    print('🔄 Rebuilding with: isLoading=$_isLoading, error=$_errorMessage');
    
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_errorMessage != null) {
      return _buildErrorScreen();
    }

    return _buildMainApp();
  }
}