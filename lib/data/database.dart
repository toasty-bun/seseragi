import 'package:drift/drift.dart';

import 'connection/native.dart'
    if (dart.library.js_interop) 'connection/web.dart';
import 'daos/collections_dao.dart';
import 'daos/entries_dao.dart';

part 'database.g.dart';

/// The kind of rapid-log entry, following bullet journal conventions.
enum EntryType { task, event, note }

/// Lifecycle state of a task-like entry.
enum EntryStatus { open, done, migrated, dropped }

/// Whether a collection follows a built-in habit template or is user-defined.
enum CollectionTemplateType { habit, custom }

class Entries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get content => text()();
  IntColumn get type =>
      integer().map(const EnumIndexConverter(EntryType.values))();
  DateTimeColumn get timestamp => dateTime().nullable()();
  IntColumn get duration => integer().nullable()();
  IntColumn get collectionId => integer()
      .nullable()
      .references(Collections, #id, onDelete: KeyAction.setNull)();
  IntColumn get status =>
      integer().map(const EnumIndexConverter(EntryStatus.values))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Date-only day this entry is planned for when it has no scheduled time
  /// (see [timestamp]). Null means "the day it was logged".
  DateTimeColumn get plannedDate => dateTime().nullable()();

  /// How many times this task has been moved to another day (to today or to a
  /// chosen day). A moved copy carries its original's count plus one.
  IntColumn get moveCount => integer().withDefault(const Constant(0))();

  /// Which of the soft bubble colors this entry has been given (a position in
  /// `SoftPalette.bubbles`), or null for the default look.
  IntColumn get bubbleColor => integer().nullable()();
}

class Collections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get color => integer()();
  IntColumn get templateType => integer()
      .map(const EnumIndexConverter(CollectionTemplateType.values))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Date-only marker of the last time a habit entry was auto-generated for
  /// this collection, so generation only ever fires once per day.
  DateTimeColumn get lastGeneratedDate => dateTime().nullable()();

  /// Minutes since midnight (0-1439) for this habit's daily reminder, or
  /// null if no reminder is set.
  IntColumn get reminderMinutesSinceMidnight => integer().nullable()();

  /// The weekdays a habit runs on, as a bitmask (bit 0 = Monday), or null for
  /// every day. See `util/habit_days.dart`.
  IntColumn get habitWeekdays => integer().nullable()();
}

@DriftDatabase(
  tables: [Entries, Collections],
  daos: [EntriesDao, CollectionsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(collections, collections.lastGeneratedDate);
          }
          if (from < 3) {
            await m.addColumn(
              collections,
              collections.reminderMinutesSinceMidnight,
            );
          }
          if (from < 4) {
            await m.addColumn(entries, entries.plannedDate);
          }
          if (from < 5) {
            await m.addColumn(collections, collections.habitWeekdays);
          }
          if (from < 6) {
            await m.addColumn(entries, entries.moveCount);
          }
          if (from < 7) {
            await m.addColumn(entries, entries.bubbleColor);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
