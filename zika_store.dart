import '../models/zika_models.dart';

/// Local demo store. Replace with authenticated API/Firebase repositories for production.
class ZikaStore {
  ZikaStore() {
    users = [
      ZikaUser(id: 'owner', name: 'مالك Zika Ludo', coins: 0, level: 0, vipLevel: 0, isOwner: true),
      ZikaUser(id: 'u1', name: 'ضيف جديد', coins: 5000),
      ZikaUser(id: 'u2', name: 'صديق ZIKA', coins: 2500),
    ];
    currentUser = users[1];
    rooms = [
      ZikaRoom(id: 'r1', name: 'الغرفة العامة', ownerId: 'owner', support: 24500, level: 3),
      ZikaRoom(id: 'r2', name: 'لمة الأصدقاء', ownerId: 'u1', isPrivate: true, pin: '123456', support: 6500),
    ];
    messages = {
      'r1': [ZikaMessage(sender: 'صديق ZIKA', text: 'أهلاً بيكم في ZIKA ❤️', time: DateTime.now())],
      'r2': <ZikaMessage>[],
    };
  }

  late List<ZikaUser> users;
  late ZikaUser currentUser;
  late List<ZikaRoom> rooms;
  late Map<String, List<ZikaMessage>> messages;
  final List<GiftRecord> gifts = [];
  final List<String> ledger = [];
  bool get isAdmin => currentUser.isOwner;

  ZikaRoom? createRoom(String name, {bool private = false, String pin = ''}) {
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 100 || (private && !RegExp(r'^\d{6}$').hasMatch(pin))) return null;
    final room = ZikaRoom(id: 'r${DateTime.now().microsecondsSinceEpoch}', name: clean, ownerId: currentUser.id, isPrivate: private, pin: pin);
    rooms.insert(0, room);
    messages[room.id] = [];
    return room;
  }

  bool sendMessage(ZikaRoom room, String text) {
    if (text.trim().isEmpty || currentUser.isBanned) return false;
    messages.putIfAbsent(room.id, () => []).add(ZikaMessage(sender: currentUser.name, text: text.trim(), time: DateTime.now()));
    return true;
  }

  int roomOwnerPercent(int level) {
    if (level >= 100) return 15;
    if (level >= 90) return 13;
    if (level >= 80) return 12;
    if (level >= 70) return 11;
    if (level >= 60) return 10;
    if (level >= 50) return 9;
    if (level >= 40) return 8;
    if (level >= 30) return 7;
    if (level >= 20) return 6;
    if (level >= 10) return 5;
    return 4;
  }

  bool sendGift(ZikaRoom room, ZikaUser recipient, int amount) {
    if (amount <= 0 || (!currentUser.isOwner && currentUser.coins < amount)) return false;
    if (!currentUser.isOwner) currentUser.coins -= amount;
    currentUser.supportSpentCoins += amount;
    currentUser.level += (amount ~/ 10000);
    // Recipient receives 40%. The room-owner reward is tracked separately for clarity.
    final recipientShare = (amount * .40).floor();
    recipient.coins += recipientShare;
    room.support += amount;
    final newLevel = (room.support ~/ 10000) + 1;
    room.level = newLevel;
    final owner = users.where((u) => u.id == room.ownerId).firstOrNull;
    final ownerPercent = roomOwnerPercent(room.level);
    final ownerReward = (amount * ownerPercent / 100).floor();
    if (owner != null && !owner.isOwner) owner.coins += ownerReward;
    gifts.add(GiftRecord(from: currentUser.name, to: recipient.name, roomId: room.id, coins: amount, createdAt: DateTime.now()));
    ledger.add('هدية $amount من ${currentUser.name} إلى ${recipient.name}؛ للمستلم $recipientShare؛ مكافأة مالك الغرفة $ownerReward');
    return true;
  }

  bool renameUser(ZikaUser user, String newName) {
    if (!isAdmin || newName.trim().isEmpty || newName.trim().length > 50) return false;
    user.name = newName.trim();
    return true;
  }

  void setBanned(ZikaUser user, bool banned) {
    if (isAdmin && !user.isOwner) user.isBanned = banned;
  }

  ZikaUser? userById(String id) => users.where((u) => u.id == id).firstOrNull;
}

extension FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
