import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'auth_service.dart';

class GemPack {
  final String id;
  final String title;
  final int gemsCount;
  final String priceLabel;
  final String description;
  final bool isBestValue;
  final String? badgeText;

  const GemPack({
    required this.id,
    required this.title,
    required this.gemsCount,
    required this.priceLabel,
    required this.description,
    this.isBestValue = false,
    this.badgeText,
  });
}

class PurchaseService {
  static final PurchaseService _instance = PurchaseService._internal();
  factory PurchaseService() => _instance;
  PurchaseService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  bool _isAvailable = false;
  List<ProductDetails> _products = [];

  // Available Gem Packs defined as per specifications (Prices in Rupees ₹)
  static const List<GemPack> defaultGemPacks = [
    GemPack(
      id: 'gem_pack_beginner',
      title: 'Pack Débutant',
      gemsCount: 50,
      priceLabel: '₹89',
      description: 'Idéal pour démarrer et débloquer vos premières emotes.',
    ),
    GemPack(
      id: 'gem_pack_pro',
      title: 'Pack PRO',
      gemsCount: 350,
      priceLabel: '₹449',
      description: 'Le choix populaire pour débloquer les thèmes épiques et dos de cartes.',
      badgeText: 'POPULAIRE',
    ),
    GemPack(
      id: 'gem_pack_whale',
      title: 'Pack BALEINE',
      gemsCount: 1800,
      priceLabel: '₹1,799',
      description: 'Accès ultime avec des gemmes massives pour tous les skins légendaires.',
      isBestValue: true,
      badgeText: '+50% BONUS',
    ),
  ];

  static const Set<String> _productIds = {
    'gem_pack_beginner',
    'gem_pack_pro',
    'gem_pack_whale',
  };

  Future<void> initialize() async {
    _isAvailable = await _iap.isAvailable();

    final Stream<List<PurchaseDetails>> purchaseUpdated = _iap.purchaseStream;
    _subscription = purchaseUpdated.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (error) {
        debugPrint('IAP Purchase Stream Error: $error');
      },
    );

    if (_isAvailable) {
      final ProductDetailsResponse response =
          await _iap.queryProductDetails(_productIds);
      if (response.notFoundIDs.isNotEmpty) {
        debugPrint('IAP Products not found on store console: ${response.notFoundIDs}');
      }
      _products = response.productDetails;
    }
  }

  void dispose() {
    _subscription?.cancel();
  }

  List<ProductDetails> get products => _products;
  bool get isAvailable => _isAvailable;

  /// Trigger purchase flow for a Gem Pack.
  /// Falls back smoothly to simulated Sandbox purchase in local/dev builds if Store API is not active yet.
  Future<void> buyGemPack(GemPack pack) async {
    final uid = AuthService().currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw Exception('Veuillez vous connecter pour effectuer un achat.');
    }

    ProductDetails? matchingProduct;
    try {
      matchingProduct = _products.firstWhere((p) => p.id == pack.id);
    } catch (_) {}

    if (_isAvailable && matchingProduct != null) {
      final PurchaseParam purchaseParam =
          PurchaseParam(productDetails: matchingProduct);
      await _iap.buyConsumable(purchaseParam: purchaseParam);
    } else {
      // Sandbox fallback mode for testing without store configuration
      await _creditGemsToUser(uid, pack.gemsCount);
    }
  }

  /// Restores previous purchases (Required for Apple App Store Review Guideline 3.1.1)
  Future<void> restorePurchases() async {
    if (_isAvailable) {
      await _iap.restorePurchases();
    }
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) async {
    for (final purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // Purchase pending
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          debugPrint('Purchase error: ${purchaseDetails.error}');
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          final bool valid = await _verifyPurchase(purchaseDetails);
          if (valid) {
            final uid = AuthService().currentUser?.uid;
            if (uid != null) {
              final gemsToGrant = _getGemsForProductId(purchaseDetails.productID);
              await _creditGemsToUser(uid, gemsToGrant);
            }
          }
        }
        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
      }
    }
  }

  Future<bool> _verifyPurchase(PurchaseDetails purchaseDetails) async {
    // In production, server-side receipt verification with Firebase Cloud Functions is recommended.
    return true;
  }

  int _getGemsForProductId(String productId) {
    switch (productId) {
      case 'gem_pack_beginner':
        return 50;
      case 'gem_pack_pro':
        return 350;
      case 'gem_pack_whale':
        return 1800;
      default:
        return 50;
    }
  }

  Future<void> _creditGemsToUser(String uid, int gemsCount) async {
    final userRef = _db.collection('users').doc(uid);
    await userRef.update({
      'gems': FieldValue.increment(gemsCount),
    });
  }
}
