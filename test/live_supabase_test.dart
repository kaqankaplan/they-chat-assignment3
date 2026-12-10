import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const enabled = bool.fromEnvironment('RUN_LIVE_TEST');
  test(
    'Two users exchange messages and database permissions are enforced',
    () async {
      const url = String.fromEnvironment('SUPABASE_URL');
      const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
      final a = SupabaseClient(url, key);
      final b = SupabaseClient(url, key);
      final guest = SupabaseClient(url, key);
      addTearDown(() async {
        await a.dispose();
        await b.dispose();
        await guest.dispose();
      });
      await a.auth.signInAnonymously();
      await b.auth.signInAnonymously();
      expect(a.auth.currentUser!.id, isNot(b.auth.currentUser!.id));

      final marker =
          'Assignment3-live-${DateTime.now().microsecondsSinceEpoch}';
      final initialA = Completer<void>();
      final initialB = Completer<void>();
      final receivedA = Completer<void>();
      final receivedB = Completer<void>();
      final subscriptionA = a
          .from('messages')
          .stream(primaryKey: ['id'])
          .listen(
            (rows) {
              if (!initialA.isCompleted) initialA.complete();
              if (rows.any((row) => row['text'] == '$marker B') &&
                  !receivedA.isCompleted) {
                receivedA.complete();
              }
            },
            onError: (Object e, StackTrace s) {
              if (!receivedA.isCompleted) receivedA.completeError(e, s);
            },
          );
      final subscriptionB = b
          .from('messages')
          .stream(primaryKey: ['id'])
          .listen(
            (rows) {
              if (!initialB.isCompleted) initialB.complete();
              if (rows.any((row) => row['text'] == '$marker A') &&
                  !receivedB.isCompleted) {
                receivedB.complete();
              }
            },
            onError: (Object e, StackTrace s) {
              if (!receivedB.isCompleted) receivedB.completeError(e, s);
            },
          );
      addTearDown(() async {
        await subscriptionA.cancel();
        await subscriptionB.cancel();
      });
      await Future.wait([
        initialA.future,
        initialB.future,
      ]).timeout(const Duration(seconds: 20));
      // Allow the WebSocket subscription to finish after the initial REST snapshot.
      await Future<void>.delayed(const Duration(seconds: 2));
      final messageA = await a
          .from('messages')
          .insert({
            'text': '$marker A',
            'sender_name': 'Test A',
            'sender_id': a.auth.currentUser!.id,
          })
          .select()
          .single();
      await receivedB.future.timeout(const Duration(seconds: 20));
      final messageB = await b
          .from('messages')
          .insert({
            'text': '$marker B',
            'sender_name': 'Test B',
            'sender_id': b.auth.currentUser!.id,
          })
          .select()
          .single();
      await receivedA.future.timeout(const Duration(seconds: 20));
      expect(
        await b.from('messages').select().eq('id', messageA['id']),
        hasLength(1),
      );
      expect(
        await a.from('messages').select().eq('id', messageB['id']),
        hasLength(1),
      );

      await expectLater(
        guest.from('messages').select(),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        a.from('messages').insert({
          'text': 'Spoofed',
          'sender_name': 'Test',
          'sender_id': b.auth.currentUser!.id,
        }),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        a.from('messages').insert({
          'text': '   ',
          'sender_name': 'Test',
          'sender_id': a.auth.currentUser!.id,
        }),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        a.from('messages').update({'text': 'Changed'}).eq('id', messageA['id']),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        a.from('messages').delete().eq('id', messageA['id']),
        throwsA(isA<PostgrestException>()),
      );
      // The two test messages remain visible until removed by the project owner.
    },
    skip: !enabled,
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
