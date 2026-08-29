import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_theme.dart';
import 'config/constants.dart';
import 'models/author.dart';
import 'models/book.dart';
import 'models/review.dart';
import 'providers/auth_provider.dart';
import 'providers/book_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/product_feed_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/admin/add_book_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/admin_users_screen.dart';
import 'screens/admin/book_management_screen.dart';
import 'screens/admin/manage_authors_screen.dart';
import 'screens/admin/manage_categories_screen.dart';
import 'screens/admin/order_management_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/onboarding_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/cart/cart_screen.dart';
import 'screens/cart/checkout_screen.dart';
import 'screens/cart/order_success_screen.dart';
import 'screens/detail/add_review_screen.dart';
import 'screens/detail/author_books_screen.dart';
import 'screens/detail/book_detail_screen.dart';
import 'screens/home/genre_books_screen.dart';
import 'screens/main_shell.dart';
import 'screens/orders/my_orders_screen.dart';
import 'screens/orders/order_detail_screen.dart';
import 'screens/profile/address_management_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/profile/notifications_screen.dart';
import 'screens/profile/payment_methods_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/settings_screen.dart';
import 'screens/profile/about_app_screen.dart';
import 'screens/profile/privacy_policy_screen.dart';
import 'screens/search/search_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/wishlist/wishlist_screen.dart';
import 'services/auth_service.dart';
import 'services/cloudinary_service.dart';
import 'services/firestore_service.dart';
import 'services/notification_service.dart';

/// Root widget: wires up all providers and the global route table.
class BookstoreApp extends StatefulWidget {
  const BookstoreApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  State<BookstoreApp> createState() => _BookstoreAppState();
}

class _BookstoreAppState extends State<BookstoreApp> {
  late final FirestoreService _firestore;
  late final AuthService _authService;
  late final NotificationService _notifications;

  /// Always starts at the splash screen, which routes to onboarding/home.
  late final String _initialRoute;

  @override
  void initState() {
    super.initState();
    _firestore = FirestoreService();
    _authService = AuthService();
    _notifications = NotificationService(firestore: _firestore);

    // Always start with the splash screen; it decides where to route next so
    // the original onboarding behaviour is preserved.
    _initialRoute = AppRoutes.splash;
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<FirestoreService>.value(value: _firestore),
        Provider<AuthService>.value(value: _authService),
        Provider<NotificationService>.value(value: _notifications),
        Provider<CloudinaryService>.value(value: CloudinaryService()),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            authService: _authService,
            firestore: _firestore,
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ThemeProvider>(
          create: (_) => ThemeProvider(
            prefs: widget.prefs,
            notifications: _notifications,
          ),
          update: (_, auth, theme) {
            theme?.setUserId(auth.firebaseUser?.uid);
            return theme!;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, CartProvider>(
          create: (_) => CartProvider(firestore: _firestore),
          update: (_, auth, cart) {
            cart?.attachUser(auth.firebaseUser?.uid);
            return cart!;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, OrderProvider>(
          create: (_) => OrderProvider(firestore: _firestore),
          update: (_, auth, orders) {
            orders?.attachUser(auth.firebaseUser?.uid);
            return orders!;
          },
        ),
        ChangeNotifierProvider<BookProvider>(
          create: (_) => BookProvider(firestore: _firestore),
        ),
        ChangeNotifierProvider<ProductFeedProvider>(
          create: (_) => ProductFeedProvider(firestore: _firestore),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: theme.themeMode,
          navigatorKey: NotificationService.navigatorKey,
          scaffoldMessengerKey: NotificationService.messengerKey,
          initialRoute: _initialRoute,
          onGenerateRoute: _routes,
        ),
      ),
    );
  }
}

/// Central named-route table.
Route<dynamic>? _routes(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.onboarding:
      return _page(const OnboardingScreen(), settings);
    case AppRoutes.splash:
      return _page(const SplashScreen(), settings);
    case AppRoutes.login:
      return _page(const LoginScreen(), settings);
    case AppRoutes.register:
      return _page(const RegisterScreen(), settings);
    case AppRoutes.forgotPassword:
      return _page(const ForgotPasswordScreen(), settings);
    case AppRoutes.home:
      return _page(const MainShell(), settings);
    case AppRoutes.bookDetail:
      return _page(BookDetailScreen(bookId: settings.arguments as String), settings);
    case AppRoutes.addReview:
      final args = settings.arguments as Map<String, dynamic>;
      return _page(
        AddReviewScreen(
          bookId: args['bookId'] as String,
          existing: args['existing'] as Review?,
        ),
        settings,
      );
    case AppRoutes.genreBooks:
      return _page(GenreBooksScreen(genre: settings.arguments as String), settings);
    case AppRoutes.search:
      return _page(const SearchScreen(), settings);
    case AppRoutes.cart:
      return _page(const CartScreen(), settings);
    case AppRoutes.checkout:
      return _page(const CheckoutScreen(), settings);
    case AppRoutes.orderSuccess:
      return _page(
        OrderSuccessScreen(orderId: settings.arguments as String),
        settings,
      );
    case AppRoutes.myOrders:
      return _page(const MyOrdersScreen(), settings);
    case AppRoutes.orderDetail:
      return _page(
        OrderDetailScreen(orderId: settings.arguments as String),
        settings,
      );
    case AppRoutes.wishlist:
      return _page(const WishlistScreen(), settings);
    case AppRoutes.profile:
      return _page(const ProfileScreen(), settings);
    case AppRoutes.editProfile:
      return _page(const EditProfileScreen(), settings);
    case AppRoutes.addresses:
      return _page(const AddressManagementScreen(), settings);
    case AppRoutes.payments:
      return _page(const PaymentMethodsScreen(), settings);
    case AppRoutes.settings:
      return _page(const SettingsScreen(), settings);
    case AppRoutes.notifications:
      return _page(const NotificationsScreen(), settings);
    case AppRoutes.aboutApp:
      return _page(const AboutAppScreen(), settings);
    case AppRoutes.privacyPolicy:
      return _page(const PrivacyPolicyScreen(), settings);
    case AppRoutes.adminDashboard:
      return _page(const AdminDashboardScreen(), settings);
    case AppRoutes.adminBooks:
      return _page(const BookManagementScreen(), settings);
    case AppRoutes.addBook:
      return _page(
        AddBookScreen(existing: settings.arguments as Book?),
        settings,
      );
    case AppRoutes.adminOrders:
      final args = settings.arguments as Map<String, dynamic>?;
      return _page(
        OrderManagementScreen(
          userId: args?['userId'] as String?,
          userName: args?['userName'] as String?,
        ),
        settings,
      );
    case AppRoutes.adminUsers:
      return _page(const AdminUsersScreen(), settings);
    case AppRoutes.adminCategories:
      return _page(const ManageCategoriesScreen(), settings);
    case AppRoutes.adminAuthors:
      return _page(const ManageAuthorsScreen(), settings);
    case AppRoutes.addAuthor:
      return _page(
        AddEditAuthorScreen(existing: settings.arguments as Author?),
        settings,
      );
    case AppRoutes.authorBooks:
      final args = settings.arguments as Map<String, dynamic>;
      return _page(
        AuthorBooksScreen(
          authorId: args['authorId'] as String,
          authorName: args['authorName'] as String,
          authorImageUrl: args['authorImageUrl'] as String?,
          authorBio: args['authorBio'] as String?,
        ),
        settings,
      );
    default:
      return null;
  }
}

MaterialPageRoute<dynamic> _page(Widget widget, RouteSettings settings) {
  return MaterialPageRoute(builder: (_) => widget, settings: settings);
}