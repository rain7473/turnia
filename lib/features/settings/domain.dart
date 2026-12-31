import '../../core/domain.dart';
import '../shifts/domain.dart';

class Preferences {
  final int rate, delay, lead, payLead;
  final String currency, appearance;
  final List<int>? normalLeadsOverride,
      extraLeadsOverride,
      paymentLeadsOverride;
  List<int> get normalLeads => normalLeadsOverride ?? [lead];
  List<int> get extraLeads =>
      extraLeadsOverride ?? (lead == 60 ? [1440, 60] : [lead]);
  List<int> get paymentLeads => paymentLeadsOverride ?? [payLead * 1440];
  final bool h24, normalAlert, extraAlert, confirmAlert, payAlert;
  final Slot normal, extra;
  const Preferences({
    this.appearance = 'system',
    this.normalLeadsOverride,
    this.extraLeadsOverride,
    this.paymentLeadsOverride,
    this.rate = 0,
    this.delay = 2,
    this.currency = 'USD',
    this.h24 = true,
    this.lead = 60,
    this.payLead = 1,
    this.normalAlert = false,
    this.extraAlert = false,
    this.confirmAlert = false,
    this.payAlert = false,
    this.normal = const Slot(420, 900),
    this.extra = const Slot(900, 1380),
  });
  bool get notifications =>
      normalAlert || extraAlert || confirmAlert || payAlert;
  void validate() {
    check(
      ['light', 'dark', 'system'].contains(appearance) &&
          [
            ...normalLeads,
            ...extraLeads,
            ...paymentLeads,
          ].every((v) => v >= 0 && v <= 10080),
      'Preferencias de avisos inválidas.',
    );
    normal.validate();
    extra.validate();
    check(
      rate >= 0 &&
          rate < 100000000000 &&
          delay >= 0 &&
          delay <= 120 &&
          RegExp(r'^[A-Z]{3}$').hasMatch(currency) &&
          lead >= 0 &&
          lead <= 10080 &&
          payLead >= 0 &&
          payLead <= 31,
      'Verifica la tarifa, la moneda y los plazos.',
    );
  }

  Json toJson() => {
    'appearance': appearance,
    'normalLeads': normalLeads,
    'extraLeads': extraLeads,
    'paymentLeads': paymentLeads,
    'rate': rate,
    'delay': delay,
    'currency': currency,
    'h24': h24,
    'lead': lead,
    'payLead': payLead,
    'normalAlert': normalAlert,
    'extraAlert': extraAlert,
    'confirmAlert': confirmAlert,
    'payAlert': payAlert,
    'normal': normal.toJson(),
    'extra': extra.toJson(),
  };
  factory Preferences.read(Json j) => Preferences(
    appearance: j['appearance'] ?? 'system',
    normalLeadsOverride: List<int>.from(j['normalLeads'] ?? [j['lead']]),
    extraLeadsOverride: List<int>.from(j['extraLeads'] ?? [j['lead']]),
    paymentLeadsOverride: List<int>.from(
      j['paymentLeads'] ?? [j['payLead'] * 1440],
    ),
    rate: j['rate'],
    delay: j['delay'],
    currency: j['currency'],
    h24: j['h24'],
    lead: j['lead'],
    payLead: j['payLead'],
    normalAlert: j['normalAlert'],
    extraAlert: j['extraAlert'],
    confirmAlert: j['confirmAlert'],
    payAlert: j['payAlert'],
    normal: Slot.read(j['normal']),
    extra: Slot.read(j['extra']),
  )..validate();
}
