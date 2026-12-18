import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

class Characters extends Table {
  TextColumn get id => text()();
  TextColumn get credentialId => text()();
  TextColumn get name => text()();
  TextColumn get config => text()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

/// The local projection of the service's characters, one partition per account
/// (PRD §22.2 角色缓存：服务端角色 ID、名称、persona、开场白、音色、形象资产 ID
/// 与状态、revision; ID-03). The service row is the authority; rows here are a
/// cache and are only written from answers the service confirmed.
@DataClassName('HostedCharacterRow')
class HostedCharacters extends Table {
  /// The account the character belongs to. Everything is partitioned by it.
  TextColumn get accountId => text()();

  /// The service's character id, stable across image, voice and asset rebuilds
  /// (ID-02). The client never mints one.
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get summary => text()();
  TextColumn get prompt => text()();
  TextColumn get openingPrompt => text()();
  TextColumn get actionStyle => text()();
  TextColumn get voiceProvider => text()();
  TextColumn get voiceId => text()();

  /// The kept original image the 90-day rebuild needs (CHAR-08).
  TextColumn get imageId => text()();

  /// The app-private copy of the same picture (PRD §13.1 头像与原图).
  TextColumn get imagePath => text()();

  /// The Vidu avatar asset and its progress (CHAR-03/CHAR-12).
  TextColumn get avatarId => text()();
  TextColumn get assetStatus => text()();

  /// The official catalog entry this character was created from (CHAR-09).
  TextColumn get officialCharacterId => text()();

  /// The service's change counter, for cache reconciliation.
  IntColumn get revision => integer()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {accountId, id};
}

class Calls extends Table {
  TextColumn get id => text()();
  TextColumn get credentialId => text()();
  TextColumn get characterId => text()();
  TextColumn get characterSnapshot => text()();
  TextColumn get liveId => text().nullable()();
  TextColumn get phase => text()();
  BoolColumn get endConfirmed => boolean().withDefault(const Constant(false))();
  TextColumn get endReason => text().nullable()();
  TextColumn get errorCode => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get controlReadyAt => dateTime().nullable()();
  DateTimeColumn get localReleasedAt => dateTime().nullable()();
  IntColumn get billedSeconds => integer().nullable()();
  TextColumn get creditsCost => text().nullable()();

  /// The key this client submitted with POST /v1/calls (CALL-15). A creation
  /// whose answer never arrived may be presented again under the same key —
  /// the service answers with the call it already made, never a second one.
  /// A lost creation is never retried under a new key.
  TextColumn get idempotencyKey => text().nullable()();

  /// The service's id for the call. The control channel and every call API
  /// address the call by it; the service mints it, the client only records it.
  TextColumn get serverCallId => text().nullable()();

  /// The service's status word as reconciliation last saw it (DESIGN §5.2).
  TextColumn get serverStatus => text().nullable()();

  /// The platform's own words for a platform end, when it gave any (END-07).
  TextColumn get viduEndReason => text().nullable()();

  /// The settlement: what the account paid and what the operator covered
  /// (QUOTA-05/06). `billedSeconds` above holds the platform's own count.
  IntColumn get deductedSeconds => integer().nullable()();
  IntColumn get uncoveredSeconds => integer().nullable()();

  /// The single-call deadline the service set at billing start (DESIGN §5.4).
  DateTimeColumn get deadlineAt => dateTime().nullable()();
  @override
  Set<Column> get primaryKey => {id};
  @override
  List<Set<Column>> get uniqueKeys => [
    {credentialId, liveId},
  ];
}

class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get callId => text().references(Calls, #id)();
  TextColumn get speaker => text()();
  TextColumn get content => text()();
  TextColumn get delivery => text()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [Settings, Characters, Calls, Messages, HostedCharacters],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'xiaoyu'));
  AppDatabase.forTesting(super.executor);
  @override
  int get schemaVersion => 3;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 kept only the local-authority tables; v2 adds the hosted character
      // cache alongside them (PRD UPD-02/V2: no old data is rewritten or
      // dropped — the old rows stay readable for the version that made them).
      if (from < 2) await m.createTable(hostedCharacters);
      // v3 lets the calls table carry the hosted call chain: the idempotency
      // key a creation went out under, the service's own id and status word,
      // and the settlement numbers the detail answers bring. Every new column
      // is nullable, so the rows a pre-hosted version wrote stay exactly as
      // they were.
      if (from < 3) {
        await m.addColumn(calls, calls.idempotencyKey);
        await m.addColumn(calls, calls.serverCallId);
        await m.addColumn(calls, calls.serverStatus);
        await m.addColumn(calls, calls.viduEndReason);
        await m.addColumn(calls, calls.deductedSeconds);
        await m.addColumn(calls, calls.uncoveredSeconds);
        await m.addColumn(calls, calls.deadlineAt);
      }
    },
    beforeOpen: (_) async => customStatement('PRAGMA foreign_keys = ON'),
  );
}
