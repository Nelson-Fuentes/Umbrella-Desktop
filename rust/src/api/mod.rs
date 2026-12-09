pub mod agent_chat;
pub mod authentication;
pub mod core;
pub mod knowledge_vault;
pub mod project_config;
pub mod terminal;
pub mod workspace;

/// Verifies that the generated Dart bindings can reach the native library.
pub async fn bridge_ready() -> bool {
    true
}
