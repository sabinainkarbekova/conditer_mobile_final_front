// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // 🔥 Для kIsWeb
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_stripe/flutter_stripe.dart' as stripe;

// Твои сервисы и модели
import '/services/api_service.dart';
import '/services/auth_service.dart';
import '/services/cart_service.dart';
import '/services/order_service.dart';
import '/services/payment_service.dart';
import '/services/address_service.dart';
import '/models/cake_model.dart';
import '/models/payment_card.dart';
import 'features/admin/presentation/screens/admin_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/address_provider.dart';

// Твои экраны
import 'features/splash/presentation/screens/splash_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/qrcode_screen.dart';
import 'features/home/presentation/screens/home_screen.dart';

import 'features/profile/presentation/screens/profile_screen.dart';
import 'features/profile/presentation/screens/payment_screen.dart';
import 'features/profile/presentation/screens/card_payment_screen.dart';
import 'features/profile/presentation/screens/add_delivery_address_screen.dart';
import 'features/profile/presentation/screens/select_pickup_point_screen.dart';
import 'screens/cart_screen.dart';
import 'features/box-design/presentation/screens/boxdesign_screen.dart';
import 'features/cake-constructor/presentation/screens/layer_selection.dart';
import 'screens/catalog_screen.dart';
import 'widgets/custom_bottom_nav.dart';
import 'bloc/catalog_bloc.dart';
import 'screens/checkout_screen.dart';
import 'screens/order_success_screen.dart';
import 'features/profile/location_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔥 Stripe init ТОЛЬКО на Android/iOS — на Web пропускаем
  if (!kIsWeb) {
    stripe.Stripe.publishableKey = 'pk_test_51T4mNK0iHFpfispHbVE3o2DGwFQqHPDHnLdk6xyMu4hs3oyMOZdQMh24a0HfDfMczogusgbKuRTJGeopPhfPrcZh00UwOd0CVn';
    stripe.Stripe.merchantIdentifier = 'merchant.com.conditer.app';
    stripe.Stripe.urlScheme = 'conditer';
  }

  final httpClient = http.Client();
  final apiService = ApiService(client: httpClient);
  final authService = AuthService();

  final prefs = await SharedPreferences.getInstance();
  final savedToken = prefs.getString('jwt_token') ?? '';
  if (kDebugMode) print('[🔐 main] Token: ${savedToken.isNotEmpty ? "loaded" : "none"}');

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => authService),
        ProxyProvider<AuthService, AddressService>(
          create: (_) => AddressService(authService, baseUrl: AuthService.baseUrl),
          update: (_, authService, __) => AddressService(authService, baseUrl: AuthService.baseUrl),
        ),
        ChangeNotifierProvider(
          create: (_) {
            final auth = AuthProvider();
            if (savedToken.isNotEmpty) auth.setToken(savedToken);
            return auth;
          },
        ),
        ChangeNotifierProvider(
          create: (context) {
            final cart = CartProvider(
              cartServiceFactory: (token) => CartService(token: token),
              getToken: () => context.read<AuthProvider>().token,
            );
            if (savedToken.isNotEmpty) cart.loadCart();
            return cart;
          },
        ),
        ChangeNotifierProvider(create: (_) => CakeModel()),
        ChangeNotifierProxyProvider<AddressService, AddressProvider>(
          create: (_) => AddressProvider(AddressService(authService, baseUrl: AuthService.baseUrl)),
          update: (_, addressService, __) => AddressProvider(addressService),
        ),
        // 🔥 ДОБАВЬ OrderProvider:
        ChangeNotifierProvider(
          create: (context) => OrderProvider(
            orderService: OrderService(),
            paymentService: PaymentService(),
            getToken: () => context.read<AuthProvider>().token,
          ),
        ),
        BlocProvider(
          create: (context) => CatalogBloc(apiService: apiService)..add(LoadProducts()),
        ),
      ],
      child: MyApp(apiService: apiService),
    ),
  );
}

class MyApp extends StatelessWidget {
  final ApiService apiService;
  const MyApp({super.key, required this.apiService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crumbl App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.pink,
        scaffoldBackgroundColor: const Color(0xFFF85A9C),
        useMaterial3: true,
        textTheme: const TextTheme(bodyMedium: TextStyle(fontFamily: 'Poppins')),
      ),
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/main': (context) => const MainAppScreen(),
        '/cart': (context) => const CartScreen(),
        '/admin': (context) => const AdminPanelScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/payment': (context) => const PaymentScreen(),
        '/catalog': (context) => const CatalogScreen(),
        '/boxdesign': (context) => const BoxDesignScreen(),
        '/qrcode': (context) => const QRCodeScreen(),
        '/location': (context) => const LocationScreen(),
        '/select-pickup-point': (context) => const SelectPickupPointScreen(),
        '/add-delivery-address': (context) => const AddDeliveryAddressScreen(),
        '/card_payment': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as PaymentCard?;
          if (args == null) {
            return const Scaffold(body: Center(child: Text('Error: Card data not provided')));
          }
          return CardPaymentScreen(card: args);
        },
        '/layer': (context) {
          final cakeModel = context.read<CakeModel>();
          return LayerSelectionScreen(cakeModel: cakeModel, apiService: apiService);
        },
        '/checkout': (context) => const CheckoutScreen(),
        '/order-success': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
          return OrderSuccessScreen(
            orderId: args?['orderId'] as String?,
            total: args?['total'] as double? ?? 0.0,
          );
        },
      },
    );
  }
}

class MainAppScreen extends StatefulWidget {
  const MainAppScreen({super.key});

  @override
  State<MainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen> {
  int _selectedIndex = 0;
  bool _isInitialized = false;

  void _onTabChange(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (index == 2) {
      context.read<CartProvider>().loadCart();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AddressProvider>(
      builder: (context, addressProvider, _) {
        if (!_isInitialized) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            addressProvider.loadAllAddresses();
            addressProvider.loadPickupPoints();
            _isInitialized = true;
          });
        }

        final List<Widget> screens = [
          const HomeScreen(),
          const CatalogScreen(),
          const CartScreen(),
          const ProfileScreen(),
        ];

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: screens,
          ),
          bottomNavigationBar: BottomNavBar(
            selectedIndex: _selectedIndex,
            onTabChange: _onTabChange,
          ),
        );
      },
    );
  }
}