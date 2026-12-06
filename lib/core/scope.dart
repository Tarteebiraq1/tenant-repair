import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'icons.dart';
import 'theme.dart';

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);
  static AppStore of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
  static AppStore read(BuildContext c) => (c.getElementForInheritedWidgetOfExactType<StoreScope>()!.widget as StoreScope).notifier!;
}

extension Ctx on BuildContext {
  AppStore get store => StoreScope.of(this);
  AppStore get storeR => StoreScope.read(this);
  Pal get pal => Pal.of(this);
  String t(String k) => store.t(k);
  String get lang => store.lang;
  bool get ar => store.lang == 'ar';
  String L(Bi b) => b.of(store.lang);
}

class Cat {
  final IconData icon;
  final Bi name, desc;
  const Cat(this.icon, this.name, this.desc);
}

const cats = <String, Cat>{
  'plumbing': Cat(Ic.droplets, Bi('سباكة', 'Plumbing'), Bi('تسرب، انسداد، خلاطات', 'Leaks, clogs, taps')),
  'electrical': Cat(Ic.zap, Bi('كهرباء', 'Electrical'), Bi('مقابس، قواطع، إنارة', 'Sockets, breakers, lights')),
  'ac': Cat(Ic.snowflake, Bi('تبريد وتكييف', 'AC & cooling'), Bi('سبلت، مبردة هواء', 'Split units, air coolers')),
  'carpentry': Cat(Ic.doorClosed, Bi('نجارة وأبواب', 'Doors & carpentry'), Bi('أقفال، أبواب، خزائن', 'Locks, doors, cabinets')),
  'painting': Cat(Ic.paintRoller, Bi('صبغ وجدران', 'Walls & paint'), Bi('رطوبة، تشققات', 'Damp, cracks')),
  'appliances': Cat(Ic.heater, Bi('أجهزة منزلية', 'Appliances'), Bi('سخان، غسالة، طباخ', 'Heater, washer, cooker')),
};

const rooms = <String, (IconData, Bi)>{
  'kitchen': (Ic.cookingPot, Bi('المطبخ', 'Kitchen')),
  'bathroom': (Ic.bath, Bi('الحمام', 'Bathroom')),
  'bedroom': (Ic.bedDouble, Bi('غرفة النوم', 'Bedroom')),
  'living': (Ic.sofa, Bi('الصالة', 'Living room')),
  'roof': (Ic.house, Bi('السطح', 'Roof')),
  'other': (Ic.ellipsis, Bi('أخرى', 'Other')),
};

const noteIcons = <String, IconData>{
  'wrench': Ic.wrench, 'send': Ic.send, 'user-check': Ic.userCheck, 'circle-check': Ic.circleCheck, 'inbox': Ic.inbox,
  'receipt': Ic.receipt, 'briefcase': Ic.briefcase, 'circle-x': Ic.circleX, 'undo-2': Ic.undoTwo, 'bell-ring': Ic.bellRing,
  'message-square': Ic.messageSquare,
};
