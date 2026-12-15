import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_error.dart';
import '../models/app_notification.dart';
import '../services/supabase_service.dart';

/// Repository for user notifications in `public.notifications`.
class NotificationsRepository {
  const NotificationsRepository(this._supabaseService);

  final SupabaseService _supabaseService;

  Future<List<AppNotification>> fetchNotifications() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) {
      return const <AppNotification>[];
    }

    try {
      final rows = await client
          .from('notifications')
          .select('id,title,message,notification_type,is_read,created_at')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(50);

      return rows
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to load notifications.', cause: error);
    }
  }

  Future<int> fetchUnreadCount() async {
    final client = _supabaseService.clientOrNull;
    final user = _supabaseService.currentUser;
    if (client == null || user == null) return 0;

    try {
      final response = await client
          .from('notifications')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_read', false)
          .count(CountOption.exact);
      return response.count;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markAsRead(String notificationId) async {
    final client = _supabaseService.requireClient;
    try {
      await client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId.trim());
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to update notification.', cause: error);
    }
  }

  Future<void> markAllAsRead() async {
    final client = _supabaseService.requireClient;
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      await client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);
    } on PostgrestException catch (error) {
      throw AppError.fromBackendMessage(
        error.message,
        code: error.code,
        cause: error,
      );
    } catch (error) {
      throw AppError('Unable to mark notifications read.', cause: error);
    }
  }
}
