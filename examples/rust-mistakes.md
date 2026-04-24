# CRITICAL MISTAKES — my-rust-project
# Bugs that took >1 hour to debug.

Deadlock in async code → holding MutexGuard across .await → drop guard before await or use tokio::sync::Mutex
Deserialization panic in prod → missing #[serde(default)] on new field → always add default on schema changes
Compilation 10x slower after adding dep → heavy proc-macro crate → use cargo bloat to audit, prefer lighter alternatives
Connection pool exhausted → sqlx pool_size too low for concurrent requests → tune max_connections per load
Clippy CI fails → allowed in code but not in CI profile → add to [lints] in Cargo.toml
