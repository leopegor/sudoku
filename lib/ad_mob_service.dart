import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

enum RewardedPlacement { hint, playRefill }

/// Rewarded ads only. Debug builds use Google's test placements.
class AdMobService {
  AdMobService._();

  static final AdMobService instance = AdMobService._();

  static const _androidTestRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const _iosTestRewardedId = 'ca-app-pub-3940256099942544/1712485313';
  static const _androidProductionHintId =
      'ca-app-pub-1251654391747602/9021654362';
  static const _androidProductionPlayRefillId =
      'ca-app-pub-1251654391747602/8042459668';

  static const androidHintId = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_AD_UNIT_ID',
    defaultValue: kReleaseMode
        ? _androidProductionHintId
        : _androidTestRewardedId,
  );
  static const androidPlayRefillId = String.fromEnvironment(
    'ADMOB_ANDROID_PLAY_REFILL_AD_UNIT_ID',
    defaultValue: kReleaseMode
        ? _androidProductionPlayRefillId
        : _androidTestRewardedId,
  );
  static const iosHintId = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_AD_UNIT_ID',
    defaultValue: _iosTestRewardedId,
  );
  static const iosPlayRefillId = String.fromEnvironment(
    'ADMOB_IOS_PLAY_REFILL_AD_UNIT_ID',
    defaultValue: _iosTestRewardedId,
  );

  final ValueNotifier<bool> hintReady = ValueNotifier<bool>(false);
  final ValueNotifier<bool> playRefillReady = ValueNotifier<bool>(false);
  final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier<bool>(false);
  RewardedAd? _hintAd;
  RewardedAd? _playRefillAd;
  Future<void>? _initialization;
  Timer? _retryTimer;
  bool _canRequestAds = false;
  bool _sdkInitialized = false;
  bool _hintLoading = false;
  bool _playRefillLoading = false;
  bool _showing = false;

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    final consentUpdated = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      consentUpdated.complete,
      (error) {
        debugPrint('AdMob consent update failed: ${error.message}');
        consentUpdated.complete();
      },
    );
    await consentUpdated.future;

    try {
      await ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) {
          debugPrint('AdMob consent form failed: ${error.message}');
        }
      });
    } catch (error) {
      debugPrint('AdMob consent form failed: $error');
    }

    await _refreshConsentState();
  }

  Future<void> _refreshConsentState() async {
    _canRequestAds = await ConsentInformation.instance.canRequestAds();
    privacyOptionsRequired.value =
        await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    if (!_canRequestAds) {
      debugPrint('AdMob ads not requested: consent status does not allow ads.');
      return;
    }

    if (!_sdkInitialized) {
      await MobileAds.instance.initialize();
      _sdkInitialized = true;
    }
    _loadAllRewardedAds();
  }

  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) {
        debugPrint('AdMob privacy options failed: ${error.message}');
      }
    });
    await _refreshConsentState();
  }

  Future<bool> showRewarded(RewardedPlacement placement) async {
    final ad = placement == RewardedPlacement.hint ? _hintAd : _playRefillAd;
    if (!_canRequestAds || ad == null || _showing) return false;

    if (placement == RewardedPlacement.hint) {
      _hintAd = null;
      hintReady.value = false;
    } else {
      _playRefillAd = null;
      playRefillReady.value = false;
    }
    _showing = true;
    var earnedReward = false;
    final result = Completer<bool>();

    void finish() {
      ad.dispose();
      _showing = false;
      if (!result.isCompleted) result.complete(earnedReward);
      _retryTimer?.cancel();
      _retryTimer = Timer(const Duration(seconds: 1), _loadAllRewardedAds);
    }

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Rewarded ad failed to show: ${error.message}');
        finish();
      },
    );

    try {
      ad.show(
        onUserEarnedReward: (_, reward) {
          earnedReward = true;
        },
      );
    } catch (error) {
      debugPrint('Rewarded ad failed to start: $error');
      finish();
    }
    return result.future;
  }

  void _loadAllRewardedAds() {
    _loadRewardedAd(RewardedPlacement.hint);
    _loadRewardedAd(RewardedPlacement.playRefill);
  }

  void _loadRewardedAd(RewardedPlacement placement) {
    if (!_canRequestAds || _showing) return;
    final isHint = placement == RewardedPlacement.hint;
    if (isHint) {
      if (_hintLoading || _hintAd != null) return;
      _hintLoading = true;
    } else {
      if (_playRefillLoading || _playRefillAd != null) return;
      _playRefillLoading = true;
    }

    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final adUnitId = switch ((isIOS, placement)) {
      (true, RewardedPlacement.hint) => iosHintId,
      (true, RewardedPlacement.playRefill) => iosPlayRefillId,
      (false, RewardedPlacement.hint) => androidHintId,
      (false, RewardedPlacement.playRefill) => androidPlayRefillId,
    };

    RewardedAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (isHint) {
            _hintLoading = false;
            _hintAd = ad;
            hintReady.value = true;
          } else {
            _playRefillLoading = false;
            _playRefillAd = ad;
            playRefillReady.value = true;
          }
          debugPrint('Rewarded ${placement.name} ad loaded.');
        },
        onAdFailedToLoad: (error) {
          if (isHint) {
            _hintLoading = false;
            hintReady.value = false;
          } else {
            _playRefillLoading = false;
            playRefillReady.value = false;
          }
          debugPrint(
            'Rewarded ${placement.name} ad failed to load '
            '(code ${error.code}, ${error.domain}): ${error.message}',
          );
          _retryTimer?.cancel();
          _retryTimer = Timer(const Duration(seconds: 30), _loadAllRewardedAds);
        },
      ),
    );
  }
}
