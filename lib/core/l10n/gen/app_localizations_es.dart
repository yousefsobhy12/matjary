// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Matjary';

  @override
  String get authConfirmationRequired =>
      'Cuenta creada. Escribe el código de 6 dígitos que enviamos a tu correo.';

  @override
  String get authAccountReady => 'Cuenta creada. Inicia sesión para continuar.';

  @override
  String get authEmailVerified =>
      'Correo verificado. Inicia sesión para continuar.';

  @override
  String get authOtpCode => 'Código de verificación';

  @override
  String get authOtpCodeHint => '6 dígitos';

  @override
  String get authOtpInvalidLength => 'Escribe el código de 6 dígitos.';

  @override
  String get authOtpResend => 'Reenviar código';

  @override
  String authOtpResendIn(int seconds) {
    return 'Reenviar en $seconds s';
  }

  @override
  String get authOtpResent => 'Un nuevo código va en camino a tu correo.';

  @override
  String authOtpSubtitle(String email) {
    return 'Te enviamos un código de 6 dígitos a $email. Escríbelo aquí para confirmar tu cuenta.';
  }

  @override
  String get authOtpTitle => 'Revisa tu correo';

  @override
  String get authOtpVerify => 'Verificar correo';

  @override
  String get authForgotSubtitle =>
      'Escribe el correo de tu cuenta y te enviaremos un código de 6 dígitos para crear una nueva contraseña.';

  @override
  String get authForgotTitle => '¿Olvidaste tu contraseña?';

  @override
  String get authLoginSubtitle =>
      'Inicia sesión para ver tus favoritos, tu carrito y tus pedidos.';

  @override
  String get authLoginTitle => 'Hola de nuevo';

  @override
  String get authPasswordUpdated =>
      'Contraseña actualizada. Inicia sesión con tu nueva contraseña.';

  @override
  String get authRegisterSubtitle =>
      'Crea una cuenta para guardar tus favoritos, tu carrito y tus pedidos.';

  @override
  String get authRegisterTitle => 'Crear cuenta';

  @override
  String get authResetEmailSent =>
      'Si este correo tiene una cuenta, un código de 6 dígitos va en camino. Revisa tu bandeja de entrada.';

  @override
  String authResetSubtitle(String email) {
    return 'Escribe el código de 6 dígitos enviado a $email y elige una nueva contraseña.';
  }

  @override
  String get authResetTitle => 'Crear una nueva contraseña';

  @override
  String get back => 'Atrás';

  @override
  String get backToHome => 'Volver al inicio';

  @override
  String get backToSignIn => 'Volver a iniciar sesión';

  @override
  String get cancel => 'Cancelar';

  @override
  String get cartAddToCart => 'Agregar al carrito';

  @override
  String get cartAdded => 'Agregado al carrito';

  @override
  String get cartBrowseProducts => 'Explorar productos';

  @override
  String get cartCheckout => 'Finalizar compra';

  @override
  String get cartDiscount => 'Descuento';

  @override
  String get cartEmptyBody =>
      'Agrega productos de la tienda y te esperarán aquí.';

  @override
  String get cartEmptyTitle => 'Tu carrito está vacío';

  @override
  String cartItemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artículos',
      one: '1 artículo',
    );
    return '$_temp0';
  }

  @override
  String get cartLoadErrorTitle => 'No pudimos cargar tu carrito';

  @override
  String get cartLoading => 'Cargando tu carrito';

  @override
  String get cartPromoApply => 'Aplicar';

  @override
  String get cartPromoHint => 'p. ej., WELCOME10';

  @override
  String get cartPromoInvalid => 'Este código no es válido para este carrito.';

  @override
  String get cartPromoLabel => 'Código promocional';

  @override
  String get cartPromoRemove => 'Quitar código';

  @override
  String get cartQuantityDecrease => 'Reducir la cantidad';

  @override
  String get cartQuantityIncrease => 'Aumentar la cantidad';

  @override
  String get cartRemove => 'Quitar';

  @override
  String get cartRemoved => 'Quitado del carrito';

  @override
  String get cartSubtotal => 'Subtotal';

  @override
  String get cartTitle => 'Carrito';

  @override
  String get cartTotal => 'Total';

  @override
  String get cartUndo => 'Deshacer';

  @override
  String get cartViewCart => 'Ver carrito';

  @override
  String get catalogAllCategories => 'Todo';

  @override
  String get catalogClearFilters => 'Borrar filtros';

  @override
  String get catalogClearSearch => 'Borrar búsqueda';

  @override
  String get catalogEmptyBody =>
      'Prueba con otra búsqueda o ajusta los filtros.';

  @override
  String get catalogEmptyTitle => 'No hay productos que coincidan';

  @override
  String get catalogFilterPrice => 'Rango de precios';

  @override
  String get catalogFilters => 'Filtros';

  @override
  String get catalogInStockOnly => 'Solo en stock';

  @override
  String get catalogLoadErrorTitle => 'No pudimos cargar el catálogo';

  @override
  String get catalogLoading => 'Cargando el catálogo';

  @override
  String get catalogLoadingMore => 'Cargando más productos';

  @override
  String get catalogMinRating => 'Calificación';

  @override
  String get catalogPriceAny => 'Cualquier precio';

  @override
  String catalogPriceOver(String amount) {
    return 'Más de $amount';
  }

  @override
  String catalogPriceRange(String min, String max) {
    return '$min – $max';
  }

  @override
  String catalogPriceUpTo(String amount) {
    return 'Hasta $amount';
  }

  @override
  String catalogRatingAndUp(String rating) {
    return '$rating o más';
  }

  @override
  String get catalogRatingAny => 'Cualquier calificación';

  @override
  String catalogResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos',
      one: '1 producto',
    );
    return '$_temp0';
  }

  @override
  String get catalogShowResults => 'Mostrar resultados';

  @override
  String get catalogSort => 'Ordenar';

  @override
  String get catalogSortNewest => 'Más recientes primero';

  @override
  String get catalogSortPriceHigh => 'Precio: de mayor a menor';

  @override
  String get catalogSortPriceLow => 'Precio: de menor a mayor';

  @override
  String get catalogSortTopRated => 'Mejor calificados';

  @override
  String get catalogTitle => 'Catálogo';

  @override
  String get checkoutAddressTitle => 'Dirección de entrega';

  @override
  String get checkoutApartment => 'Apartamento';

  @override
  String get checkoutBuilding => 'Edificio';

  @override
  String get checkoutCashOnDelivery => 'Efectivo al recibir el pedido';

  @override
  String get checkoutCashOnDeliveryBody =>
      'Paga en efectivo cuando llegue tu pedido.';

  @override
  String get checkoutCity => 'Ciudad / zona';

  @override
  String get checkoutCityHint => 'p. ej., Nasr City';

  @override
  String get checkoutContinueShopping => 'Seguir comprando';

  @override
  String checkoutDeliveryDays(int min, int max) {
    return 'Entrega en $min–$max días';
  }

  @override
  String get checkoutEmptyBody =>
      'Primero agrega productos a tu carrito y luego vuelve para finalizar la compra.';

  @override
  String get checkoutEmptyTitle => 'Tu compra está vacía';

  @override
  String get checkoutFloor => 'Piso';

  @override
  String get checkoutGovernorate => 'Gobernación';

  @override
  String get checkoutItemsTitle => 'Tus artículos';

  @override
  String get checkoutLoadErrorTitle =>
      'No pudimos cargar la finalización de la compra';

  @override
  String get checkoutLoading => 'Cargando tu compra';

  @override
  String get checkoutLocationOpenSettings => 'Abrir configuración';

  @override
  String get checkoutLocationPermissionDenied =>
      'Permiso de ubicación denegado. Aun así puedes colocar el marcador manualmente.';

  @override
  String get checkoutLocationPermissionDeniedForever =>
      'El permiso de ubicación está bloqueado. Permítelo en la configuración o coloca el marcador manualmente.';

  @override
  String get checkoutLocationServiceOff =>
      'La ubicación está desactivada. Actívala o coloca el marcador manualmente.';

  @override
  String get checkoutLocationUnavailable =>
      'No pudimos obtener tu ubicación. Inténtalo de nuevo o coloca el marcador manualmente.';

  @override
  String get checkoutMapAttribution => '© Colaboradores de OpenStreetMap';

  @override
  String get checkoutMapHint =>
      'Arrastra el mapa o tócalo, o usa tu ubicación actual, para colocar el marcador en tu puerta.';

  @override
  String get checkoutMapMyLocation => 'Mi ubicación';

  @override
  String get checkoutMapPinRequired =>
      'Primero coloca el marcador en tu ubicación de entrega.';

  @override
  String get checkoutMapTitle => 'Marca tu ubicación';

  @override
  String get checkoutMapZoomIn => 'Acercar';

  @override
  String get checkoutMapZoomOut => 'Alejar';

  @override
  String get checkoutNotes => 'Notas de entrega (opcional)';

  @override
  String get checkoutNotesHint => 'Todo lo que el repartidor deba saber';

  @override
  String checkoutOrderNumber(String number) {
    return 'Número de pedido: $number';
  }

  @override
  String get checkoutPaymentTitle => 'Pago';

  @override
  String get checkoutPhone => 'Número de teléfono';

  @override
  String get checkoutPlaceOrder => 'Realizar pedido';

  @override
  String get checkoutPlacingOrder => 'Realizando tu pedido…';

  @override
  String get checkoutRecipientName => 'Nombre del destinatario';

  @override
  String get checkoutShipping => 'Envío';

  @override
  String get checkoutStreet => 'Calle';

  @override
  String get checkoutStreetHint => 'Nombre y número de la calle';

  @override
  String checkoutSuccessBody(String amount) {
    return 'Tu pedido está confirmado. Paga $amount en efectivo cuando llegue.';
  }

  @override
  String get checkoutSuccessTitle => 'Pedido realizado';

  @override
  String get checkoutSummaryTitle => 'Resumen del pedido';

  @override
  String get checkoutTitle => 'Finalizar compra';

  @override
  String get checkoutTotalToPay => 'Total a pagar al recibir el pedido';

  @override
  String get close => 'Cerrar';

  @override
  String get confirmPassword => 'Confirmar contraseña';

  @override
  String get createAccount => 'Crear cuenta';

  @override
  String get currencyEgp => 'EGP';

  @override
  String discountBadge(int percent) {
    return '-$percent%';
  }

  @override
  String get editProfile => 'Editar perfil';

  @override
  String get email => 'Correo electrónico';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get failureAddressNotFound =>
      'Esa dirección de entrega ya no está guardada. Escríbela de nuevo e inténtalo otra vez.';

  @override
  String get failureConfiguration =>
      'Esta compilación aún no está conectada a la tienda. Ejecútala con la configuración de la tienda para cargar los productos y las funciones de la cuenta.';

  @override
  String get failureEmailAlreadyRegistered =>
      'Este correo ya tiene una cuenta. Intenta iniciar sesión.';

  @override
  String get failureEmailNotConfirmed =>
      'Primero confirma tu correo con el código de 6 dígitos y luego inicia sesión.';

  @override
  String get failureInvalidOtp =>
      'Ese código es incorrecto o ya no es válido. Revísalo e inténtalo de nuevo.';

  @override
  String get failureEmptyCart =>
      'Tu carrito está vacío, así que no hay nada que pedir.';

  @override
  String get failureInsufficientStock =>
      'Algunos artículos ya no tienen suficiente stock. Revisa tu carrito e inténtalo de nuevo.';

  @override
  String get failureInvalidCredentials =>
      'El correo o la contraseña son incorrectos.';

  @override
  String get failureInvalidPromo =>
      'Ese código promocional ya no es válido. Se quitó — realiza el pedido de nuevo para continuar sin él.';

  @override
  String get failureNetwork =>
      'Sin conexión. Revisa tu internet e inténtalo de nuevo.';

  @override
  String get failureNotFound => 'Este producto ya no está disponible.';

  @override
  String get failureProductUnavailable =>
      'Un artículo de tu carrito ya no está disponible. Revisa tu carrito e inténtalo de nuevo.';

  @override
  String get failureRateLimit =>
      'Demasiados intentos. Espera un poco e inténtalo de nuevo.';

  @override
  String get failureServer =>
      'El servidor de la tienda no pudo completar esto. Inténtalo de nuevo pronto.';

  @override
  String get failureSessionExpired =>
      'Tu sesión expiró. Inicia sesión de nuevo.';

  @override
  String get failureShippingUnavailable =>
      'La entrega en esta gobernación no está disponible por ahora.';

  @override
  String get failureStockLimit => 'Ya no queda stock de este artículo.';

  @override
  String get failureUnexpected => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get failureWeakPassword =>
      'Esta contraseña es demasiado débil. Usa al menos 6 caracteres.';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get fullName => 'Nombre completo';

  @override
  String get fullNameHint => 'Tu nombre';

  @override
  String get haveAccount => '¿Ya tienes una cuenta?';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get homeCategories => 'Categorías';

  @override
  String get homeEmptyBody =>
      'Aún no hay productos disponibles. Vuelve pronto.';

  @override
  String get homeEmptyTitle => 'La tienda se está preparando';

  @override
  String get homeFeatured => 'Productos destacados';

  @override
  String get homeGreeting => 'Hola';

  @override
  String get homeHeroEyebrow => 'Oferta destacada';

  @override
  String get homeLoadErrorTitle => 'No pudimos cargar la tienda';

  @override
  String get homeLoading => 'Cargando la tienda';

  @override
  String get homeNewArrivals => 'Recién llegados';

  @override
  String get language => 'Idioma';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageToggleTooltip => 'Cambiar idioma';

  @override
  String get navCart => 'Carrito';

  @override
  String navTabWithCount(String label, int count) {
    return '$label, $count';
  }

  @override
  String get navCatalog => 'Catálogo';

  @override
  String get navHome => 'Inicio';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navWishlist => 'Favoritos';

  @override
  String get newPassword => 'Nueva contraseña';

  @override
  String get noAccountYet => '¿Es tu primera vez en Matjary?';

  @override
  String get outOfStock => 'Sin stock';

  @override
  String variantOutOfStockSemantics(String label) {
    return '$label, sin stock';
  }

  @override
  String get password => 'Contraseña';

  @override
  String get passwordHint => 'Al menos 6 caracteres';

  @override
  String get phone => 'Teléfono (opcional)';

  @override
  String get phoneHint => '01xxxxxxxxx';

  @override
  String get productAvailability => 'Disponibilidad';

  @override
  String productCardSemantics(String name, String price) {
    return '$name, $price';
  }

  @override
  String get productCategory => 'Categoría';

  @override
  String get productDescription => 'Descripción';

  @override
  String get productDetailsTitle => 'Detalles del producto';

  @override
  String productGallerySemantics(int current, int total) {
    return 'Imagen $current de $total';
  }

  @override
  String productInStock(int count) {
    return 'En stock: $count';
  }

  @override
  String get productLoadErrorTitle => 'No pudimos cargar este producto';

  @override
  String get productLoading => 'Cargando el producto';

  @override
  String productLowStock(int count) {
    return 'Solo quedan $count';
  }

  @override
  String get productOptions => 'Opciones';

  @override
  String productRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count calificaciones',
      one: '1 calificación',
    );
    return '$_temp0';
  }

  @override
  String get productSimilar => 'Productos similares';

  @override
  String productYouSave(Object amount) {
    return 'Ahorras $amount';
  }

  @override
  String get profileGuestBody =>
      'Inicia sesión para guardar tus favoritos y tu carrito, hacer pedidos y seguirlos. Puedes seguir explorando sin una cuenta.';

  @override
  String get profileGuestTitle => 'Estás en modo invitado';

  @override
  String get profileLoadError => 'No pudimos cargar tu perfil.';

  @override
  String get profileLoading => 'Cargando tu perfil';

  @override
  String get profileSaved => 'Perfil guardado.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get resetPasswordAction => 'Guardar nueva contraseña';

  @override
  String get retry => 'Reintentar';

  @override
  String get routeErrorBody =>
      'Este enlace no lleva a ningún lugar de Matjary.';

  @override
  String get routeErrorTitle => 'Página no encontrada';

  @override
  String get saveChanges => 'Guardar cambios';

  @override
  String get searchHint => 'Buscar productos';

  @override
  String get sendResetCode => 'Enviar código';

  @override
  String get settingsTitle => 'Configuración';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get signOutConfirmBody =>
      'Puedes volver a iniciar sesión en cualquier momento. Tus favoritos, tu carrito y tus pedidos seguirán guardados en tu cuenta.';

  @override
  String get signOutConfirmTitle => '¿Cerrar sesión?';

  @override
  String get theme => 'Tema';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeToggleTooltip => 'Cambiar tema';

  @override
  String get validationCityRequired => 'Escribe tu ciudad o zona.';

  @override
  String get validationConfirmRequired => 'Repite la contraseña.';

  @override
  String get validationEmailInvalid =>
      'Escribe una dirección de correo válida.';

  @override
  String get validationEmailRequired => 'Escribe tu correo.';

  @override
  String get validationGovernorateRequired => 'Elige tu gobernación.';

  @override
  String get validationNameRequired => 'Escribe tu nombre.';

  @override
  String get validationPasswordRequired => 'Escribe tu contraseña.';

  @override
  String get validationPasswordTooShort => 'Usa al menos 6 caracteres.';

  @override
  String get validationPasswordsDoNotMatch => 'Las contraseñas no coinciden.';

  @override
  String get validationPhoneInvalid =>
      'Escribe un número de teléfono móvil egipcio válido, p. ej., 01012345678.';

  @override
  String get validationPhoneRequired =>
      'Escribe el número de teléfono al que el repartidor pueda llamar.';

  @override
  String get validationStreetRequired => 'Escribe tu dirección (calle).';

  @override
  String get wishlistBrowseProducts => 'Explorar productos';

  @override
  String wishlistCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count productos guardados',
      one: '1 producto guardado',
    );
    return '$_temp0';
  }

  @override
  String get wishlistEmptyBody =>
      'Toca el corazón en cualquier producto para guardarlo aquí y verlo después.';

  @override
  String get wishlistEmptyTitle => 'Tu lista de favoritos está vacía';

  @override
  String get wishlistLoadErrorTitle => 'No pudimos cargar tus favoritos';

  @override
  String get wishlistLoading => 'Cargando tus favoritos';

  @override
  String get wishlistRemove => 'Quitar de favoritos';

  @override
  String get wishlistRemoved => 'Quitado de tus favoritos';

  @override
  String get wishlistSave => 'Guardar en favoritos';

  @override
  String get wishlistSaved => 'Guardado en tus favoritos';

  @override
  String get wishlistTitle => 'Favoritos';

  @override
  String get failurePaymentUnavailable =>
      'El pago en línea no está disponible por ahora. Inténtalo de nuevo en un momento, o sal y tus artículos volverán a tu carrito.';

  @override
  String get checkoutPayCard => 'Tarjeta (Visa / Mastercard)';

  @override
  String get checkoutPayCardBody =>
      'Paga en línea de forma segura a través de Paymob.';

  @override
  String get checkoutPayWallet => 'Billetera móvil';

  @override
  String get checkoutPayWalletBody =>
      'Vodafone Cash, Orange Cash, e& money y más, a través de Paymob.';

  @override
  String get checkoutTotal => 'Total';

  @override
  String get paymentOpeningTitle => 'Abriendo el pago seguro…';

  @override
  String get paymentOpeningBody =>
      'Mantén abierta la aplicación mientras carga Paymob.';

  @override
  String get paymentVerifyingTitle => 'Confirmando tu pago…';

  @override
  String get paymentVerifyingBody =>
      'Estamos verificándolo con Paymob. Esto suele tardar unos segundos.';

  @override
  String get paymentFailedTitle => 'El pago no se completó';

  @override
  String get paymentFailedBody =>
      'Tu pedido no está pagado. Inténtalo de nuevo, o sal y tus artículos volverán a tu carrito — no se te cobrará dos veces por el mismo pedido.';

  @override
  String get paymentCancelledTitle => 'Pago cancelado';

  @override
  String get paymentCancelledBody =>
      'Tu pedido no está pagado. Inténtalo de nuevo cuando quieras, o sal y tus artículos volverán a tu carrito.';

  @override
  String get paymentPendingTitle => 'Seguimos confirmando tu pago';

  @override
  String get paymentPendingBody =>
      'Paymob aún no lo ha confirmado. Vuelve a verificarlo en un momento antes de pagar otra vez, para que no se te cobre dos veces.';

  @override
  String get paymentUnavailableTitle => 'Pago en línea no disponible';

  @override
  String get paymentRetry => 'Reintentar';

  @override
  String get paymentCheckAgain => 'Verificar de nuevo';

  @override
  String get paymentLeavePendingTitle => 'El pago aún se está confirmando';

  @override
  String get paymentLeavePendingBody =>
      'Paymob aún no ha confirmado este pago, así que salir no cancelará el pedido ni devolverá tus artículos al carrito. Si el pago se completa, tu pedido se preparará.';

  @override
  String get paymentLeaveAnyway => 'Salir de todos modos';

  @override
  String get paymentStay => 'Quedarme y verificar';

  @override
  String get paymentRestoringCart => 'Devolviendo tus artículos a tu carrito…';

  @override
  String get failurePaymentAlreadyPaid => 'Este pedido ya se pagó.';

  @override
  String get failurePaymentStillConfirming =>
      'Tu pago aún se está confirmando. Vuelve a verificarlo en un momento.';

  @override
  String paymentPaidBody(String amount) {
    return 'Tu pago de $amount está confirmado. Prepararemos tu pedido de inmediato.';
  }

  @override
  String get ordersTitle => 'Mis pedidos';

  @override
  String get ordersLoading => 'Cargando tus pedidos';

  @override
  String get ordersEmptyTitle => 'Aún no tienes pedidos';

  @override
  String get ordersEmptyBody =>
      'Haz tu primer pedido y aparecerá aquí, listo para seguirlo hasta que llegue.';

  @override
  String get ordersLoadErrorTitle => 'No pudimos cargar tus pedidos';

  @override
  String get ordersTrack => 'Seguir el pedido';

  @override
  String get ordersViewDetails => 'Ver detalles del pedido';

  @override
  String orderPlacedOn(String date) {
    return 'Pedido realizado: $date';
  }

  @override
  String get orderStatusPending => 'Esperando confirmación';

  @override
  String get orderStatusConfirmed => 'Confirmado';

  @override
  String get orderStatusPreparing => 'En preparación';

  @override
  String get orderStatusShipped => 'En camino';

  @override
  String get orderStatusDelivered => 'Entregado';

  @override
  String get orderStatusCancelled => 'Cancelado';

  @override
  String get orderPaymentCard => 'Tarjeta';

  @override
  String get orderPaymentWallet => 'Billetera móvil';

  @override
  String get orderPaymentStatusPending => 'Pago pendiente';

  @override
  String get orderPaymentStatusPaid => 'Pagado';

  @override
  String get orderPaymentStatusFailed => 'Pago fallido';

  @override
  String get orderPaymentStatusCancelled => 'Pago cancelado';

  @override
  String get orderPaymentStatusRefunded => 'Reembolsado';

  @override
  String get orderDetailsTitle => 'Detalles del pedido';

  @override
  String get orderDetailsLoading => 'Cargando los detalles del pedido';

  @override
  String get orderNotFoundTitle => 'No se encontró este pedido';

  @override
  String get orderNotFoundBody =>
      'Puede pertenecer a otra cuenta o el enlace puede ser incorrecto. Vuelve a tus pedidos y elige uno desde ahí.';

  @override
  String get orderTimelineTitle => 'Estado del pedido';

  @override
  String get orderItemsTitle => 'Artículos del pedido';

  @override
  String orderPromoApplied(String code) {
    return 'Código promocional $code';
  }

  @override
  String orderDeliveryNotes(String notes) {
    return 'Notas de entrega: $notes';
  }

  @override
  String get orderCancelledBanner =>
      'Este pedido se canceló y sus artículos volvieron al stock.';

  @override
  String get orderDeliveredBanner => 'Tu pedido llegó. ¡Disfruta tu compra!';

  @override
  String get orderCancelButton => 'Cancelar pedido';

  @override
  String get orderCancelConfirmTitle => '¿Cancelar este pedido?';

  @override
  String get orderCancelConfirmBody =>
      'El pedido aún no está confirmado, así que al cancelarlo sus artículos volverán al stock y no se te cobrará nada.';

  @override
  String get orderKeepButton => 'Mantener pedido';

  @override
  String get orderCancelledSuccess => 'Tu pedido se canceló.';

  @override
  String get orderTrackingTitle => 'Seguimiento de la entrega';

  @override
  String orderCourierName(String name) {
    return 'Repartidor: $name';
  }

  @override
  String orderCourierPhone(String phone) {
    return 'Teléfono del repartidor: $phone';
  }

  @override
  String orderEta(String time) {
    return 'Llegada estimada: $time';
  }

  @override
  String get orderTrackingWaiting =>
      'Aún no se asignó un repartidor. Cuando el pedido se esté preparando, su ubicación aparecerá aquí en el mapa.';

  @override
  String get orderTrackingNoPin =>
      'No tenemos un marcador para esta dirección de entrega, así que no podemos mostrar el mapa. El estado del pedido de arriba seguirá actualizándose en vivo.';

  @override
  String get orderDeliveryPin => 'Ubicación de entrega';

  @override
  String get orderCourierPin => 'Ubicación del repartidor';

  @override
  String get orderSimulateButton => 'Probar la simulación de entrega';

  @override
  String get orderSimulateBody =>
      'Esta es una simulación de repartidor de demostración: el pedido se confirma y se prepara, y el repartidor se mueve en el mapa hasta llegar a ti.';

  @override
  String get orderSimulateStop => 'Detener simulación';

  @override
  String get orderSimulating => 'Simulando… el repartidor se está moviendo';

  @override
  String get profileOrders => 'Mis pedidos';

  @override
  String get profileOrdersBody => 'Sigue tus pedidos y la entrega en vivo';

  @override
  String get failureOrderNotCancellable =>
      'Este pedido no se puede cancelar ahora porque ya se confirmó o se está preparando.';

  @override
  String get failureSimulationUnavailable =>
      'La simulación de entrega no está disponible para este pedido por ahora.';

  @override
  String get profileAddresses => 'Mis direcciones';

  @override
  String get profileAddressesBody => 'Tus direcciones de entrega guardadas';

  @override
  String get addressesEmptyTitle => 'Aún no tienes direcciones guardadas';

  @override
  String get addressesLoading => 'Cargando tus direcciones';

  @override
  String get addressesEmptyBody =>
      'Agrega tu primera dirección de entrega y finalizar la compra será más rápido la próxima vez.';

  @override
  String get addressesAdd => 'Agregar dirección';

  @override
  String get addressesEdit => 'Editar dirección';

  @override
  String get addressDiscardTitle => '¿Salir sin guardar?';

  @override
  String get addressDiscardBody =>
      'Tienes cambios sin guardar. Si sales ahora, se perderán.';

  @override
  String get addressDiscardConfirm => 'Salir sin guardar';

  @override
  String get addressDiscardStay => 'Seguir editando';

  @override
  String get addressesDelete => 'Eliminar dirección';

  @override
  String get addressesDeleteConfirmTitle => '¿Eliminar esta dirección?';

  @override
  String get addressesDeleteConfirmBody =>
      'Esta dirección se eliminará de tu cuenta. Los pedidos anteriores conservarán sus datos de entrega.';

  @override
  String get addressesDefault => 'Predeterminada';

  @override
  String get addressesSetDefault => 'Establecer como predeterminada';

  @override
  String get addressesMakeDefault => 'Usar como mi dirección predeterminada';

  @override
  String get addressesSaved => 'Dirección guardada.';

  @override
  String get addressesDeleted => 'Dirección eliminada.';

  @override
  String get addressesDefaultUpdated => 'Dirección predeterminada actualizada.';

  @override
  String get addressesLoadErrorTitle => 'No pudimos cargar tus direcciones';

  @override
  String get addressLabel => 'Etiqueta de dirección (opcional)';

  @override
  String get addressLabelHint => 'p. ej., Casa, Trabajo';

  @override
  String get checkoutSavedAddresses => 'Direcciones guardadas';

  @override
  String get checkoutUseNewAddress => 'Agregar una dirección nueva';

  @override
  String get checkoutAddressFromProfile =>
      'El nombre y el teléfono vienen de los datos de tu cuenta.';

  @override
  String get profileEmailHint => 'Tu correo no se puede cambiar aquí.';

  @override
  String get edit => 'Editar';

  @override
  String get delete => 'Eliminar';
}
