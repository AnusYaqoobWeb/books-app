import 'package:flutter/material.dart';

/// App-wide static configuration: colors, text styles, storage keys,
/// Firestore collection names and user-facing strings.
class AppConfig {
  AppConfig._();

  // ---------------------------------------------------------------------------
  // Currency (PKR)
  // ---------------------------------------------------------------------------
  static const String currencySymbol = 'PKR ';
  static const String currencyLocale = 'en_PK';

  // ---------------------------------------------------------------------------
  // Pricing
  // ---------------------------------------------------------------------------
  static const double taxRate = 0.10; // 10%
  static const double deliveryFee = 50; // PKR 50
  static const double freeDeliveryThreshold = 500; // free above PKR 500

  // ---------------------------------------------------------------------------
  // Limits / pagination
  // ---------------------------------------------------------------------------
  static const int pageSize = 20;
  static const int homeSectionLimit = 10;
  static const int maxCartQuantity = 10;
  static const int minReviewLength = 10;
  static const int recentSearchLimit = 10;
  static const int maxWishlist = 200;

  // ---------------------------------------------------------------------------
  // Product feed
  // ---------------------------------------------------------------------------
  static const int feedPageSize = 12;
  static const int feedPrefetchThreshold = 4;

  // ---------------------------------------------------------------------------
  // Cloud Storage paths
  // ---------------------------------------------------------------------------
  static const String bookCoversPath = 'books/covers';
  static const String avatarsPath = 'avatars';

  // ---------------------------------------------------------------------------
  // SharedPreferences keys
  // ---------------------------------------------------------------------------
  static const String themeModeKey = 'theme_mode';
  static const String onboardingSeenKey = 'onboarding_seen';
  static const String recentSearchesKey = 'recent_searches';
  static const String notificationsEnabledKey = 'notifications_enabled';

  // ---------------------------------------------------------------------------
  // FCM topics / channels
  // ---------------------------------------------------------------------------
  static const String fcmOrderTopic = 'orders';
}

/// Theme colors — Indigo / Deep Blue with Amber accent.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF1A237E); // deep indigo
  static const Color primaryDark = Color(0xFF0F1550);
  static const Color primaryLight = Color(0xFF3D4C9E);
  static const Color accent = Color(0xFFFFC107); // amber
  static const Color accentDark = Color(0xFFFFA000);

  static const Color background = Color(0xFFF7F8FA); // light grey
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surface = Colors.white;
  static const Color surfaceDark = Color(0xFF1E1E1E);

  static const Color textPrimary = Color(0xFF1B1D24);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textOnDark = Colors.white;

  static const Color error = Color(0xFFD14343);
  static const Color success = Color(0xFF2E9E6B);
  static const Color warning = accent;

  static const Color outline = Color(0xFFE4E6EB);
  static const Color outlineDark = Color(0xFF2C2F37);

  // Order status colours
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusConfirmed = Color(0xFF3B82F6);
  static const Color statusShipped = Color(0xFF8B5CF6);
  static const Color statusDelivered = Color(0xFF2E9E6B);
  static const Color statusCancelled = Color(0xFFD14343);
}

/// Firestore collection names — treated as "API endpoints" for the app.
class Collections {
  Collections._();

  static const String users = 'users';
  static const String books = 'books';
  static const String reviews = 'reviews';
  static const String carts = 'carts';
  static const String orders = 'orders';
  static const String categories = 'categories';
  static const String notifications = 'notifications';
  static const String adminActions = 'adminActions';
  static const String authors = 'authors';
}

/// Route names used with the central [onGenerateRoute] table in app.dart.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String bookDetail = '/book';
  static const String addReview = '/add-review';
  static const String genreBooks = '/genre';
  static const String search = '/search';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orderSuccess = '/order-success';
  static const String myOrders = '/my-orders';
  static const String orderDetail = '/order-detail';
  static const String wishlist = '/wishlist';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String addresses = '/addresses';
  static const String payments = '/payments';
  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String aboutApp = '/about-app';
  static const String privacyPolicy = '/privacy-policy';
  static const String adminDashboard = '/admin';
  static const String adminBooks = '/admin/books';
  static const String addBook = '/admin/add-book';
  static const String adminOrders = '/admin/orders';
  static const String adminUsers = '/admin/users';
  static const String adminCategories = '/admin/categories';
  static const String adminAuthors = '/admin/authors';
  static const String addAuthor = '/admin/add-author';
  static const String authorBooks = '/author-books';
}

/// Order statuses used across the app.
class OrderStatus {
  OrderStatus._();

  static const String pending = 'pending';
  static const String confirmed = 'confirmed';
  static const String shipped = 'shipped';
  static const String delivered = 'delivered';
  static const String cancelled = 'cancelled';

  static const List<String> active = [pending, confirmed, shipped];
  static const List<String> past = [delivered, cancelled];
  static const List<String> all = [pending, confirmed, shipped, delivered, cancelled];

  static const Map<String, String> labels = {
    pending: 'Pending',
    confirmed: 'Confirmed',
    shipped: 'Shipped',
    delivered: 'Delivered',
    cancelled: 'Cancelled',
  };
}

/// Payment processing type stored on each order.
class PaymentType {
  PaymentType._();

  static const String card = 'card';
  static const String cod = 'cod';

  static const Map<String, String> labels = {
    card: 'Card',
    cod: 'Cash on Delivery',
  };
}

/// User-facing strings.
class AppStrings {
  AppStrings._();

  static const String appName = 'Book Store';

  // Auth
  static const String login = 'Sign In';
  static const String signup = 'Create Account';
  static const String logout = 'Sign Out';
  static const String loginSubtitle = 'Welcome back! Sign in to continue.';
  static const String signupSubtitle = 'Join Book Store and start your reading journey.';
  static const String emailLabel = 'Email';
  static const String passwordLabel = 'Password';
  static const String nameLabel = 'Full name';
  static const String phoneLabel = 'Phone number';
  static const String confirmPasswordLabel = 'Confirm password';
  static const String forgotPassword = 'Forgot password?';
  static const String continueWithGoogle = 'Continue with Google';
  static const String or = 'or';
  static const String alreadyHaveAccount = 'Already have an account? Sign in';
  static const String noAccount = "Don't have an account? Create one";
  static const String resetSent = 'If that email exists, a reset link has been sent to it.';

  // Home
  static const String discover = 'Discover';
  static const String newArrivals = 'New Arrivals';
  static const String bestSellers = 'Bestsellers';
  static const String browseByGenre = 'Browse by Genre';
  static const String popularAuthors = 'Popular Authors';
  static const String relatedBooks = 'Related Books';
  static const String viewAll = 'See All';
  static const String exploreAllBooks = 'Explore All Books';
  static const String all = 'All';
  static const String newArrivalsTab = 'New';
  static const String popular = 'Popular';
  static const String topReviewed = 'Top Reviewed';
  static const String youveReachedTheEnd = 'You\'ve reached the end';
  static const String noBooksAvailable = 'No books available yet.';
  static const String noBooksAvailableBody = 'Check back soon — new titles are added regularly.';
  static const String feedLoadError = 'Failed to load more books.';
  static const String feedRetry = 'Retry';

  // Book detail
  static const String addToCart = 'Add to Cart';
  static const String addToWishlist = 'Add to Wishlist';
  static const String readMore = 'Read more';
  static const String readLess = 'Read less';
  static const String inStock = 'In stock';
  static const String outOfStock = 'Out of stock';
  static const String reviews = 'Reviews';
  static const String writeReview = 'Write a Review';
  static const String editReview = 'Edit Your Review';
  static const String noReviews = 'No reviews yet. Be the first!';
  static const String quantity = 'Quantity';

  // Cart
  static const String cart = 'Cart';
  static const String emptyCartTitle = 'Your cart is empty';
  static const String emptyCartBody = 'Looks like you haven\'t added any books yet.';
  static const String browseBooks = 'Browse Books';
  static const String subtotal = 'Subtotal';
  static const String tax = 'Tax (10%)';
  static const String deliveryFee = 'Delivery Fee';
  static const String free = 'FREE';
  static const String total = 'Total';
  static const String proceedToCheckout = 'Proceed to Checkout';
  static const String remove = 'Remove';

  // Wishlist
  static const String wishlist = 'Wishlist';
  static const String emptyWishlistTitle = 'Your wishlist is empty';
  static const String emptyWishlistBody = 'Tap the heart on any book to save it here.';

  // Checkout
  static const String checkout = 'Checkout';
  static const String shippingAddress = 'Shipping Address';
  static const String paymentMethod = 'Payment Method';
  static const String orderSummary = 'Order Summary';
  static const String addNew = 'Add New';
  static const String placeOrder = 'Place Order';
  static const String placingOrder = 'Placing order…';
  static const String noAddresses = 'No saved addresses. Add one to continue.';
  static const String noPaymentMethods = 'No saved cards. Add one to continue.';
  static const String orderSuccessTitle = 'Order Placed!';
  static const String orderSuccessBody = 'Your order has been confirmed.';
  static const String trackOrder = 'Track Order';
  static const String continueShopping = 'Continue Shopping';

  // Orders
  static const String myOrders = 'My Orders';
  static const String activeOrders = 'Active';
  static const String pastOrders = 'Past';
  static const String emptyOrdersTitle = 'No orders yet';
  static const String emptyOrdersBody = 'Your orders will appear here once you place one.';
  static const String orderPlaced = 'Order Placed';
  static const String confirmed = 'Confirmed';
  static const String shipped = 'Shipped';
  static const String delivered = 'Delivered';
  static const String trackingId = 'Tracking ID';
  static const String track = 'Track';
  static const String cancelOrder = 'Cancel Order';
  static const String cancelOrderConfirm = 'Are you sure you want to cancel this order?';

  // Profile
  static const String profile = 'Profile';
  static const String myAddresses = 'My Addresses';
  static const String paymentMethods = 'Payment Methods';
  static const String editProfile = 'Edit Profile';
  static const String settings = 'Settings';
  static const String notifications = 'Notifications';
  static const String adminPanel = 'Admin Panel';
  static const String changePassword = 'Change Password';
  static const String deleteAccount = 'Delete Account';

  // Settings
  static const String darkMode = 'Dark Mode';
  static const String notifPrefs = 'Order notifications';
  static const String aboutApp = 'About App';
  static const String privacyPolicy = 'Privacy Policy';
  static const String version = 'Version 1.0.0';

  // Routes
  static const String aboutAppRoute = '/about-app';
  static const String privacyPolicyRoute = '/privacy-policy';

  // Misc
  static const String save = 'Save';
  static const String cancel = 'Cancel';
  static const String update = 'Update';
  static const String confirm = 'Confirm';
  static const String delete = 'Delete';
  static const String apply = 'Apply';
  static const String reset = 'Reset';
  static const String searchHint = 'Search by title, author or genre…';
  static const String noResultsTitle = 'No results found';
  static const String noResultsBody = 'Try a different search term or filter.';
  static const String retry = 'Retry';
  static const String somethingWentWrong = 'Something went wrong. Please try again.';
  static const String offline = 'You appear to be offline. Check your connection.';

  // Authors
  static const String authors = 'Authors';
  static const String manageAuthors = 'Manage Authors';
  static const String addAuthor = 'Add Author';
  static const String editAuthor = 'Edit Author';
  static const String authorName = 'Author Name';
  static const String authorBio = 'Bio (optional)';
  static const String markAsPopular = 'Mark as Popular';
  static const String booksByAuthor = 'Books by this author';
  static const String noBooksByAuthor = 'No books by this author yet.';
  static const String noAuthors = 'No authors yet';
  static const String deleteAuthorConfirm = 'Are you sure you want to delete this author?';
  static const String authorHasBooks = 'This author still has books. Remove or reassign them first.';
}