import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access for the new community features. Database policies remain
/// authoritative; this class never uses a service-role credential.
class CommunityRepository {
  CommunityRepository(this.client);

  final SupabaseClient client;

  String get userId => client.auth.currentUser!.id;

  String _escapeLike(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  String _quote(String value) =>
      '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

  Future<List<Map<String, dynamic>>> searchMembers(String value) async {
    final term = value.trim();
    if (term.isEmpty) return [];
    final pattern = _quote('%${_escapeLike(term)}%');
    final rows = await client
        .from('profiles')
        .select('id,display_name,username,avatar_url')
        .neq('id', userId)
        .or('display_name.ilike.$pattern,username.ilike.$pattern')
        .order('display_name')
        .limit(30);
    final hiddenIds = List<dynamic>.from(await client.rpc(
      'helink_hidden_content_ids',
      params: {'p_type': 'profile'},
    )).map((id) => id.toString()).toSet();
    final blockedIds = List<dynamic>.from(
      await client.rpc('helink_my_blocked_member_ids'),
    ).map((id) => id.toString()).toSet();
    return List<Map<String, dynamic>>.from(rows)
        .where((row) =>
            !hiddenIds.contains(row['id'].toString()) &&
            !blockedIds.contains(row['id'].toString()))
        .toList();
  }

  Future<List<Map<String, dynamic>>> connectionRequests() async {
    final rows = await client
        .from('connection_requests')
        .select()
        .or('requester_id.eq.$userId,recipient_id.eq.$userId')
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> connections() async {
    final rows = await client
        .from('member_connections')
        .select()
        .or('user_low.eq.$userId,user_high.eq.$userId')
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> requestConnection(String recipientId) async {
    await client.from('connection_requests').insert({
      'requester_id': userId,
      'recipient_id': recipientId,
      'status': 'pending',
    });
  }

  Future<List<Map<String, dynamic>>> groups() async {
    final rows = await client
        .from('community_groups')
        .select()
        .isFilter('archived_at', null)
        .order('created_at', ascending: false)
        .limit(100);
    final private = await client.rpc('helink_discoverable_private_groups');
    return [
      ...List<Map<String, dynamic>>.from(rows),
      // Les administrateurs voient déjà ces groupes dans la première requête.
      ...List<Map<String, dynamic>>.from(private).where(
        (group) => !rows.any((row) => row['id'] == group['id']),
      ),
    ];
  }

  Future<Map<String, dynamic>> createGroup({
    required String name,
    required String description,
    required bool isPrivate,
  }) async {
    final row = await client
        .from('community_groups')
        .insert({
          'creator_id': userId,
          'name': name.trim(),
          'description': description.trim(),
          'is_private': isPrivate,
        })
        .select()
        .single();
    return Map<String, dynamic>.from(row);
  }

  Future<List<Map<String, dynamic>>> testimonials() async {
    final rows = await client
        .from('alumni_testimonials')
        .select()
        .order('created_at', ascending: false)
        .limit(50);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> mentorProfiles() async {
    final rows = await client
        .from('mentor_profiles')
        .select()
        .eq('accepting_requests', true)
        .order('updated_at', ascending: false)
        .limit(50);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> mentorshipRequests() async {
    final rows = await client
        .from('mentorship_requests')
        .select()
        .or('mentor_id.eq.$userId,mentee_id.eq.$userId')
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> opportunities() async {
    final rows = await client
        .from('opportunities')
        .select()
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> events() async {
    final rows = await client
        .from('community_events')
        .select()
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> reports() async {
    final rows = await client
        .from('content_reports')
        .select()
        .order('created_at', ascending: true)
        .limit(200);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> blocks() async {
    final rows = await client
        .from('member_blocks')
        .select()
        .eq('blocker_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> platformNotifications() async {
    final rows = await client
        .from('platform_notifications')
        .select()
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }
}
