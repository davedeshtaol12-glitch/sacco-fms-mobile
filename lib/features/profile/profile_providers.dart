import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../auth/data/auth_models.dart';

final memberProvider = FutureProvider.autoDispose<MemberSummary>((ref) => ref.watch(authRepositoryProvider).me());
final devicesProvider = FutureProvider.autoDispose<List<MyDevice>>((ref) => ref.watch(authRepositoryProvider).devices());
