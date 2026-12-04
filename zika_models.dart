class ZikaUser {
  ZikaUser({required this.id, required this.name, this.coins = 1000, this.level = 1, this.vipLevel = 0, this.isOwner = false, this.isBanned = false});
  final String id;
  String name;
  int coins;
  int level;
  int vipLevel;
  int supportSpentCoins = 0;
  bool isOwner;
  bool isBanned;
}

class ZikaRoom {
  ZikaRoom({required this.id, required this.name, required this.ownerId, this.isPrivate = false, this.pin = '', this.support = 0, this.level = 1});
  final String id;
  String name;
  final String ownerId;
  bool isPrivate;
  String pin;
  int support;
  int level;
  int get nextLevelAt => level * 10000;
  double get progress => (support % 10000) / 10000;
}

class ZikaMessage {
  ZikaMessage({required this.sender, required this.text, required this.time, this.kind = 'text'});
  final String sender;
  final String text;
  final DateTime time;
  final String kind;
}

class GiftRecord {
  GiftRecord({required this.from, required this.to, required this.roomId, required this.coins, required this.createdAt});
  final String from;
  final String to;
  final String roomId;
  final int coins;
  final DateTime createdAt;
}
