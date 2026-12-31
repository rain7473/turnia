import '../../core/domain.dart';
import '../shifts/domain.dart';

class Payment {
  final String id;
  final DateTime worked, received;
  final int amount;
  Payment(this.worked, this.received, this.amount, {String? id})
    : id = id ?? uid();
  String get fingerprint => '${keyDate(worked)}:${keyDate(received)}:$amount';
  void validate() {
    check(
      worked == month(worked) &&
          received == date(received) &&
          amount > 0 &&
          amount < 100000000000,
      'Pago inválido.',
    );
  }

  Json toJson() => {
    'id': id,
    'worked': keyDate(worked),
    'received': keyDate(received),
    'amount': amount,
  };
  factory Payment.read(Json j) => Payment(
    parseDay(j['worked']),
    parseDay(j['received']),
    j['amount'],
    id: j['id'] as String,
  )..validate();
}

enum PayState { current, awaiting, partial, paid }

class Period {
  final DateTime worked, expected;
  final List<Shift> shifts;
  final List<Payment> payments;
  Period(
    this.worked,
    int delay,
    Iterable<Shift> all,
    Iterable<Payment> receipts,
  ) : expected = month(worked, delay),
      shifts = all.where((s) => s.extra && month(s.day) == worked).toList(),
      payments = receipts.where((p) => p.worked == worked).toList();
  late final done = shifts.where((s) => s.status == Status.done).toList();
  late final pending = shifts.where((s) => s.status == Status.pending).toList();
  int get cancelled => shifts.length - done.length - pending.length;
  int get generated => done.total((s) => s.rate);
  int get projected => generated + pending.total((s) => s.rate);
  int get collected => payments.total((p) => p.amount);
  int get balance => generated - collected;
  PayState state(DateTime now) {
    if (collected > 0) return balance <= 0 ? PayState.paid : PayState.partial;
    if (worked.isBefore(month(now)) && balance > 0) return PayState.awaiting;
    return PayState.current;
  }
}
