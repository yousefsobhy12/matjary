/// Renders the README screenshots from the real app with sample data.
///
/// Skipped in a normal test run. Regenerate with:
///
///     flutter test test/screenshots/generate_screenshots_test.dart \
///       --update-goldens --dart-define=GENERATE_SCREENSHOTS=true
///
/// The images land in `docs/screenshots/`. They are rendered headless at
/// 390x844 with the bundled fonts and the public demo product images, so
/// they show the real layout, type, and photography without an emulator.
/// Regeneration therefore needs network access to the public Storage
/// bucket and OpenStreetMap tiles. The shots are not a substitute for
/// looking at the app on a device.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_cart_repository.dart';
import '../helpers/fake_catalog_repository.dart';
import '../helpers/fake_checkout_repository.dart';
import '../helpers/fake_current_location_service.dart';
import '../helpers/fake_orders_repository.dart';
import '../helpers/fake_payment_gateway.dart';
import '../helpers/fake_preferences_repository.dart';
import '../helpers/fake_product_repository.dart';
import '../helpers/fake_wishlist_repository.dart';

const _generate = bool.fromEnvironment('GENERATE_SCREENSHOTS');

const _storageBase =
    'https://knwazdwjqpeuzwdzzkhi.supabase.co/storage/v1/object/public/'
    'product-images';

String _image(String path) => '$_storageBase/$path';

final _categories = <CatalogCategory>[
  CatalogCategory(
    id: 'cat-electronics',
    slug: 'electronics',
    nameAr: 'إلكترونيات',
    nameEn: 'Electronics',
    sortOrder: 1,
    imageUrl: _image('categories/electronics.webp'),
  ),
  CatalogCategory(
    id: 'cat-fashion',
    slug: 'fashion',
    nameAr: 'أزياء',
    nameEn: 'Fashion',
    sortOrder: 2,
    imageUrl: _image('categories/fashion.webp'),
  ),
  CatalogCategory(
    id: 'cat-home',
    slug: 'home-goods',
    nameAr: 'مستلزمات المنزل',
    nameEn: 'Home Goods',
    sortOrder: 3,
    imageUrl: _image('categories/home-goods.webp'),
  ),
  CatalogCategory(
    id: 'cat-beauty',
    slug: 'beauty-personal-care',
    nameAr: 'الجمال والعناية',
    nameEn: 'Beauty & Personal Care',
    sortOrder: 4,
    imageUrl: _image('categories/beauty-personal-care.webp'),
  ),
  CatalogCategory(
    id: 'cat-sports',
    slug: 'sports',
    nameAr: 'رياضة',
    nameEn: 'Sports',
    sortOrder: 5,
    imageUrl: _image('categories/sports.webp'),
  ),
  CatalogCategory(
    id: 'cat-groceries',
    slug: 'groceries',
    nameAr: 'بقالة ومأكولات',
    nameEn: 'Groceries & Pantry',
    sortOrder: 6,
    imageUrl: _image('categories/groceries.webp'),
  ),
  CatalogCategory(
    id: 'cat-accessories',
    slug: 'accessories',
    nameAr: 'إكسسوارات وساعات',
    nameEn: 'Accessories & Watches',
    sortOrder: 7,
    imageUrl: _image('categories/accessories.webp'),
  ),
];

ProductSummary _product({
  required String id,
  required String categoryId,
  required String slug,
  required String nameAr,
  required String nameEn,
  required double price,
  required int stock,
  required double rating,
  required int ratingCount,
  double? compareAtPrice,
  bool isFeatured = false,
  int createdDay = 1,
}) {
  return ProductSummary(
    id: id,
    categoryId: categoryId,
    slug: slug,
    nameAr: nameAr,
    nameEn: nameEn,
    price: price,
    compareAtPrice: compareAtPrice,
    stock: stock,
    rating: rating,
    ratingCount: ratingCount,
    isFeatured: isFeatured,
    imageUrl: _image('products/$slug/1.webp'),
    createdAt: DateTime(2026, 12, createdDay),
  );
}

final ProductSummary _iphone = _product(
  id: 'prod-iphone',
  categoryId: 'cat-electronics',
  slug: 'iphone-13-pro',
  nameAr: 'آيفون 13 برو',
  nameEn: 'iPhone 13 Pro',
  price: 55000,
  compareAtPrice: 60000,
  stock: 18,
  rating: 4.8,
  ratingCount: 342,
  isFeatured: true,
  createdDay: 12,
);
final ProductSummary _macbook = _product(
  id: 'prod-macbook',
  categoryId: 'cat-electronics',
  slug: 'apple-macbook-pro-14-inch-space-grey',
  nameAr: 'ماك بوك برو 14 بوصة',
  nameEn: 'Apple MacBook Pro 14-inch',
  price: 95000,
  compareAtPrice: 105000,
  stock: 9,
  rating: 4.9,
  ratingCount: 187,
  isFeatured: true,
  createdDay: 11,
);
final ProductSummary _airpods = _product(
  id: 'prod-airpods',
  categoryId: 'cat-electronics',
  slug: 'apple-airpods',
  nameAr: 'سماعات أبل إيربودز',
  nameEn: 'Apple AirPods',
  price: 6500,
  stock: 58,
  rating: 4.6,
  ratingCount: 429,
  isFeatured: true,
  createdDay: 14,
);
final ProductSummary _shirt = _product(
  id: 'prod-shirt',
  categoryId: 'cat-fashion',
  slug: 'man-plaid-shirt',
  nameAr: 'قميص رجالي كاروهات',
  nameEn: 'Men Plaid Shirt',
  price: 850,
  compareAtPrice: 1100,
  stock: 28,
  rating: 4.4,
  ratingCount: 132,
  isFeatured: true,
  createdDay: 10,
);
final ProductSummary _sofa = _product(
  id: 'prod-sofa',
  categoryId: 'cat-home',
  slug: 'annibale-colombo-sofa',
  nameAr: 'كنبة أنيبالي كولومبو',
  nameEn: 'Annibale Colombo Sofa',
  price: 75000,
  compareAtPrice: 89000,
  stock: 6,
  rating: 4.8,
  ratingCount: 41,
  isFeatured: true,
  createdDay: 9,
);
final ProductSummary _blender = _product(
  id: 'prod-blender',
  categoryId: 'cat-home',
  slug: 'boxed-blender',
  nameAr: 'خلاط كهربائي',
  nameEn: 'Boxed Blender',
  price: 2200,
  compareAtPrice: 2800,
  stock: 38,
  rating: 4.6,
  ratingCount: 203,
  isFeatured: true,
  createdDay: 13,
);
final ProductSummary _perfume = _product(
  id: 'prod-perfume',
  categoryId: 'cat-beauty',
  slug: 'calvin-klein-ck-one',
  nameAr: 'عطر كالفن كلاين سي كي ون',
  nameEn: 'Calvin Klein CK One',
  price: 3300,
  stock: 28,
  rating: 4.7,
  ratingCount: 264,
  isFeatured: true,
  createdDay: 15,
);
final ProductSummary _jordan = _product(
  id: 'prod-jordan',
  categoryId: 'cat-sports',
  slug: 'nike-air-jordan-1-red-and-black',
  nameAr: 'حذاء نايكي إير جوردان 1',
  nameEn: 'Nike Air Jordan 1',
  price: 7500,
  compareAtPrice: 9000,
  stock: 28,
  rating: 4.8,
  ratingCount: 356,
  isFeatured: true,
  createdDay: 16,
);
final ProductSummary _protein = _product(
  id: 'prod-protein',
  categoryId: 'cat-groceries',
  slug: 'protein-powder',
  nameAr: 'بودرة بروتين',
  nameEn: 'Protein Powder',
  price: 1500,
  stock: 36,
  rating: 4.5,
  ratingCount: 167,
  isFeatured: true,
  createdDay: 8,
);
final ProductSummary _sunglasses = _product(
  id: 'prod-sunglasses',
  categoryId: 'cat-accessories',
  slug: 'classic-sun-glasses',
  nameAr: 'نظارة شمس كلاسيك',
  nameEn: 'Classic Sunglasses',
  price: 1000,
  compareAtPrice: 1250,
  stock: 39,
  rating: 4.4,
  ratingCount: 101,
  createdDay: 17,
);
final ProductSummary _handbag = _product(
  id: 'prod-handbag',
  categoryId: 'cat-fashion',
  slug: 'women-handbag-black',
  nameAr: 'شنطة يد نسائية سوداء',
  nameEn: 'Black Women Handbag',
  price: 1800,
  compareAtPrice: 2300,
  stock: 26,
  rating: 4.7,
  ratingCount: 118,
  createdDay: 15,
);
final ProductSummary _watch = _product(
  id: 'prod-watch',
  categoryId: 'cat-accessories',
  slug: 'brown-leather-belt-watch',
  nameAr: 'ساعة بحزام جلد بني',
  nameEn: 'Brown Leather Belt Watch',
  price: 3000,
  compareAtPrice: 3800,
  stock: 23,
  rating: 4.5,
  ratingCount: 79,
  createdDay: 14,
);

final _products = <ProductSummary>[
  _iphone,
  _macbook,
  _airpods,
  _shirt,
  _sofa,
  _blender,
  _perfume,
  _jordan,
  _protein,
  _sunglasses,
  _handbag,
  _watch,
];

final _shirtDetails = ProductDetails(
  id: _shirt.id,
  categoryId: _shirt.categoryId,
  slug: _shirt.slug,
  nameAr: _shirt.nameAr,
  nameEn: _shirt.nameEn,
  descriptionAr:
      'قميص كاروهات كاجوال بقصّة مريحة للبس اليومي وعطلة نهاية الأسبوع.',
  descriptionEn: 'Casual plaid shirt with a comfortable fit for everyday and weekend wear.',
  price: _shirt.price,
  compareAtPrice: _shirt.compareAtPrice,
  stock: _shirt.stock,
  rating: _shirt.rating,
  ratingCount: _shirt.ratingCount,
  isFeatured: true,
  categoryNameAr: 'أزياء',
  categoryNameEn: 'Fashion',
  imageUrls: [
    _image('products/man-plaid-shirt/1.webp'),
    _image('products/man-plaid-shirt/2.webp'),
    _image('products/man-plaid-shirt/3.webp'),
  ],
  variants: const [
    ProductVariant(
      id: 'var-s',
      sku: 'MAT-010-S',
      size: 'S',
      colorAr: 'متعدد الألوان',
      colorEn: 'Multicolor',
      priceDelta: 0,
      stock: 0,
    ),
    ProductVariant(
      id: 'var-m',
      sku: 'MAT-010-M',
      size: 'M',
      colorAr: 'متعدد الألوان',
      colorEn: 'Multicolor',
      priceDelta: 0,
      stock: 10,
    ),
    ProductVariant(
      id: 'var-l',
      sku: 'MAT-010-L',
      size: 'L',
      colorAr: 'متعدد الألوان',
      colorEn: 'Multicolor',
      priceDelta: 0,
      stock: 14,
    ),
    ProductVariant(
      id: 'var-xl',
      sku: 'MAT-010-XL',
      size: 'XL',
      colorAr: 'متعدد الألوان',
      colorEn: 'Multicolor',
      priceDelta: 50,
      stock: 4,
    ),
  ],
);

const _user = AppUser(
  id: 'screenshot-user',
  email: 'customer@example.com',
  fullName: 'Yousef Sobhy',
);
const _profile = UserProfile(
  id: 'screenshot-user',
  email: 'customer@example.com',
  fullName: 'Yousef Sobhy',
  phone: '01012345678',
);

const _address = DeliveryAddress(
  id: 'addr-home',
  label: 'Home',
  isDefault: true,
  recipientName: 'Yousef Sobhy',
  phone: '01012345678',
  governorateCode: 'cairo',
  city: 'Nasr City',
  street: 'Abbas El Akkad',
  building: '12',
  floor: '3',
  apartment: '5',
  latitude: 30.06,
  longitude: 31.25,
);

final _orderDetails = OrderDetails(
  id: 'a17f00d1-0000-4000-8000-000000000001',
  status: OrderStatus.shipped,
  paymentMethod: CheckoutPaymentMethod.card,
  paymentStatus: OrderPaymentStatus.paid,
  subtotal: 2700,
  discountAmount: 200,
  shippingFee: 50,
  total: 2550,
  promoCode: 'WELCOME10',
  placedAt: DateTime(2026, 12, 16, 10, 30),
  address: const OrderAddressSnapshot(
    recipientName: 'Yousef Sobhy',
    phone: '01012345678',
    governorateNameAr: 'القاهرة',
    governorateNameEn: 'Cairo',
    city: 'Nasr City',
    street: 'Abbas El Akkad',
    building: '12',
    floor: '3',
    apartment: '5',
    latitude: 30.06,
    longitude: 31.25,
  ),
  items: [
    OrderItemSnapshot(
      nameAr: _shirt.nameAr,
      nameEn: _shirt.nameEn,
      variantLabelAr: 'M · متعدد الألوان',
      variantLabelEn: 'M · Multicolor',
      unitPrice: 850,
      quantity: 2,
      lineTotal: 1700,
      imageUrl: _shirt.imageUrl,
    ),
    OrderItemSnapshot(
      nameAr: _sunglasses.nameAr,
      nameEn: _sunglasses.nameEn,
      unitPrice: 1000,
      quantity: 1,
      lineTotal: 1000,
      imageUrl: _sunglasses.imageUrl,
    ),
  ],
  tracking: DeliveryTracking(
    status: DeliveryStatus.onTheWay,
    courierName: 'أحمد سامي',
    courierPhone: '01000000000',
    latitude: 30.088,
    longitude: 31.226,
    estimatedDeliveryAt: DateTime(2026, 12, 16, 12, 15),
  ),
);

/// Bytes downloaded before the fake HTTP layer is installed, keyed by
/// the exact URL the app asks for.
final _downloaded = <Uri, Uint8List>{};

Set<Uri> _imageUris() {
  return {
    for (final category in _categories)
      if (category.imageUrl != null) Uri.parse(category.imageUrl!),
    for (final product in _products)
      if (product.imageUrl != null) Uri.parse(product.imageUrl!),
    for (final url in _shirtDetails.imageUrls) Uri.parse(url),
  };
}

/// OpenStreetMap tiles around the sample delivery pin and courier, at
/// the zooms the tracking camera can settle on.
Set<Uri> _tileUris() {
  final uris = <Uri>{};
  for (final (zoom, centerX, centerY) in [(13, 4807, 3378), (14, 9614, 6756)]) {
    for (var dx = -2; dx <= 1; dx++) {
      for (var dy = -2; dy <= 1; dy++) {
        uris.add(
          Uri.parse(
            'https://tile.openstreetmap.org/$zoom/'
            '${centerX + dx}/${centerY + dy}.png',
          ),
        );
      }
    }
  }
  return uris;
}

class _RealHttpOverrides extends HttpOverrides {
  @override
  // Calling super is the point: it bypasses the test binding mock.
  // ignore: unnecessary_overrides
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context);
  }
}

Future<void> _downloadAll() async {
  final uris = {..._imageUris(), ..._tileUris()};
  await HttpOverrides.runZoned(() async {
    final client = HttpClient();
    try {
      for (final uri in uris) {
        final request = await client.getUrl(uri);
        request.headers.set(
          HttpHeaders.userAgentHeader,
          'Matjary/1.0 (README screenshot generation)',
        );
        final response = await request.close();
        final bytes = await response.fold<BytesBuilder>(
          BytesBuilder(),
          (builder, chunk) => builder..add(chunk),
        );
        if (response.statusCode != HttpStatus.ok) {
          throw StateError(
            'Screenshot asset download failed: $uri '
            'returned ${response.statusCode}',
          );
        }
        _downloaded[uri] = bytes.takeBytes();
      }
    } finally {
      client.close(force: true);
    }
  }, createHttpClient: _RealHttpOverrides().createHttpClient);
}

class _ScreenshotHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _ScreenshotHttpClient();
  }
}

class _ScreenshotHttpClient extends Fake implements HttpClient {
  @override
  String? userAgent;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _ScreenshotHttpRequest(url);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);

  @override
  void close({bool force = false}) {}
}

class _ScreenshotHttpHeaders extends Fake implements HttpHeaders {
  final _values = <String, List<String>>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = ['$value'];
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _values.putIfAbsent(name.toLowerCase(), () => []).add('$value');
  }

  @override
  String? value(String name) => _values[name.toLowerCase()]?.firstOrNull;

  @override
  List<String>? operator [](String name) => _values[name.toLowerCase()];

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _values.forEach(action);
  }

  @override
  void remove(String name, Object value) {
    _values[name.toLowerCase()]?.remove('$value');
  }

  @override
  void removeAll(String name) {
    _values.remove(name.toLowerCase());
  }

  @override
  void clear() => _values.clear();
}

class _ScreenshotHttpRequest extends Fake implements HttpClientRequest {
  new(this.uri);

  @override
  final Uri uri;

  @override
  final HttpHeaders headers = _ScreenshotHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  bool bufferOutput = true;

  @override
  Encoding encoding = utf8;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  void add(List<int> data) {}

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  Future<HttpClientResponse> get done => close();

  @override
  Future<HttpClientResponse> close() async {
    final bytes = _downloaded[uri];
    if (bytes == null) {
      return _ScreenshotHttpResponse(
        statusCode: HttpStatus.notFound,
        bytes: Uint8List(0),
        contentType: 'text/plain',
      );
    }
    return _ScreenshotHttpResponse(
      statusCode: HttpStatus.ok,
      bytes: bytes,
      contentType: uri.path.endsWith('.png') ? 'image/png' : 'image/webp',
    );
  }
}

class _ScreenshotHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  new({
    required this.statusCode,
    required this.bytes,
    required String contentType,
  }) {
    headers
      ..set(HttpHeaders.contentTypeHeader, contentType)
      ..set(HttpHeaders.contentLengthHeader, bytes.length)
      ..set(HttpHeaders.cacheControlHeader, 'public, max-age=86400')
      ..set(HttpHeaders.etagHeader, '"screenshot-asset"')
      ..set(HttpHeaders.dateHeader, 'Wed, 16 Dec 2026 00:00:00 GMT')
      ..set(HttpHeaders.expiresHeader, 'Thu, 17 Dec 2026 00:00:00 GMT')
      ..set(HttpHeaders.lastModifiedHeader, 'Wed, 16 Dec 2026 00:00:00 GMT')
      ..set('age', '0');
  }

  @override
  final int statusCode;

  final Uint8List bytes;

  @override
  final HttpHeaders headers = _ScreenshotHttpHeaders();

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => statusCode == HttpStatus.ok ? 'OK' : 'Not Found';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  X509Certificate? get certificate => null;

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = await File(file).readAsBytes();
      loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Outfit', [
    'assets/fonts/Outfit-Regular.ttf',
    'assets/fonts/Outfit-Medium.ttf',
    'assets/fonts/Outfit-SemiBold.ttf',
  ]);
  await load('ReadexPro', [
    'assets/fonts/ReadexPro-Regular.ttf',
    'assets/fonts/ReadexPro-Medium.ttf',
    'assets/fonts/ReadexPro-SemiBold.ttf',
  ]);
  try {
    final data = await rootBundle.load('fonts/MaterialIcons-Regular.otf');
    final loader = FontLoader('MaterialIcons')..addFont(Future.syncValue(data));
    await loader.load();
  } on Exception {
    // Icons render as boxes without it; the run still produces the shots.
  }
}

void main() {
  group('README screenshots', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final cacheDir = await Directory.systemTemp.createTemp(
        'matjary-screenshots-',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => cacheDir.path,
          );
      await _loadFonts();
      await _downloadAll();
      HttpOverrides.global = _ScreenshotHttpOverrides();
      // Seed the image cache here, in real async, so the fake-async
      // widget tests only read finished files instead of driving the
      // cache manager's download-and-write pipeline.
      for (final uri in _imageUris()) {
        await CachedNetworkImageProvider.defaultCacheManager.putFile(
          uri.toString(),
          _downloaded[uri]!,
          fileExtension: 'webp',
        );
        // CatalogImage caps the disk cache width, so the cache manager
        // looks up resized keys; seed those too instead of letting it
        // re-encode through the image engine in a fake-async test.
        for (final width in [160, 240, 480, 600, 1080]) {
          await CachedNetworkImageProvider.defaultCacheManager.putFile(
            uri.toString(),
            _downloaded[uri]!,
            key: 'resized_w${width}_$uri',
            fileExtension: 'webp',
          );
        }
      }
    });

    tearDownAll(() {
      HttpOverrides.global = null;
    });

    tearDown(() async {
      await getIt.reset();
    });

    Future<void> pumpApp(
      WidgetTester tester, {
      AppLanguage language = AppLanguage.arabic,
      AppThemeMode themeMode = AppThemeMode.light,
      bool signedIn = true,
      String route = AppRoutes.home,
      bool applyPromo = false,
    }) async {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3
        ..padding = const FakeViewPadding(top: 141, bottom: 102);
      addTearDown(tester.view.reset);

      await getIt.reset();
      await configureDependencies(
        preferencesRepository: FakePreferencesRepository(
          AppPreferences(language: language, themeMode: themeMode),
        ),
        authRepository: signedIn
            ? FakeAuthRepository(user: _user, profile: _profile)
            : FakeAuthRepository(),
        catalogRepository: FakeCatalogRepository(
          categories: _categories,
          featuredProducts: [
            _iphone,
            _macbook,
            _jordan,
            _shirt,
            _sofa,
            _blender,
          ],
          newArrivals: [
            _sunglasses,
            _handbag,
            _watch,
            _airpods,
            _perfume,
            _protein,
          ],
          products: _products,
        ),
        productRepository: FakeProductRepository(details: _shirtDetails),
        wishlistRepository: FakeWishlistRepository(
          savedProducts: [_iphone, _jordan],
        ),
        cartRepository: FakeCartRepository(
          lines: [
            CartLine(
              id: 'line-shirt',
              productId: _shirt.id,
              quantity: 2,
              product: _shirt,
              unitPrice: _shirt.price,
              maxStock: 10,
              variantId: 'var-m',
              variantLabelAr: 'M · متعدد الألوان',
              variantLabelEn: 'M · Multicolor',
              compareAtPrice: _shirt.compareAtPrice,
            ),
            CartLine(
              id: 'line-sunglasses',
              productId: _sunglasses.id,
              quantity: 1,
              product: _sunglasses,
              unitPrice: _sunglasses.price,
              maxStock: _sunglasses.stock,
              compareAtPrice: _sunglasses.compareAtPrice,
            ),
          ],
        ),
        checkoutRepository: FakeCheckoutRepository(
          savedAddress: _address,
          addresses: const [_address],
        ),
        ordersRepository: FakeOrdersRepository(
          orders: [
            OrderSummary(
              id: _orderDetails.id,
              status: _orderDetails.status,
              paymentMethod: _orderDetails.paymentMethod,
              paymentStatus: _orderDetails.paymentStatus,
              total: _orderDetails.total,
              placedAt: _orderDetails.placedAt,
              itemCount: _orderDetails.itemCount,
              thumbnailUrls: [_shirt.imageUrl!, _sunglasses.imageUrl!],
            ),
          ],
          detailsById: {_orderDetails.id: _orderDetails},
        ),
        currentLocationService: FakeCurrentLocationService(),
        paymentGateway: FakePaymentGateway(),
      );
      await getIt<PreferencesCubit>().load();
      await tester.pumpWidget(const MatjaryApp());
      await tester.pump();
      // Let the splash overlay leave and the first screen settle.
      await tester.pump(const Duration(milliseconds: 1400));
      if (route != AppRoutes.home) {
        getIt<GoRouter>().go(route);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      if (applyPromo) {
        await getIt<CartCubit>().load();
        await getIt<CartCubit>().applyPromo('WELCOME10');
        await tester.pump(const Duration(milliseconds: 300));
      }
      // Cached images and map tiles do real file/network IO, which the
      // fake-async test zone never advances; let it run, then frame it.
      for (var i = 0; i < 18; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> shoot(WidgetTester tester, String fileName) async {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../docs/screenshots/$fileName'),
      );
      // Flush the cache manager's cleanup timer so it is not pending
      // when the test invariant check runs.
      await tester.pump(const Duration(seconds: 11));
    }

    testWidgets('01 home ar light', (tester) async {
      await pumpApp(tester);
      await shoot(tester, '01-home-ar-light.png');
    });

    testWidgets('02 catalog ar light', (tester) async {
      await pumpApp(tester, route: AppRoutes.catalog);
      await shoot(tester, '02-catalog-ar-light.png');
    });

    testWidgets('03 product ar light', (tester) async {
      await pumpApp(tester, route: AppRoutes.productLocation(_shirt.id));
      await shoot(tester, '03-product-ar-light.png');
    });

    testWidgets('04 cart ar light', (tester) async {
      await pumpApp(tester, route: AppRoutes.cart, applyPromo: true);
      await shoot(tester, '04-cart-ar-light.png');
    });

    testWidgets('05 checkout ar light', (tester) async {
      await pumpApp(tester, route: AppRoutes.checkout, applyPromo: true);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
      await tester.pump(const Duration(milliseconds: 700));
      await shoot(tester, '05-checkout-ar-light.png');
    });

    testWidgets('06 tracking ar light', (tester) async {
      await pumpApp(tester, route: AppRoutes.orderLocation(_orderDetails.id));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -170));
      await tester.pump(const Duration(milliseconds: 900));
      await shoot(tester, '06-tracking-ar-light.png');
    });

    testWidgets('07 home en dark', (tester) async {
      await pumpApp(
        tester,
        language: AppLanguage.english,
        themeMode: AppThemeMode.dark,
      );
      await shoot(tester, '07-home-en-dark.png');
    });

    testWidgets('08 home es light', (tester) async {
      await pumpApp(tester, language: AppLanguage.spanish);
      await shoot(tester, '08-home-es-light.png');
    });

    testWidgets('09 login ar light', (tester) async {
      await pumpApp(tester, signedIn: false, route: AppRoutes.login);
      await shoot(tester, '09-login-ar-light.png');
    });
  }, skip: !_generate);
}
