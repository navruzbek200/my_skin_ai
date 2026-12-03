import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum AnalysisRegionStatus {
  checking,
  available,
  refreshing,
  restricted,
  unknown,
}

class AnalysisRegionService {
  const AnalysisRegionService();

  static const _storefront = MethodChannel('uz.realbeauty.app/storefront');

  bool get usesStorefront => defaultTargetPlatform == TargetPlatform.iOS;

  Future<AnalysisRegionStatus> check() async {
    if (!usesStorefront) return AnalysisRegionStatus.available;

    try {
      final country = await _storefront
          .invokeMethod<Object?>('countryCode')
          .timeout(const Duration(seconds: 4), onTimeout: () => null);
      if (country is! String || country.trim().isEmpty) {
        return AnalysisRegionStatus.unknown;
      }
      return _eligibleStorefronts.contains(country.trim().toUpperCase())
          ? AnalysisRegionStatus.available
          : AnalysisRegionStatus.restricted;
    } on PlatformException {
      return AnalysisRegionStatus.unknown;
    } on MissingPluginException {
      return AnalysisRegionStatus.unknown;
    }
  }
}

// App Store storefronts where Google's free tier is available, as of 2026-12-03.
// The EEA (including EU outermost regions), Switzerland and the UK are excluded.
// The storefront policy applies to both photo features, including on-device OCR.
// https://developer.apple.com/help/app-store-connect/reference/app-information/app-store-localizations
// https://aistudio.google.com/docs/available-regions
// https://aistudio.google.com/docs/terms#use-restrictions
final _eligibleStorefronts =
    '''
AGO AIA ALB ARE ARG ARM ATG AUS AZE BEN BFA BHR BHS BIH BLZ BMU
BOL BRA BRB BRN BTN BWA CAN CHL CIV CMR COD COG COL CPV CRI CYM
DMA DOM DZA ECU EGY FJI FSM GAB GEO GHA GMB GNB GRD GTM GUY HND
IDN IND IRQ ISR JAM JOR JPN KAZ KEN KGZ KHM KNA KOR KWT LAO LBN
LBR LBY LCA LKA MAR MDA MDG MDV MEX MKD MLI MNE MNG MOZ MRT MSR
MUS MWI MYS NAM NER NGA NIC NPL NRU NZL OMN PAK PAN PER PHL PLW
PNG PRY QAT RWA SAU SEN SGP SLB SLE SLV SRB STP SUR SWZ SYC TCA
TCD THA TJK TKM TON TTO TUN TUR TWN TZA UGA UKR URY USA UZB VCT
VEN VGB VNM VUT XKS YEM ZAF ZMB ZWE
'''
        .trim()
        .split(RegExp(r'\s+'))
        .toSet();
