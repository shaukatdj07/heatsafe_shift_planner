abstract final class DatabaseSchema {
  static const String fileName = 'heatsafe.db';
  static const int version = 4;

  static const String forecastCacheTable = '''
    CREATE TABLE forecast_cache (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      site_id TEXT NOT NULL,
      fetched_at INTEGER NOT NULL,
      source TEXT NOT NULL,
      hourly_json TEXT NOT NULL,
      UNIQUE (site_id, source),
      FOREIGN KEY (site_id) REFERENCES sites (id) ON DELETE CASCADE
    )
    ''';

  static const String timeBlocksTable = '''
    CREATE TABLE time_blocks (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      plan_id TEXT NOT NULL,
      block_type TEXT NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      task_id TEXT,
      task_name TEXT,
      effort_level TEXT,
      risk_level TEXT NOT NULL DEFAULT 'normal',
      flag_reason TEXT,
      hydration_prompt TEXT,
      suggested_minutes INTEGER,
      is_edited INTEGER NOT NULL DEFAULT 0,
      sort_order INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      sync_status TEXT NOT NULL DEFAULT 'pending',
      is_deleted INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (plan_id) REFERENCES shift_plans (id) ON DELETE CASCADE
    )
    ''';

  static const String timeBlocksIndex =
      'CREATE INDEX idx_blocks_plan ON time_blocks (plan_id, sort_order)';

  static const List<String> planTableNames = [
    'actual_conditions',
    'time_blocks',
    'tasks',
    'shift_plans',
  ];

  static const List<String> planStatements = [
    '''
    CREATE TABLE shift_plans (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      site_id TEXT NOT NULL,
      profile_id TEXT,
      name TEXT NOT NULL,
      crew_note TEXT,
      plan_date TEXT NOT NULL,
      start_time TEXT NOT NULL,
      end_time TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'draft',
      forecast_fetched_at INTEGER,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      sync_status TEXT NOT NULL DEFAULT 'pending',
      is_deleted INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (site_id) REFERENCES sites (id),
      FOREIGN KEY (profile_id) REFERENCES alert_profiles (id)
    )
    ''',
    '''
    CREATE TABLE tasks (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      plan_id TEXT NOT NULL,
      name TEXT NOT NULL,
      duration_minutes INTEGER NOT NULL,
      effort_level TEXT NOT NULL,
      planned_start TEXT,
      sort_order INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      sync_status TEXT NOT NULL DEFAULT 'pending',
      is_deleted INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (plan_id) REFERENCES shift_plans (id) ON DELETE CASCADE
    )
    ''',
    timeBlocksTable,
    '''
    CREATE TABLE actual_conditions (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      plan_id TEXT NOT NULL,
      hour TEXT NOT NULL,
      temperature REAL,
      humidity REAL,
      wind REAL,
      notes TEXT,
      updated_at INTEGER NOT NULL,
      sync_status TEXT NOT NULL DEFAULT 'pending',
      is_deleted INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (plan_id) REFERENCES shift_plans (id) ON DELETE CASCADE
    )
    ''',
    'CREATE INDEX idx_plans_site ON shift_plans (site_id, plan_date)',
    'CREATE INDEX idx_plans_user ON shift_plans (user_id, is_deleted)',
    'CREATE INDEX idx_tasks_plan ON tasks (plan_id, sort_order)',
    timeBlocksIndex,
    'CREATE INDEX idx_actuals_plan ON actual_conditions (plan_id, hour)',
    '''
    CREATE UNIQUE INDEX idx_plans_unique_name
    ON shift_plans (user_id, site_id, plan_date, name)
    WHERE is_deleted = 0
    ''',
  ];

  static const List<String> createStatements = [
    '''
    CREATE TABLE sites (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      name TEXT NOT NULL,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      timezone TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      sync_status TEXT NOT NULL DEFAULT 'pending',
      is_deleted INTEGER NOT NULL DEFAULT 0
    )
    ''',
    forecastCacheTable,
    '''
    CREATE TABLE alert_profiles (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      policy_name TEXT NOT NULL,
      temp_caution REAL NOT NULL,
      temp_high REAL NOT NULL,
      humidity_caution REAL NOT NULL,
      wind_limit REAL NOT NULL,
      break_rules_json TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      sync_status TEXT NOT NULL DEFAULT 'pending',
      is_deleted INTEGER NOT NULL DEFAULT 0
    )
    ''',
    ...planStatements,
    '''
    CREATE TABLE sync_queue (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      entity_table TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      operation TEXT NOT NULL,
      payload TEXT,
      attempts INTEGER NOT NULL DEFAULT 0,
      last_error TEXT,
      created_at INTEGER NOT NULL
    )
    ''',
    'CREATE INDEX idx_sites_user ON sites (user_id, is_deleted)',
    'CREATE INDEX idx_queue_created ON sync_queue (created_at)',
  ];
}
