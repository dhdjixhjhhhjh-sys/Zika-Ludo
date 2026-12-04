import 'package:flutter/material.dart';
import '../models/zika_models.dart';
import '../services/zika_store.dart';

class ZikaHome extends StatefulWidget {
  const ZikaHome({super.key, required this.store, required this.onChanged});
  final ZikaStore store;
  final VoidCallback onChanged;
  @override
  State<ZikaHome> createState() => _ZikaHomeState();
}

class _ZikaHomeState extends State<ZikaHome> {
  int tab = 0;
  ZikaStore get s => widget.store;
  void refresh() { setState(() {}); widget.onChanged(); }
  @override
  Widget build(BuildContext context) {
    final pages = [_rooms(), _wallet(), _profile(), if (s.isAdmin) _admin()];
    final labels = ['الغرف', 'المحفظة', 'حسابي', if (s.isAdmin) 'الإدارة'];
    return Scaffold(
      appBar: AppBar(title: const Text('ZIKA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)), actions: [Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Center(child: Text('🪙 ${s.currentUser.coins}', style: const TextStyle(fontWeight: FontWeight.bold))))]),
      body: pages[tab.clamp(0, pages.length - 1).toInt()],
      bottomNavigationBar: NavigationBar(selectedIndex: tab.clamp(0, labels.length - 1).toInt(), onDestinationSelected: (v) => setState(() => tab = v), destinations: [for (var i = 0; i < labels.length; i++) NavigationDestination(icon: Icon([Icons.meeting_room, Icons.account_balance_wallet, Icons.person, Icons.admin_panel_settings][i]), label: labels[i])]),
      floatingActionButton: tab == 0 ? FloatingActionButton.extended(onPressed: _createRoom, icon: const Icon(Icons.add), label: const Text('إنشاء غرفة')) : null,
    );
  }

  Widget _rooms() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('اكتشف الغرف', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    for (final room in s.rooms.where((r) => !r.isPrivate)) _roomCard(room),
    const SizedBox(height: 8),
    const Text('غرفك الخاصة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    for (final room in s.rooms.where((r) => r.isPrivate && r.ownerId == s.currentUser.id)) _roomCard(room),
  ]);

  Widget _roomCard(ZikaRoom room) => Card(color: const Color(0xFF211A32), child: ListTile(leading: CircleAvatar(backgroundColor: const Color(0xFF6D28D9), child: Icon(room.isPrivate ? Icons.lock : Icons.forum)), title: Text(room.name, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('المستوى ${room.level} • دعم ${room.support} عملة'), const SizedBox(height: 6), LinearProgressIndicator(value: room.progress, minHeight: 5)]), trailing: const Icon(Icons.chevron_left), onTap: () => _openRoom(room)));

  Future<void> _createRoom() async {
    final name = TextEditingController(); final pin = TextEditingController(); bool private = false;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(title: const Text('إنشاء غرفة'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: name, maxLength: 100, decoration: const InputDecoration(labelText: 'اسم الغرفة')), SwitchListTile(value: private, onChanged: (v) => setD(() => private = v), title: const Text('غرفة خاصة')), if (private) TextField(controller: pin, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: 'رمز الدخول (6 أرقام)'))]), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () { final room = s.createRoom(name.text, private: private, pin: pin.text); if (room == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تأكد من الاسم ورمز الدخول المكون من 6 أرقام'))); return; } Navigator.pop(ctx); refresh(); }, child: const Text('إنشاء'))])));
  }

  Future<void> _openRoom(ZikaRoom room) async {
    if (room.isPrivate && room.ownerId != s.currentUser.id) {
      final pin = TextEditingController();
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('غرفة خاصة'), content: TextField(controller: pin, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: 'رمز الدخول')), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, pin.text == room.pin), child: const Text('دخول'))]));
      if (ok != true) return;
    }
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => RoomPage(store: s, room: room, onChanged: refresh)));
    refresh();
  }

  Widget _wallet() => ListView(padding: const EdgeInsets.all(20), children: [const Icon(Icons.account_balance_wallet, size: 64, color: Color(0xFFA78BFA)), const SizedBox(height: 12), const Center(child: Text('رصيد المحفظة', style: TextStyle(fontSize: 20))), Center(child: Text('${s.currentUser.coins} 🪙', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold))), const SizedBox(height: 20), const Text('سجل العمليات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), for (final line in s.ledger.reversed) ListTile(leading: const Icon(Icons.card_giftcard), title: Text(line))]);

  Widget _profile() => ListView(padding: const EdgeInsets.all(20), children: [CircleAvatar(radius: 42, child: Text(s.currentUser.name.isEmpty ? '?' : s.currentUser.name[0], style: const TextStyle(fontSize: 32))), const SizedBox(height: 12), Center(child: Text(s.currentUser.name, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold))), Center(child: Text('Level ${s.currentUser.level}')), const SizedBox(height: 24), ListTile(leading: const Icon(Icons.edit), title: const Text('تغيير الاسم (بواسطة الإدارة فقط)'), subtitle: const Text('اطلب من مشرف ZIKA تعديل اسمك')), ListTile(leading: const Icon(Icons.mic), title: const Text('الغرف الصوتية'), subtitle: const Text('واجهة وتجهيز أولي؛ يلزم ربط خدمة صوت مباشرة'))]);

  Widget _admin() => ListView(padding: const EdgeInsets.all(16), children: [const Text('لوحة Super Admin', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)), const SizedBox(height: 8), const Text('إدارة المستخدمين والحظر وفك الحظر وتعديل الأسماء'), for (final user in s.users) Card(child: ListTile(title: Text(user.name), subtitle: Text('رصيد: ${user.coins} • Level ${user.level}'), trailing: Wrap(spacing: 4, children: [IconButton(tooltip: 'تعديل الاسم', icon: const Icon(Icons.edit), onPressed: () => _rename(user)), if (!user.isOwner) IconButton(tooltip: user.isBanned ? 'فك الحظر' : 'حظر', icon: Icon(user.isBanned ? Icons.lock_open : Icons.block), onPressed: () { s.setBanned(user, !user.isBanned); refresh(); })]))) ]);

  Future<void> _rename(ZikaUser user) async { final c = TextEditingController(text: user.name); await showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('تعديل اسم المستخدم'), content: TextField(controller: c, maxLength: 50), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () { s.renameUser(user, c.text); Navigator.pop(ctx); refresh(); }, child: const Text('حفظ'))])); }
}

class RoomPage extends StatefulWidget {
  const RoomPage({super.key, required this.store, required this.room, required this.onChanged});
  final ZikaStore store; final ZikaRoom room; final VoidCallback onChanged;
  @override State<RoomPage> createState() => _RoomPageState();
}
class _RoomPageState extends State<RoomPage> {
  final message = TextEditingController();
  @override Widget build(BuildContext context) { final msgs = widget.store.messages[widget.room.id] ?? []; return Scaffold(appBar: AppBar(title: Text(widget.room.name), actions: [IconButton(onPressed: _gift, icon: const Icon(Icons.card_giftcard)), IconButton(onPressed: () => showDialog(context: context, builder: (ctx) => const AlertDialog(title: Text('الغرفة الصوتية'), content: Text('واجهة الصوت جاهزة للتوصيل. يلزم إعداد خادم صوت مثل LiveKit أو Agora ومفاتيح المشروع.'))), icon: const Icon(Icons.mic))]), body: Column(children: [Container(padding: const EdgeInsets.all(12), child: Column(children: [Text('Room Level ${widget.room.level} • ${widget.room.support} عملة دعم'), LinearProgressIndicator(value: widget.room.progress)])), Expanded(child: ListView(padding: const EdgeInsets.all(12), children: [for (final m in msgs) Align(alignment: m.sender == widget.store.currentUser.name ? Alignment.centerLeft : Alignment.centerRight, child: Card(color: const Color(0xFF2A2140), child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(m.sender, style: const TextStyle(color: Color(0xFFC4B5FD), fontWeight: FontWeight.bold)), Text(m.text)]))))])), SafeArea(child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('إرسال الصور وGIF يحتاج ربط تخزين سحابي.'))), icon: const Icon(Icons.image)), Expanded(child: TextField(controller: message, decoration: const InputDecoration(hintText: 'اكتب رسالة...', border: OutlineInputBorder()), onSubmitted: (_) => _send())), IconButton(onPressed: _send, icon: const Icon(Icons.send))])))])); }
  void _send() { if (widget.store.sendMessage(widget.room, message.text)) { message.clear(); setState(() {}); widget.onChanged(); } }
  Future<void> _gift() async { final amount = TextEditingController(text: '500'); ZikaUser recipient = widget.store.users.firstWhere((u) => u.id != widget.store.currentUser.id); await showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('إرسال هدية'), content: Column(mainAxisSize: MainAxisSize.min, children: [DropdownButtonFormField<ZikaUser>(value: recipient, items: widget.store.users.where((u) => u.id != widget.store.currentUser.id).map((u) => DropdownMenuItem(value: u, child: Text(u.name))).toList(), onChanged: (v) { if (v != null) recipient = v; }, decoration: const InputDecoration(labelText: 'المستلم')), TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'قيمة الهدية'))]), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () { final ok = widget.store.sendGift(widget.room, recipient, int.tryParse(amount.text) ?? 0); Navigator.pop(ctx); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'تم إرسال الهدية وتحديث مستوى الغرفة' : 'الرصيد غير كافٍ أو القيمة غير صحيحة'))); setState(() {}); widget.onChanged(); }, child: const Text('إرسال'))])); }
}
