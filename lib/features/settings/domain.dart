import '../../core/domain.dart';
import '../shifts/domain.dart';

class Preferences {
  final int rate, delay, lead, payLead;
  final String currency;
  final bool h24, normalAlert, extraAlert, confirmAlert, payAlert;
  final Slot normal, extra;
  const Preferences({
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
