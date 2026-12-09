use crate::frb_generated::StreamSink;
use umbrella_core::knowledge_vault::{self, ScanEvent};

use super::core::core;

pub async fn vault_removal_preview(project_id: String) -> anyhow::Result<Option<String>> {
    knowledge_vault::vault_removal_preview(core()?.project_config(), &project_id)
        .map_err(anyhow::Error::msg)?
        .map(|preview| serde_json::to_string(&preview))
        .transpose()
        .map_err(Into::into)
}

pub async fn unlink_vault(project_id: String, confirmed: String) -> anyhow::Result<()> {
    tokio::task::spawn_blocking(move || {
        knowledge_vault::unlink_vault(
            core()?.project_config(),
            &project_id,
            &serde_json::from_str(&confirmed)?,
        )
        .map_err(anyhow::Error::msg)
    })
    .await?
}

pub async fn feed_preview(project_id: String) -> anyhow::Result<String> {
    tokio::task::spawn_blocking(move || {
        let preview = knowledge_vault::feed_preview(core()?.project_config(), &project_id)
            .map_err(anyhow::Error::msg)?;
        Ok(serde_json::to_string(&preview)?)
    }).await?
}

pub async fn start_feed(
    project_id: String, agent: String, model: Option<String>, effort: Option<String>, expected: String, confirmed: bool,
) -> anyhow::Result<String> {
    let core = core()?;
    let chat = knowledge_vault::start_feed(
        core.project_config(), core.agent_chat()?, &project_id, &agent,
        model.as_deref(), effort.as_deref(), &expected, confirmed,
    ).await.map_err(anyhow::Error::msg)?;
    Ok(serde_json::to_string(&chat)?)
}

pub async fn list_notes(
    project_id: String, status: Option<String>, folder: Option<String>,
) -> anyhow::Result<String> {
    tokio::task::spawn_blocking(move || {
        let status = status.map(|status| serde_json::from_value(serde_json::Value::String(status))).transpose()?;
        let notes = knowledge_vault::list_notes(
            core()?.project_config(), &project_id, status, folder.as_deref().map(std::path::Path::new),
        ).map_err(anyhow::Error::msg)?;
        Ok(serde_json::to_string(&notes)?)
    }).await?
}

pub async fn session_draft_notes(project_id: String, paths: Vec<String>) -> anyhow::Result<String> {
    tokio::task::spawn_blocking(move || {
        let notes = knowledge_vault::session_draft_notes(core()?.project_config(), &project_id, &paths)
            .map_err(anyhow::Error::msg)?;
        Ok(serde_json::to_string(&notes)?)
    }).await?
}

pub async fn read_vault_note(project_id: String, path: String) -> anyhow::Result<String> {
    tokio::task::spawn_blocking(move || {
        knowledge_vault::read_note(core()?.project_config(), &project_id, std::path::Path::new(&path))
            .map_err(anyhow::Error::msg)
    }).await?
}

pub async fn approve_notes(
    project_id: String, ids: Vec<String>, confirm_reviewed: bool,
) -> anyhow::Result<String> {
    tokio::task::spawn_blocking(move || {
        let paths: Vec<_> = ids.into_iter().map(std::path::PathBuf::from).collect();
        let result = knowledge_vault::approve_notes(core()?.project_config(), &project_id, &paths, confirm_reviewed)
            .map_err(anyhow::Error::msg)?;
        Ok(serde_json::to_string(&result)?)
    }).await?
}

pub async fn undo_last_approval(project_id: String) -> anyhow::Result<String> {
    tokio::task::spawn_blocking(move || {
        let result = knowledge_vault::undo_last_approval(core()?.project_config(), &project_id)
            .map_err(anyhow::Error::msg)?;
        Ok(serde_json::to_string(&result)?)
    }).await?
}

pub async fn commit_vault(
    project_id: String, message: String, approved: bool, confirm_pointer: bool,
) -> anyhow::Result<()> {
    tokio::task::spawn_blocking(move || {
        let projects = core()?.project_config();
        let token = match tokio::runtime::Handle::current().block_on(projects.clone_token()) {
            Ok(token) => Some(token),
            Err(umbrella_core::project_config::ProjectConfigError::NotAuthenticated) => None,
            Err(error) => return Err(git_credentials_error(error)),
        };
        knowledge_vault::commit_vault(projects, &project_id, &message, approved, confirm_pointer, token.as_deref())
            .map_err(anyhow::Error::msg)
    }).await?
}

pub async fn vault_is_submodule(project_id: String) -> anyhow::Result<bool> {
    knowledge_vault::vault_is_submodule(core()?.project_config(), &project_id)
        .map_err(anyhow::Error::msg)
}

pub async fn propose_rules_merge(project_id: String) -> anyhow::Result<String> {
    let merge = knowledge_vault::propose_rules_merge(core()?.project_config(), &project_id)
        .map_err(anyhow::Error::msg)?;
    Ok(serde_json::to_string(&merge)?)
}

pub async fn link_rule_files(
    project_id: String,
    expected: String,
    content: String,
    approved: bool,
    synchronized: bool,
) -> anyhow::Result<String> {
    let outcome = knowledge_vault::link_rule_files(
        core()?.project_config(), &project_id, &expected, &content, approved, synchronized,
    ).map_err(anyhow::Error::msg)?;
    Ok(serde_json::to_value(outcome)?.as_str().unwrap_or_default().to_owned())
}

pub async fn start_agent_rules_chat(
    project_id: String,
    agent: String,
    model: Option<String>,
    proposal: String,
) -> anyhow::Result<String> {
    let chat = knowledge_vault::start_agent_rules_chat(
        core()?.agent_chat()?, &project_id, &agent, model.as_deref(), &proposal,
    ).map_err(anyhow::Error::msg)?;
    Ok(serde_json::to_string(&chat)?)
}

pub async fn read_rules(project_id: String) -> anyhow::Result<Option<String>> {
    knowledge_vault::read_rules(core()?.project_config(), &project_id)
        .map_err(anyhow::Error::msg)?
        .map(|rules| serde_json::to_string(&rules))
        .transpose()
        .map_err(Into::into)
}

pub async fn save_rules(
    project_id: String,
    expected: String,
    content: String,
    approved: bool,
    confirm_reviewed: bool,
) -> anyhow::Result<String> {
    let rules = knowledge_vault::save_rules(
        core()?.project_config(),
        &project_id,
        &serde_json::from_str(&expected)?,
        &content,
        approved,
        confirm_reviewed,
    ).map_err(anyhow::Error::msg)?;
    Ok(serde_json::to_string(&rules)?)
}

pub async fn start_rules_chat(
    project_id: String,
    agent: String,
    model: Option<String>,
    proposal: String,
) -> anyhow::Result<String> {
    let core = core()?;
    let chat = knowledge_vault::start_rules_chat(
        core.project_config(), core.agent_chat()?, &project_id, &agent, model.as_deref(), &proposal,
    ).map_err(anyhow::Error::msg)?;
    Ok(serde_json::to_string(&chat)?)
}

/// Git usa el token de la sesión para leer repositorios privados de GitHub.
fn authorize_git() -> anyhow::Result<String> {
    let projects = core()?.project_config();
    run_vault_request(|| async {
        projects.clone_token().await.map_err(git_credentials_error)
    })
}

fn run_vault_request<T: Send, F, Fut>(request: F) -> anyhow::Result<T>
where
    F: FnOnce() -> Fut + Send,
    Fut: std::future::Future<Output = anyhow::Result<T>>,
{
    let run = move || {
        tokio::runtime::Builder::new_current_thread()
            .enable_all()
            .build()?
            .block_on(request())
    };
    if tokio::runtime::Handle::try_current().is_ok() {
        // Las entradas síncronas de FRB también pueden invocarse desde Tokio.
        std::thread::scope(|scope| {
            std::thread::Builder::new()
                .spawn_scoped(scope, run)?
                .join()
                .map_err(|_| anyhow::anyhow!("Falló la solicitud de credenciales de GitHub."))?
        })
    } else {
        run()
    }
}

fn git_credentials_error(error: umbrella_core::project_config::ProjectConfigError) -> anyhow::Error {
    anyhow::anyhow!("No se pudieron obtener las credenciales de GitHub: {error}")
}

fn link_existing_vault(
    project_id: String,
    repository_url: String,
    location: String,
) -> anyhow::Result<()> {
    let token = authorize_git()?;
    umbrella_core::knowledge_vault::link_existing_vault(
        core()?.project_config(),
        &project_id,
        &repository_url,
        location.as_ref(),
        Some(&token),
    )
    .map_err(anyhow::Error::msg)
}

pub struct VaultEvent {
    pub kind: String,
    pub error: Option<String>,
}

pub struct VaultScanEvent {
    pub kind: String,
    pub scan_id: Option<String>,
    pub read: u32,
    pub total: Option<u32>,
    pub structure: Option<String>,
    pub error: Option<String>,
}

pub fn scan_structure(
    project_id: String,
    location: String,
    repository_url: Option<String>,
    sink: StreamSink<VaultScanEvent>,
) -> anyhow::Result<()> {
    let emit = |event| {
        let (kind, scan_id, progress, structure) = match event {
            ScanEvent::Started(id) => ("scan_started", Some(id), None, None),
            ScanEvent::Progress(summary) => {
                let sample = summary.muestreo.clone();
                (
                    "scan_progress",
                    None,
                    Some(sample),
                    (summary.muestreo.leidas == 0).then_some(summary),
                )
            }
            ScanEvent::Finished(summary) => ("scan_finished", None, None, Some(summary)),
            ScanEvent::Cancelled(summary) => ("scan_cancelled", None, None, Some(summary)),
        };
        sink.add(VaultScanEvent {
            kind: kind.into(),
            scan_id,
            read: progress.as_ref().map_or(0, |sample| sample.leidas as u32),
            total: progress.map(|sample| sample.total.min(u64::from(u32::MAX)) as u32),
            structure: structure.and_then(|summary| serde_json::to_string(&summary).ok()),
            error: None,
        })
        .is_ok()
    };
    let result = (|| {
        let token = repository_url.as_ref().map(|_| authorize_git()).transpose()?;
        knowledge_vault::scan_structure(
            core()?.project_config(),
            &project_id,
            location.as_ref(),
            repository_url.as_deref(),
            token.as_deref(),
            emit,
        )
        .map_err(anyhow::Error::msg)
    })();
    if let Err(error) = result {
        let _ = sink.add(VaultScanEvent {
            kind: "scan_failed".into(),
            scan_id: None,
            read: 0,
            total: None,
            structure: None,
            error: Some(error.to_string()),
        });
    }
    Ok(())
}

pub async fn cancel_scan(scan_id: String) -> anyhow::Result<Option<String>> {
    knowledge_vault::cancel_scan(&scan_id)
        .map(|summary| serde_json::to_string(&summary))
        .transpose()
        .map_err(Into::into)
}

pub async fn get_saved_structure(project_id: String) -> anyhow::Result<Option<String>> {
    knowledge_vault::get_saved_structure(core()?.project_config(), &project_id)
        .map_err(anyhow::Error::msg)?
        .map(|summary| serde_json::to_string(&summary))
        .transpose()
        .map_err(Into::into)
}

pub fn link_recognized_vault(
    project_id: String,
    repository_url: String,
    location: String,
    structure: String,
    draft_rules: bool,
) -> anyhow::Result<()> {
    let token = authorize_git()?;
    knowledge_vault::link_recognized_vault(
        core()?.project_config(),
        &project_id,
        &repository_url,
        location.as_ref(),
        serde_json::from_str(&structure)?,
        draft_rules,
        Some(&token),
    )
    .map_err(anyhow::Error::msg)
}

pub async fn link_same_repo_vault(project_id: String, location: String) -> anyhow::Result<()> {
    umbrella_core::knowledge_vault::link_same_repo_vault(
        core()?.project_config(),
        &project_id,
        location.as_ref(),
    )
    .map_err(anyhow::Error::msg)
}

/// Agrega un repositorio recién creado como submódulo y lo inicializa.
pub fn apply_template_to_new_repository(
    project_id: String,
    repository_url: String,
    location: String,
    use_template: bool,
) -> anyhow::Result<()> {
    let token = authorize_git()?;
    knowledge_vault::link_new_repository_vault(
        core()?.project_config(),
        &project_id,
        &repository_url,
        location.as_ref(),
        use_template,
        Some(&token),
    )
    .map_err(anyhow::Error::msg)
}

pub fn apply_template(
    project_id: String,
    location: String,
    use_template: bool,
) -> anyhow::Result<()> {
    knowledge_vault::link_new_vault(
        core()?.project_config(),
        &project_id,
        location.as_ref(),
        use_template,
    )
    .map_err(anyhow::Error::msg)
}

pub async fn link_existing_vault_with_events(
    project_id: String,
    repository_url: String,
    location: String,
    sink: StreamSink<VaultEvent>,
) -> anyhow::Result<()> {
    tokio::task::spawn_blocking(move || {
        let result = link_existing_vault(project_id, repository_url, location);
        let kind = if result.is_ok() {
            "vault_linked"
        } else {
            "vault_link_failed"
        };
        let _ = sink.add(VaultEvent {
            kind: kind.into(),
            error: result.err().map(|error| error.to_string()),
        });
        Ok(())
    }).await?
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::{future::Future, pin::pin, sync::mpsc, task::{Context, Waker}};

    #[test]
    fn synchronous_credential_requests_work_inside_tokio_and_preserve_errors() {
        let runtime = tokio::runtime::Builder::new_current_thread().build().unwrap();
        runtime.block_on(async {
            let error = run_vault_request(|| async {
                tokio::time::sleep(std::time::Duration::from_millis(1)).await;
                Err::<(), _>(anyhow::anyhow!("credential failure"))
            })
            .unwrap_err();
            assert_eq!(error.to_string(), "credential failure");
        });
    }

    #[test]
    fn vault_operations_wait_for_the_blocking_pool() {
        let runtime = tokio::runtime::Builder::new_current_thread()
            .max_blocking_threads(1)
            .build()
            .unwrap();
        let (release, occupied) = mpsc::channel();
        let blocker = runtime.spawn_blocking(move || occupied.recv().ok());
        runtime.block_on(async {
            let mut context = Context::from_waker(Waker::noop());
            let project = String::new;
            let mut feed = pin!(feed_preview(project()));
            let mut list = pin!(list_notes(project(), None, None));
            let mut approve = pin!(approve_notes(project(), Vec::new(), false));
            let mut undo = pin!(undo_last_approval(project()));
            let mut commit = pin!(commit_vault(project(), String::new(), false, false));
            let mut link = pin!(link_existing_vault_with_events(
                project(), String::new(), String::new(), StreamSink::deserialize("0".into()),
            ));
            assert!(feed.as_mut().poll(&mut context).is_pending());
            assert!(list.as_mut().poll(&mut context).is_pending());
            assert!(approve.as_mut().poll(&mut context).is_pending());
            assert!(undo.as_mut().poll(&mut context).is_pending());
            assert!(commit.as_mut().poll(&mut context).is_pending());
            assert!(link.as_mut().poll(&mut context).is_pending());
            release.send(()).unwrap();
            blocker.await.unwrap();
            assert!(feed.await.is_err());
            assert!(list.await.is_err());
            assert!(approve.await.is_err());
            assert!(undo.await.is_err());
            assert!(commit.await.is_err());
            assert!(link.await.is_ok());
        });
    }
}
