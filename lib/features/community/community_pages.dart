import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/hel_link_strings.dart';
import 'community_repository.dart';

const _communityBlue = Color(0xFF0095F6);
const _communityGrey = Color(0xFF8E8E8E);
const _communityBorder = Color(0xFFDBDBDB);
const _communityBlack = Color(0xFF262626);

final _communityRepo = CommunityRepository(Supabase.instance.client);

String _memberName(Map<String, dynamic>? row) {
  final name = row?['display_name']?.toString().trim();
  if (name != null && name.isNotEmpty) return name;
  final handle = row?['username']?.toString().trim();
  return handle == null || handle.isEmpty ? 'HELINK' : handle;
}

String _shortId(dynamic id) {
  final text = id?.toString() ?? '';
  return text.length < 8 ? text : text.substring(0, 8);
}

void _notice(BuildContext context, Object error) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(error.toString())),
  );
}

Future<void> _openUrl(BuildContext context, String value) async {
  final uri = Uri.tryParse(value.trim());
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
    _notice(context, context.helinkText('invalid_link'));
    return;
  }
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) _notice(context, context.helinkText('open_link_error'));
  } catch (e) {
    if (context.mounted) _notice(context, e);
  }
}

Future<Map<String, Map<String, dynamic>>> _profilesFor(Iterable<String> ids) async {
  final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
  if (unique.isEmpty) return {};
  final rows = await Supabase.instance.client
      .from('profiles')
      .select('id,display_name,username,avatar_url')
      .inFilter('id', unique);
  return {
    for (final row in List<Map<String, dynamic>>.from(rows))
      row['id'].toString(): row,
  };
}

class CommunityHubPage extends StatelessWidget {
  const CommunityHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context;
    final admin = Supabase.instance.client.auth.currentUser?.appMetadata['helink_role'] == 'admin';
    final items = <(String, IconData, Widget)>[
      ('connections', Icons.people_outline, const ConnectionsPage()),
      ('groups', Icons.groups_outlined, const GroupsPage()),
      ('testimonials', Icons.auto_stories_outlined, const TestimonialsPage()),
      ('mentorship', Icons.school_outlined, const MentorshipPage()),
      ('opportunities', Icons.work_outline, const OpportunitiesPage()),
      ('events', Icons.event_outlined, const CommunityEventsPage()),
      ('safety', Icons.shield_outlined, const SafetyPage()),
      ('notifications', Icons.notifications_outlined, const CommunityNotificationsPage()),
      if (admin) ('admin', Icons.admin_panel_settings_outlined, const AdminDashboardPage()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.helinkText('community')),
        actions: [
          IconButton(
            tooltip: strings.helinkText('language'),
            icon: const Icon(Icons.language),
            onPressed: () => _chooseLanguage(context),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final (label, icon, page) = items[index];
          return ListTile(
            leading: Icon(icon, color: _communityBlack),
            title: Text(strings.helinkText(label)),
            trailing: const Icon(Icons.chevron_right, color: _communityGrey),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => page),
            ),
          );
        },
      ),
    );
  }

  void _chooseLanguage(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (locale, label) in <(Locale, String)>[
            (const Locale('fr'), context.helinkText('french')),
            (const Locale('ht'), context.helinkText('creole')),
            (const Locale('en'), context.helinkText('english')),
          ])
            ListTile(
              title: Text(label),
              trailing: HelinkLocaleController.current.value == locale
                  ? const Icon(Icons.check, color: _communityBlue)
                  : null,
              onTap: () {
                HelinkLocaleController.current.value = locale;
                Navigator.pop(context);
              },
            ),
        ]),
      ),
    );
  }
}

class ConnectionsPage extends StatefulWidget {
  const ConnectionsPage({super.key});

  @override
  State<ConnectionsPage> createState() => _ConnectionsPageState();
}

class _ConnectionsPageState extends State<ConnectionsPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _matches = [];
  List<Map<String, dynamic>> _requests = [];
  List<Map<String, dynamic>> _connections = [];
  Map<String, Map<String, dynamic>> _profiles = {};
  bool _loading = true;
  bool _searching = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final values = await Future.wait([
        _communityRepo.connectionRequests(),
        _communityRepo.connections(),
      ]);
      final requestRows = values[0] as List<Map<String, dynamic>>;
      final connectionRows = values[1] as List<Map<String, dynamic>>;
      final ids = <String>{};
      for (final row in requestRows) {
        ids.add(row['requester_id'].toString());
        ids.add(row['recipient_id'].toString());
      }
      for (final row in connectionRows) {
        ids.add(row['user_low'].toString());
        ids.add(row['user_high'].toString());
      }
      final profiles = await _profilesFor(ids.where((id) => id != _communityRepo.userId));
      if (!mounted) return;
      setState(() {
        _requests = requestRows;
        _connections = connectionRows;
        _profiles = profiles;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _notice(context, e);
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    final id = ++_requestId;
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final term = _search.text.trim();
      if (term.isEmpty) {
        if (mounted && id == _requestId) setState(() => _matches = []);
        return;
      }
      setState(() => _searching = true);
      try {
        final rows = await _communityRepo.searchMembers(term);
        if (!mounted || id != _requestId) return;
        setState(() {
          _matches = rows;
          _searching = false;
        });
      } catch (e) {
        if (!mounted || id != _requestId) return;
        setState(() => _searching = false);
        _notice(context, e);
      }
    });
  }

  Future<void> _request(String id) async {
    try {
      await _communityRepo.requestConnection(id);
      await _load();
      if (mounted) _notice(context, context.helinkText('request_sent'));
    } catch (e) {
      if (mounted) _notice(context, e);
    }
  }

  Future<void> _setStatus(Map<String, dynamic> row, String status) async {
    try {
      await Supabase.instance.client
          .from('connection_requests')
          .update({'status': status})
          .eq('id', row['id']);
      await _load();
    } catch (e) {
      if (mounted) _notice(context, e);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = _communityRepo.userId;
    final received = _requests.where((r) => r['recipient_id'] == uid && r['status'] == 'pending');
    final sent = _requests.where((r) => r['requester_id'] == uid && r['status'] == 'pending');
    return Scaffold(
      appBar: AppBar(title: Text(context.helinkText('connections'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _search,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      labelText: context.helinkText('search_members'),
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(
                        borderSide: BorderSide(color: _communityBorder),
                      ),
                    ),
                  ),
                ),
                if (_searching) const LinearProgressIndicator(),
                ..._matches.map((member) {
                  final hasPending = _requests.any((r) =>
                      r['status'] == 'pending' &&
                      ((r['requester_id'] == uid && r['recipient_id'] == member['id']) ||
                          (r['recipient_id'] == uid && r['requester_id'] == member['id'])));
                  final connected = _connections.any((r) =>
                      (r['user_low'] == uid && r['user_high'] == member['id']) ||
                      (r['user_high'] == uid && r['user_low'] == member['id']));
                  return ListTile(
                    leading: _CommunityAvatar(member),
                    title: Text(_memberName(member)),
                    subtitle: Text('@${member['username'] ?? ''}'),
                    trailing: connected
                        ? const Icon(Icons.check, color: _communityBlue)
                        : hasPending
                            ? const Icon(Icons.hourglass_top, color: _communityGrey)
                            : TextButton(
                                onPressed: () => _request(member['id'].toString()),
                                child: Text(context.helinkText('send_request')),
                              ),
                  );
                }),
                _section(context.helinkText('received')),
                ...received.map((r) => _requestTile(r, incoming: true)),
                _section(context.helinkText('sent')),
                ...sent.map((r) => _requestTile(r, incoming: false)),
                _section('${context.helinkText('connections')} (${_connections.length})'),
                ..._connections.map((row) {
                  final other = row['user_low'] == uid ? row['user_high'] : row['user_low'];
                  final profile = _profiles[other.toString()];
                  return ListTile(
                    leading: _CommunityAvatar(profile),
                    title: Text(_memberName(profile)),
                    subtitle: profile == null ? Text(_shortId(other)) : Text('@${profile['username'] ?? ''}'),
                  );
                }),
                if (_requests.isEmpty && _connections.isEmpty && _matches.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(context.helinkText('empty'), textAlign: TextAlign.center),
                  ),
              ],
            ),
    );
  }

  Widget _requestTile(Map<String, dynamic> row, {required bool incoming}) {
    final id = incoming ? row['requester_id'].toString() : row['recipient_id'].toString();
    final profile = _profiles[id];
    return ListTile(
      leading: _CommunityAvatar(profile),
      title: Text(_memberName(profile)),
      subtitle: profile == null ? Text(_shortId(id)) : Text('@${profile['username'] ?? ''}'),
      trailing: incoming
          ? Wrap(children: [
              IconButton(tooltip: context.helinkText('accept'), onPressed: () => _setStatus(row, 'accepted'), icon: const Icon(Icons.check, color: _communityBlue)),
              IconButton(tooltip: context.helinkText('decline'), onPressed: () => _setStatus(row, 'declined'), icon: const Icon(Icons.close)),
            ])
          : TextButton(onPressed: () => _setStatus(row, 'cancelled'), child: Text(context.helinkText('cancel'))),
    );
  }
}

Widget _section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    );

class _CommunityAvatar extends StatelessWidget {
  const _CommunityAvatar(this.profile);
  final Map<String, dynamic>? profile;

  @override
  Widget build(BuildContext context) {
    final url = profile?['avatar_url']?.toString() ?? '';
    if (url.isNotEmpty) {
      return CircleAvatar(
        backgroundColor: _communityBorder,
        backgroundImage: NetworkImage(url),
        onBackgroundImageError: (_, __) {},
      );
    }
    final name = _memberName(profile);
    return CircleAvatar(
      backgroundColor: _communityBorder,
      child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
    );
  }
}

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key});

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  List<Map<String, dynamic>> _groups = [];
  Set<String> _memberGroups = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await _communityRepo.groups();
      final memberships = await Supabase.instance.client
          .from('group_members')
          .select('group_id')
          .eq('user_id', _communityRepo.userId);
      if (!mounted) return;
      setState(() {
        _groups = rows;
        _memberGroups = List<Map<String, dynamic>>.from(memberships)
            .map((r) => r['group_id'].toString())
            .toSet();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _notice(context, e);
    }
  }

  Future<void> _create() async {
    final name = TextEditingController();
    final description = TextEditingController();
    var private = false;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text('${context.helinkText('create')} ${context.helinkText('groups').toLowerCase()}'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: context.helinkText('title'))),
          TextField(controller: description, maxLines: 3, decoration: InputDecoration(labelText: context.helinkText('description'))),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.helinkText('private')),
            value: private,
            onChanged: (value) => setDialogState(() => private = value),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.helinkText('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.helinkText('create'))),
        ],
      )),
    );
    if (result == true && name.text.trim().isNotEmpty) {
      try {
        final row = await _communityRepo.createGroup(name: name.text, description: description.text, isPrivate: private);
        await _load();
        if (mounted) _open(row);
      } catch (e) {
        if (mounted) _notice(context, e);
      }
    }
    name.dispose();
    description.dispose();
  }

  Future<void> _join(Map<String, dynamic> group) async {
    try {
      if (group['is_private'] == true) {
        await Supabase.instance.client.from('group_join_requests').insert({
          'group_id': group['id'],
          'requester_id': _communityRepo.userId,
        });
        if (mounted) _notice(context, context.helinkText('access_request_sent'));
      } else {
        await Supabase.instance.client.from('group_members').insert({
          'group_id': group['id'],
          'user_id': _communityRepo.userId,
        });
        await _load();
      }
    } catch (e) {
      if (mounted) _notice(context, e);
    }
  }

  Future<void> _open(Map<String, dynamic> group) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => GroupDetailPage(group: group)));
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(context.helinkText('groups')),
          actions: [IconButton(tooltip: context.helinkText('create'), onPressed: _create, icon: const Icon(Icons.add))],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _groups.isEmpty
                ? Center(child: Text(context.helinkText('empty')))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(children: _groups.map((group) {
                      final id = group['id'].toString();
                      final member = _memberGroups.contains(id);
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.groups_outlined)),
                        title: Text(group['name'].toString()),
                        subtitle: Text((group['description']?.toString().isEmpty ?? true)
                            ? (group['is_private'] == true ? context.helinkText('private') : context.helinkText('public'))
                            : group['description'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: member
                            ? const Icon(Icons.chevron_right)
                            : TextButton(onPressed: () => _join(group), child: Text(context.helinkText('join'))),
                        onTap: member ? () => _open(group) : null,
                      );
                    }).toList()),
                  ),
      );
}

class GroupDetailPage extends StatefulWidget {
  const GroupDetailPage({super.key, required this.group});
  final Map<String, dynamic> group;

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  final _message = TextEditingController();
  final Map<String, Map<String, dynamic>> _byId = {};
  RealtimeChannel? _channel;
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _joinRequests = [];
  Map<String, Map<String, dynamic>> _profiles = {};
  String? _myRole;
  bool _loading = true;
  bool _sending = false;

  String get _groupId => widget.group['id'].toString();

  @override
  void initState() {
    super.initState();
    _load();
    final channel = Supabase.instance.client.channel('helink-group-$_groupId');
    _channel = channel;
    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'group_messages',
      filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'group_id', value: _groupId),
      callback: (payload) => _merge(Map<String, dynamic>.from(payload.newRecord)),
    ).subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) _load();
    });
  }

  Future<void> _load() async {
    try {
      final values = await Future.wait([
        Supabase.instance.client.from('group_messages').select().eq('group_id', _groupId).order('created_at', ascending: false).limit(200),
        Supabase.instance.client.from('group_members').select().eq('group_id', _groupId).order('joined_at').limit(200),
      ]);
      final members = List<Map<String, dynamic>>.from(values[1]);
      String? role;
      for (final member in members) {
        if (member['user_id'] == _communityRepo.userId) {
          role = member['role'].toString();
          break;
        }
      }
      final requests = (role == 'creator' || role == 'admin')
          ? await Supabase.instance.client.from('group_join_requests').select().eq('group_id', _groupId).eq('status', 'pending').order('created_at')
          : <Map<String, dynamic>>[];
      for (final row in List<Map<String, dynamic>>.from(values[0])) {
        final id = row['id']?.toString();
        if (id != null) _byId[id] = row;
      }
      final profiles = await _profilesFor([
        ...members.map((m) => m['user_id'].toString()),
        ...requests.map((r) => r['requester_id'].toString()),
      ]);
      if (!mounted) return;
      setState(() {
        _profiles = profiles;
        _messages = _byId.values.toList()..sort((a, b) => a['created_at'].toString().compareTo(b['created_at'].toString()));
        _members = members;
        _myRole = role;
        _joinRequests = List<Map<String, dynamic>>.from(requests);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _notice(context, e);
    }
  }

  void _merge(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    if (id == null) return;
    _byId[id] = {...?_byId[id], ...row};
    if (mounted) setState(() => _messages = _byId.values.toList()..sort((a, b) => a['created_at'].toString().compareTo(b['created_at'].toString())));
  }

  Future<void> _send() async {
    final text = _message.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Supabase.instance.client.from('group_messages').insert({
        'group_id': _groupId,
        'sender_id': _communityRepo.userId,
        'content': text,
      });
      _message.clear();
    } catch (e) {
      if (mounted) _notice(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _leave() async {
    try {
      await Supabase.instance.client.from('group_members').delete()
          .eq('group_id', _groupId).eq('user_id', _communityRepo.userId);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _notice(context, e);
    }
  }

  Future<void> _respondToJoinRequest(Map<String, dynamic> request, String status) async {
    try {
      await Supabase.instance.client.from('group_join_requests').update({'status': status}).eq('id', request['id']);
      await _load();
    } catch (e) { if (mounted) _notice(context, e); }
  }

  Future<void> _deleteGroup() async {
    try {
      await Supabase.instance.client.from('community_groups').delete().eq('id', _groupId);
      if (mounted) Navigator.pop(context);
    } catch (e) { if (mounted) _notice(context, e); }
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel));
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.group['name'].toString()),
          actions: [
            if (_myRole == 'creator') IconButton(tooltip: 'Supprimer le groupe', onPressed: _deleteGroup, icon: const Icon(Icons.delete_outline)),
            if (_myRole != 'creator') IconButton(tooltip: context.helinkText('leave'), onPressed: _leave, icon: const Icon(Icons.logout)),
          ],
        ),
        body: Column(children: [
          ExpansionTile(
            title: Text('${_members.length} membres'),
            children: _members.map((m) => ListTile(title: Text(_memberName(_profiles[m['user_id'].toString()])))).toList(),
          ),
          if (_joinRequests.isNotEmpty)
            ExpansionTile(
              title: Text('${context.helinkText('request_access')} (${_joinRequests.length})'),
              children: _joinRequests.map((request) => ListTile(
                title: Text(_memberName(_profiles[request['requester_id'].toString()])),
                trailing: Wrap(children: [
                  IconButton(tooltip: context.helinkText('accept'), onPressed: () => _respondToJoinRequest(request, 'accepted'), icon: const Icon(Icons.check, color: _communityBlue)),
                  IconButton(tooltip: context.helinkText('decline'), onPressed: () => _respondToJoinRequest(request, 'declined'), icon: const Icon(Icons.close)),
                ]),
              )).toList(),
            ),
          Expanded(child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(reverse: true, children: _messages.reversed.map((m) {
                  final mine = m['sender_id'] == _communityRepo.userId;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(maxWidth: 520),
                      decoration: BoxDecoration(
                        color: mine ? const Color(0xFFE4F1FF) : const Color(0xFFF1F1F1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(m['content'].toString()),
                    ),
                  );
                }).toList())),
          SafeArea(child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
            Expanded(child: TextField(controller: _message, maxLines: 4, minLines: 1, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Message du groupe'))),
            IconButton(onPressed: _sending ? null : _send, tooltip: 'Envoyer', icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send, color: _communityBlue)),
          ]))),
        ]),
      );
}

class TestimonialsPage extends StatefulWidget {
  const TestimonialsPage({super.key});
  @override
  State<TestimonialsPage> createState() => _TestimonialsPageState();
}

class _TestimonialsPageState extends State<TestimonialsPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final rows = await _communityRepo.testimonials();
      if (mounted) setState(() { _rows = rows; _loading = false; });
    } catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }

  Future<void> _create() async {
    final fields = <String, TextEditingController>{
      'title': TextEditingController(),
      'academic_path': TextEditingController(),
      'professional_experience': TextEditingController(),
      'achievements': TextEditingController(),
      'challenges': TextEditingController(),
      'advice': TextEditingController(),
    };
    final labels = [
      context.helinkText('title'),
      context.helinkText('academic_path'),
      context.helinkText('professional_experience'),
      context.helinkText('achievements'),
      context.helinkText('challenges'),
      context.helinkText('advice'),
    ];
    final keys = fields.keys.toList();
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(context.helinkText('testimonials')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < keys.length; i++) TextField(controller: fields[keys[i]], maxLines: i == 0 ? 1 : 3, decoration: InputDecoration(labelText: labels[i])),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.helinkText('cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.helinkText('submit')))],
    ));
    if (ok == true && fields['title']!.text.trim().isNotEmpty) {
      try {
        await Supabase.instance.client.from('alumni_testimonials').insert({
          'author_id': _communityRepo.userId,
          for (final entry in fields.entries) entry.key: entry.value.text.trim(),
        });
        await _load();
      } catch (e) { if (mounted) _notice(context, e); }
    }
    for (final field in fields.values) { field.dispose(); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.helinkText('testimonials')), actions: [IconButton(tooltip: context.helinkText('create'), onPressed: _create, icon: const Icon(Icons.add))]),
        body: _loading ? const Center(child: CircularProgressIndicator()) : _rows.isEmpty
            ? Center(child: Text(context.helinkText('empty')))
            : RefreshIndicator(onRefresh: _load, child: ListView(children: _rows.map((row) => Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                elevation: 0,
                shape: RoundedRectangleBorder(side: const BorderSide(color: _communityBorder), borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  title: Text(row['title'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(row['advice']?.toString().isNotEmpty == true ? row['advice'].toString() : row['professional_experience'].toString(), maxLines: 3, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(tooltip: context.helinkText('report'), onPressed: () => reportCommunityContent(context, 'testimonial', row['id'].toString()), icon: const Icon(Icons.flag_outlined)),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TestimonialDetailPage(testimonial: row))),
                ),
              )).toList())),
      );
}

class TestimonialDetailPage extends StatefulWidget {
  const TestimonialDetailPage({super.key, required this.testimonial});
  final Map<String, dynamic> testimonial;
  @override
  State<TestimonialDetailPage> createState() => _TestimonialDetailPageState();
}

class _TestimonialDetailPageState extends State<TestimonialDetailPage> {
  final _comment = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  Map<String, Map<String, dynamic>> _profiles = {};
  bool _liked = false;
  bool _loading = true;
  String get _id => widget.testimonial['id'].toString();

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final values = await Future.wait<Object?>([
        Supabase.instance.client.from('testimonial_comments').select().eq('testimonial_id', _id).order('created_at'),
        Supabase.instance.client.from('testimonial_reactions').select('user_id').eq('testimonial_id', _id).eq('user_id', _communityRepo.userId).maybeSingle(),
      ]);
      final comments = List<Map<String, dynamic>>.from(values[0] as Iterable);
      final profiles = await _profilesFor(comments.map((c) => c['author_id'].toString()));
      if (mounted) setState(() { _comments = comments; _profiles = profiles; _liked = values[1] != null; _loading = false; });
    } catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }
  Future<void> _send() async {
    final text = _comment.text.trim(); if (text.isEmpty) return;
    try {
      await Supabase.instance.client.from('testimonial_comments').insert({'testimonial_id': _id, 'author_id': _communityRepo.userId, 'content': text});
      _comment.clear(); await _load();
    } catch (e) { if (mounted) _notice(context, e); }
  }
  Future<void> _react() async {
    try {
      if (_liked) {
        await Supabase.instance.client.from('testimonial_reactions').delete().eq('testimonial_id', _id).eq('user_id', _communityRepo.userId);
      } else {
        await Supabase.instance.client.from('testimonial_reactions').insert({'testimonial_id': _id, 'user_id': _communityRepo.userId, 'reaction': 'inspiring'});
      }
      if (mounted) setState(() => _liked = !_liked);
    } catch (e) { if (mounted) _notice(context, e); }
  }
  @override
  void dispose() { _comment.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.testimonial['title'].toString()), actions: [
          IconButton(tooltip: context.helinkText(_liked ? 'remove_reaction' : 'react'), onPressed: _react, icon: Icon(_liked ? Icons.favorite : Icons.favorite_border, color: _liked ? Colors.red : _communityBlack)),
          IconButton(tooltip: context.helinkText('report'), onPressed: () => reportCommunityContent(context, 'testimonial', _id), icon: const Icon(Icons.flag_outlined)),
        ]),
        body: Column(children: [
          Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(16), children: [
            for (final (key, label) in <(String, String)>[
              ('academic_path', context.helinkText('academic_path')), ('professional_experience', context.helinkText('professional_experience')), ('achievements', context.helinkText('achievements')), ('challenges', context.helinkText('challenges')), ('advice', context.helinkText('advice')),
            ]) if (widget.testimonial[key]?.toString().trim().isNotEmpty == true) ...[
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
              Padding(padding: const EdgeInsets.only(top: 4, bottom: 12), child: Text(widget.testimonial[key].toString())),
            ],
            _section(context.helinkText('comments')),
            if (_comments.isEmpty) Text(context.helinkText('empty')),
            ..._comments.map((c) => ListTile(dense: true, title: Text(_memberName(_profiles[c['author_id'].toString()])), subtitle: Text(c['content'].toString()))),
          ])),
          SafeArea(child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [Expanded(child: TextField(controller: _comment, decoration: InputDecoration(border: const OutlineInputBorder(), hintText: context.helinkText('comment')))), IconButton(onPressed: _send, tooltip: context.helinkText('send_request'), icon: const Icon(Icons.send, color: _communityBlue))]))),
        ]),
      );
}

class MentorshipPage extends StatefulWidget {
  const MentorshipPage({super.key});
  @override
  State<MentorshipPage> createState() => _MentorshipPageState();
}

class _MentorshipPageState extends State<MentorshipPage> {
  List<Map<String, dynamic>> _mentors = [];
  List<Map<String, dynamic>> _requests = [];
  Map<String, Map<String, dynamic>> _profiles = {};
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final values = await Future.wait([_communityRepo.mentorProfiles(), _communityRepo.mentorshipRequests()]);
      final mentors = values[0] as List<Map<String, dynamic>>;
      final requests = values[1] as List<Map<String, dynamic>>;
      final ids = <String>{...mentors.map((m) => m['user_id'].toString())};
      for (final r in requests) { ids.add(r['mentor_id'].toString()); ids.add(r['mentee_id'].toString()); }
      final profiles = await _profilesFor(ids);
      if (mounted) setState(() { _mentors = mentors; _requests = requests; _profiles = profiles; _loading = false; });
    } catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }

  Future<void> _offer() async {
    final domains = TextEditingController();
    final intro = TextEditingController();
    final on = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(context.helinkText('mentor_offer')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: domains, decoration: InputDecoration(labelText: context.helinkText('domains'))),
        TextField(controller: intro, maxLines: 3, decoration: InputDecoration(labelText: context.helinkText('introduction'))),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.helinkText('cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.helinkText('save')))],
    ));
    if (on == true) {
      try {
        await Supabase.instance.client.from('mentor_profiles').upsert({
          'user_id': _communityRepo.userId,
          'domains': domains.text.split(',').map((d) => d.trim()).where((d) => d.isNotEmpty).toList(),
          'introduction': intro.text.trim(),
          'accepting_requests': true,
        }, onConflict: 'user_id');
        await _load();
      } catch (e) { if (mounted) _notice(context, e); }
    }
    domains.dispose(); intro.dispose();
  }

  Future<void> _requestMentor(String mentorId) async {
    final domain = TextEditingController();
    final intro = TextEditingController();
    final send = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(context.helinkText('request_mentor')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: domain, decoration: InputDecoration(labelText: context.helinkText('study_domain'))),
        TextField(controller: intro, maxLines: 3, decoration: InputDecoration(labelText: context.helinkText('goal'))),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.helinkText('cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.helinkText('submit')))],
    ));
    if (send == true && domain.text.trim().isNotEmpty) {
      try {
        await Supabase.instance.client.from('mentorship_requests').insert({
          'mentor_id': mentorId, 'mentee_id': _communityRepo.userId,
          'domain': domain.text.trim(), 'introduction': intro.text.trim(),
        });
        await _load();
      } catch (e) { if (mounted) _notice(context, e); }
    }
    domain.dispose(); intro.dispose();
  }

  Future<void> _transition(Map<String, dynamic> request, String status) async {
    try {
      await Supabase.instance.client.from('mentorship_requests').update({'status': status}).eq('id', request['id']);
      await _load();
    } catch (e) { if (mounted) _notice(context, e); }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _communityRepo.userId;
    return Scaffold(
      appBar: AppBar(title: Text(context.helinkText('mentorship')), actions: [IconButton(tooltip: context.helinkText('mentor_offer'), onPressed: _offer, icon: const Icon(Icons.volunteer_activism_outlined))]),
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(children: [
        _section(context.helinkText('mentor_available')),
        if (_mentors.isEmpty) Padding(padding: const EdgeInsets.all(18), child: Text(context.helinkText('empty'))),
        ..._mentors.map((mentor) {
          final id = mentor['user_id'].toString();
          return ListTile(
            leading: _CommunityAvatar(_profiles[id]),
            title: Text(_memberName(_profiles[id])),
            subtitle: Text('${(mentor['domains'] as List? ?? const []).join(', ')}\n${mentor['introduction'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis),
            trailing: id == uid ? const Icon(Icons.person) : TextButton(onPressed: () => _requestMentor(id), child: Text(context.helinkText('ask'))),
          );
        }),
        _section(context.helinkText('mentorship_requests')),
        if (_requests.isEmpty) Padding(padding: const EdgeInsets.all(18), child: Text(context.helinkText('empty'))),
        ..._requests.map((r) {
          final incoming = r['mentor_id'] == uid;
          final otherId = incoming ? r['mentee_id'].toString() : r['mentor_id'].toString();
          final status = r['status'].toString();
          return ListTile(
            leading: _CommunityAvatar(_profiles[otherId]),
            title: Text('${_memberName(_profiles[otherId])} · ${r['domain']}'),
            subtitle: Text('${r['introduction'] ?? ''}\n$status'),
            trailing: incoming && status == 'pending'
                ? Wrap(children: [
                    IconButton(tooltip: context.helinkText('accept'), onPressed: () => _transition(r, 'accepted'), icon: const Icon(Icons.check, color: _communityBlue)),
                    IconButton(tooltip: context.helinkText('decline'), onPressed: () => _transition(r, 'declined'), icon: const Icon(Icons.close)),
                  ])
                    : !incoming && status == 'pending'
                    ? TextButton(onPressed: () => _transition(r, 'cancelled'), child: Text(context.helinkText('cancel')))
                    : status == 'accepted'
                        ? TextButton(onPressed: () => _transition(r, 'completed'), child: Text(context.helinkText('complete')))
                    : Text(status),
          );
        }),
      ]),
    );
  }
}

class OpportunitiesPage extends StatefulWidget {
  const OpportunitiesPage({super.key});
  @override
  State<OpportunitiesPage> createState() => _OpportunitiesPageState();
}

class _OpportunitiesPageState extends State<OpportunitiesPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final rows = await _communityRepo.opportunities(); if (mounted) setState(() { _rows = rows; _loading = false; }); }
    catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }
  Future<void> _create() async {
    final title = TextEditingController(); final description = TextEditingController();
    final organization = TextEditingController(); final url = TextEditingController();
    final deadlineText = TextEditingController();
    DateTime? deadline;
    String category = 'scholarship';
    final submit = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      title: Text(context.helinkText('opportunities')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: InputDecoration(labelText: context.helinkText('title'))),
        DropdownButtonFormField<String>(value: category, decoration: InputDecoration(labelText: context.helinkText('category')), items: [
          DropdownMenuItem(value: 'scholarship', child: Text(context.helinkText('scholarship'))),
          DropdownMenuItem(value: 'internship', child: Text(context.helinkText('internship'))),
          DropdownMenuItem(value: 'job', child: Text(context.helinkText('job'))),
          DropdownMenuItem(value: 'training', child: Text(context.helinkText('training'))),
          DropdownMenuItem(value: 'program', child: Text(context.helinkText('program'))),
          DropdownMenuItem(value: 'other', child: Text(context.helinkText('other'))),
        ], onChanged: (value) => setDialogState(() => category = value ?? category)),
        TextField(controller: description, maxLines: 4, decoration: InputDecoration(labelText: context.helinkText('description'))),
        TextField(controller: organization, decoration: InputDecoration(labelText: context.helinkText('organization'))),
        TextField(controller: deadlineText, readOnly: true, decoration: InputDecoration(labelText: context.helinkText('deadline'), suffixIcon: const Icon(Icons.calendar_month)), onTap: () async {
          final date = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 3650)));
          if (date != null) { deadline = date; deadlineText.text = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'; }
        }),
        TextField(controller: url, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: context.helinkText('link'))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.helinkText('cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.helinkText('submit')))],
    )));
    if (submit == true && title.text.trim().isNotEmpty && description.text.trim().isNotEmpty) {
      try {
        await Supabase.instance.client.from('opportunities').insert({
          'author_id': _communityRepo.userId, 'title': title.text.trim(), 'description': description.text.trim(),
          'category': category, 'organization': organization.text.trim(), 'external_url': url.text.trim().isEmpty ? null : url.text.trim(),
          'deadline': deadline?.toUtc().toIso8601String(),
        });
        await _load();
      } catch (e) { if (mounted) _notice(context, e); }
    }
    title.dispose(); description.dispose(); organization.dispose(); url.dispose(); deadlineText.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.helinkText('opportunities')), actions: [IconButton(tooltip: context.helinkText('create'), onPressed: _create, icon: const Icon(Icons.add))]),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _rows.isEmpty ? Center(child: Text(context.helinkText('empty'))) : RefreshIndicator(onRefresh: _load, child: ListView(children: _rows.map((r) => ListTile(
      title: Text(r['title'].toString()), subtitle: Text('${r['category']} · ${r['organization']} · ${_shortId(r['author_id'])}\n${r['deadline'] ?? ''}\n${r['description']}', maxLines: 4, overflow: TextOverflow.ellipsis),
      trailing: Wrap(children: [
        if (r['external_url']?.toString().isNotEmpty == true)
          IconButton(tooltip: context.helinkText('open_link'), onPressed: () => _openUrl(context, r['external_url'].toString()), icon: const Icon(Icons.open_in_new)),
        IconButton(tooltip: context.helinkText('report'), onPressed: () => reportCommunityContent(context, 'opportunity', r['id'].toString()), icon: const Icon(Icons.flag_outlined)),
      ]),
    )).toList())),
  );
}

class CommunityEventsPage extends StatefulWidget {
  const CommunityEventsPage({super.key});
  @override
  State<CommunityEventsPage> createState() => _CommunityEventsPageState();
}

class _CommunityEventsPageState extends State<CommunityEventsPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final rows = await _communityRepo.events(); if (mounted) setState(() { _rows = rows; _loading = false; }); }
    catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }
  Future<void> _create() async {
    final title = TextEditingController(); final description = TextEditingController();
    final organization = TextEditingController(); final location = TextEditingController(); final url = TextEditingController();
    final dateText = TextEditingController();
    DateTime? startsAt;
    String kind = 'event';
    final submit = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      title: Text(context.helinkText('events')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(value: kind, items: [DropdownMenuItem(value: 'event', child: Text(context.helinkText('community_event'))), DropdownMenuItem(value: 'announcement', child: Text(context.helinkText('community_announcement')))], onChanged: (v) => setDialogState(() => kind = v ?? kind)),
        TextField(controller: title, decoration: InputDecoration(labelText: context.helinkText('title'))),
        TextField(controller: description, maxLines: 4, decoration: InputDecoration(labelText: context.helinkText('description'))),
        TextField(controller: organization, decoration: InputDecoration(labelText: context.helinkText('organization'))),
        TextField(controller: location, decoration: InputDecoration(labelText: context.helinkText('location'))),
        TextField(controller: url, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: context.helinkText('link'))),
        TextField(controller: dateText, readOnly: true, decoration: InputDecoration(labelText: context.helinkText('starts_at'), suffixIcon: const Icon(Icons.calendar_month)), onTap: () async {
          final date = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 3650)));
          if (date == null || !context.mounted) return;
          final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
          if (time == null) return;
          startsAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
          dateText.text = startsAt!.toLocal().toString();
        }),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.helinkText('cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.helinkText('submit')))],
    )));
    if (submit == true && title.text.trim().isNotEmpty && description.text.trim().isNotEmpty) {
      try {
        await Supabase.instance.client.from('community_events').insert({
          'author_id': _communityRepo.userId, 'kind': kind, 'title': title.text.trim(),
          'description': description.text.trim(), 'organization': organization.text.trim(),
          'location': location.text.trim(), 'external_url': url.text.trim().isEmpty ? null : url.text.trim(),
          'starts_at': startsAt?.toUtc().toIso8601String(),
        });
        await _load();
      } catch (e) { if (mounted) _notice(context, e); }
    }
    title.dispose(); description.dispose(); organization.dispose(); location.dispose(); url.dispose(); dateText.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.helinkText('events')), actions: [IconButton(tooltip: context.helinkText('create'), onPressed: _create, icon: const Icon(Icons.add))]),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _rows.isEmpty ? Center(child: Text(context.helinkText('empty'))) : RefreshIndicator(onRefresh: _load, child: ListView(children: _rows.map((r) => ListTile(
      leading: Icon(r['kind'] == 'event' ? Icons.event : Icons.campaign_outlined),
      title: Text(r['title'].toString()), subtitle: Text('${r['kind']} · ${r['organization']} · ${_shortId(r['author_id'])}\n${r['location']} · ${r['starts_at'] ?? ''}\n${r['description']}', maxLines: 4, overflow: TextOverflow.ellipsis),
      trailing: Wrap(children: [
        if (r['external_url']?.toString().isNotEmpty == true)
          IconButton(tooltip: context.helinkText('open_link'), onPressed: () => _openUrl(context, r['external_url'].toString()), icon: const Icon(Icons.open_in_new)),
        IconButton(tooltip: context.helinkText('report'), onPressed: () => reportCommunityContent(context, 'event', r['id'].toString()), icon: const Icon(Icons.flag_outlined)),
      ]),
    )).toList())),
  );
}

class SafetyPage extends StatefulWidget {
  const SafetyPage({super.key});
  @override
  State<SafetyPage> createState() => _SafetyPageState();
}

class _SafetyPageState extends State<SafetyPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _matches = [];
  List<Map<String, dynamic>> _blocks = [];
  bool _loading = true;
  int _requestId = 0;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final blocks = await _communityRepo.blocks();
      final profiles = await _profilesFor(blocks.map((b) => b['blocked_id'].toString()));
      if (mounted) setState(() { _blocks = blocks.map((b) => {...b, 'profile': profiles[b['blocked_id'].toString()]}).toList(); _loading = false; });
    } catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }
  void _searchChanged(String _) {
    _debounce?.cancel(); final request = ++_requestId;
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final term = _search.text.trim();
      if (term.isEmpty) { if (mounted && request == _requestId) setState(() => _matches = []); return; }
      try {
        final rows = await _communityRepo.searchMembers(term);
        if (mounted && request == _requestId) setState(() => _matches = rows);
      } catch (e) { if (mounted && request == _requestId) _notice(context, e); }
    });
  }
  Future<void> _block(String id) async {
    try {
      await Supabase.instance.client.from('member_blocks').insert({'blocker_id': _communityRepo.userId, 'blocked_id': id});
      await _load();
      if (mounted) _notice(context, context.helinkText('member_blocked'));
    } catch (e) { if (mounted) _notice(context, e); }
  }
  Future<void> _unblock(String id) async {
    try {
      await Supabase.instance.client.from('member_blocks').delete().eq('blocker_id', _communityRepo.userId).eq('blocked_id', id);
      await _load();
    } catch (e) { if (mounted) _notice(context, e); }
  }
  @override
  void dispose() { _debounce?.cancel(); _search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.helinkText('safety'))),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(controller: _search, onChanged: _searchChanged, decoration: InputDecoration(labelText: context.helinkText('search_members'), prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()))),
      ..._matches.map((p) => ListTile(
        leading: _CommunityAvatar(p), title: Text(_memberName(p)), subtitle: Text('@${p['username'] ?? ''}'),
        trailing: Wrap(children: [
          IconButton(tooltip: context.helinkText('report'), onPressed: () => reportCommunityContent(context, 'profile', p['id'].toString()), icon: const Icon(Icons.flag_outlined)),
          IconButton(tooltip: context.helinkText('block'), onPressed: () => _block(p['id'].toString()), icon: const Icon(Icons.block_outlined)),
        ]),
      )),
      _section('${context.helinkText('block')}s'),
      if (_blocks.isEmpty) Padding(padding: const EdgeInsets.all(18), child: Text(context.helinkText('empty'))),
      ..._blocks.map((b) => ListTile(
        leading: _CommunityAvatar(b['profile'] as Map<String, dynamic>?),
        title: Text(_memberName(b['profile'] as Map<String, dynamic>?)),
        subtitle: b['profile'] == null ? Text(_shortId(b['blocked_id'])) : null,
        trailing: TextButton(onPressed: () => _unblock(b['blocked_id'].toString()), child: Text(context.helinkText('unblock'))),
      )),
    ]),
  );
}

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});
  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  List<Map<String, dynamic>> _reports = [];
  int _members = 0;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    if (Supabase.instance.client.auth.currentUser?.appMetadata['helink_role'] != 'admin') {
      _loading = false;
      return;
    }
    _load();
  }
  Future<void> _load() async {
    try {
      final values = await Future.wait<Object?>([
        _communityRepo.reports(),
        Supabase.instance.client.from('profiles').select('id').count(),
      ]);
      if (mounted) setState(() { _reports = List<Map<String, dynamic>>.from(values[0] as Iterable); _members = values[1] as int; _loading = false; });
    } catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }
  Future<void> _resolve(Map<String, dynamic> row, String status, String action) async {
    try {
      if (action != 'dismiss') {
        await Supabase.instance.client.from('moderation_actions').insert({
          'moderator_id': _communityRepo.userId,
          'target_type': row['target_type'],
          'target_id': row['target_id'],
          'action': action,
          'reason': '${row['reason']}: ${row['details'] ?? ''}',
        });
      }
      await Supabase.instance.client.from('content_reports').update({
        'status': status,
        'moderator_id': _communityRepo.userId,
        'resolution': action == 'dismiss' ? 'Signalement examiné et classé.' : 'Action de modération : $action',
        'resolved_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', row['id']);
      await _load();
    } catch (e) { if (mounted) _notice(context, e); }
  }
  @override
  Widget build(BuildContext context) {
    if (Supabase.instance.client.auth.currentUser?.appMetadata['helink_role'] != 'admin') {
      return Scaffold(appBar: AppBar(title: Text(context.helinkText('admin'))), body: Center(child: Text(context.helinkText('admin_only'))));
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.helinkText('admin'))),
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(children: [
        ListTile(leading: const Icon(Icons.people_outline), title: Text(context.helinkText('visible_members')), trailing: Text('$_members')),
        _section(context.helinkText('reports')),
        if (_reports.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(context.helinkText('empty'))),
        ..._reports.map((r) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), elevation: 0,
          shape: RoundedRectangleBorder(side: const BorderSide(color: _communityBorder), borderRadius: BorderRadius.circular(10)),
          child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r['target_type']} · ${r['reason']} · ${r['status']}', style: const TextStyle(fontWeight: FontWeight.bold)),
            if (r['details']?.toString().isNotEmpty == true) Text(r['details'].toString()),
            Wrap(alignment: WrapAlignment.end, children: [
              TextButton(onPressed: () => _resolve(r, 'dismissed', 'dismiss'), child: Text(context.helinkText('dismiss_report'))),
              TextButton(onPressed: () => _resolve(r, 'actioned', 'hide'), child: Text(context.helinkText('hide'))),
              TextButton(onPressed: () => _resolve(r, 'actioned', 'restore'), child: Text(context.helinkText('restore'))),
              TextButton(onPressed: () => _resolve(r, 'actioned', 'warn'), child: Text(context.helinkText('warn'))),
            ]),
          ])),
        )),
      ]),
    );
  }
}

class CommunityNotificationsPage extends StatefulWidget {
  const CommunityNotificationsPage({super.key});
  @override
  State<CommunityNotificationsPage> createState() => _CommunityNotificationsPageState();
}

class _CommunityNotificationsPageState extends State<CommunityNotificationsPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  RealtimeChannel? _channel;
  Timer? _reloadTimer;
  @override
  void initState() {
    super.initState();
    _load();
    final channel = Supabase.instance.client.channel('helink-platform-notifications-${_communityRepo.userId}');
    _channel = channel;
    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'platform_notifications',
      filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'recipient_id', value: _communityRepo.userId),
      callback: (_) {
        _reloadTimer?.cancel();
        _reloadTimer = Timer(const Duration(milliseconds: 250), _load);
      },
    ).subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) _load();
    });
  }
  Future<void> _load() async {
    try { final rows = await _communityRepo.platformNotifications(); if (mounted) setState(() { _rows = rows; _loading = false; }); }
    catch (e) { if (mounted) { setState(() => _loading = false); _notice(context, e); } }
  }
  Future<void> _markRead(Map<String, dynamic> row) async {
    if (row['read_at'] != null) return;
    try {
      await Supabase.instance.client.from('platform_notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()}).eq('id', row['id']);
      await _load();
    } catch (e) { if (mounted) _notice(context, e); }
  }
  @override
  void dispose() {
    _reloadTimer?.cancel();
    final channel = _channel;
    if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel));
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.helinkText('notifications'))),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _rows.isEmpty ? Center(child: Text(context.helinkText('empty'))) : RefreshIndicator(onRefresh: _load, child: ListView(children: _rows.map((row) => ListTile(
      tileColor: row['read_at'] == null ? const Color(0xFFF0F7FF) : Colors.white,
      leading: row['read_at'] == null ? const Icon(Icons.circle, size: 10, color: _communityBlue) : const Icon(Icons.notifications_none),
      title: Text(row['kind'].toString().replaceAll('_', ' ')), subtitle: Text(row['created_at'].toString()), onTap: () => _markRead(row),
    )).toList())),
  );
}

Future<void> reportCommunityContent(BuildContext context, String type, String id) async {
  final details = TextEditingController();
  String reason = 'inappropriate';
  final send = await showDialog<bool>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
    title: Text(context.helinkText('report')),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(value: reason, items: [
        DropdownMenuItem(value: 'inappropriate', child: Text(context.helinkText('inappropriate'))),
        DropdownMenuItem(value: 'spam', child: Text(context.helinkText('spam'))),
        DropdownMenuItem(value: 'fraud', child: Text(context.helinkText('fraud'))),
        DropdownMenuItem(value: 'other', child: Text(context.helinkText('other'))),
      ], onChanged: (value) => setDialogState(() => reason = value ?? reason)),
      TextField(controller: details, maxLines: 3, decoration: InputDecoration(labelText: context.helinkText('description'))),
    ]),
    actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.helinkText('cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.helinkText('submit')))],
  )));
  if (send == true) {
    try {
      await Supabase.instance.client.from('content_reports').insert({
        'reporter_id': _communityRepo.userId,
        'target_type': type,
        'target_id': id,
        'reason': reason,
        'details': details.text.trim(),
      });
      if (context.mounted) _notice(context, context.helinkText('report_sent'));
    } catch (e) { if (context.mounted) _notice(context, e); }
  }
  details.dispose();
}
